# frozen_string_literal: true

require "open3"
require "etc"

module JobsBench
  module Metrics
    module_function

    def percentile(values, p)
      return nil if values.empty?

      sorted = values.sort
      idx = ((p / 100.0) * (sorted.length - 1)).round
      sorted[[idx, sorted.length - 1].min]
    end

    def median(values)
      clean = values.compact.sort
      return nil if clean.empty?

      mid = clean.length / 2
      clean.length.odd? ? clean[mid] : (clean[mid - 1] + clean[mid]) / 2.0
    end

    def range_pair(values)
      clean = values.compact
      return nil if clean.empty?

      [clean.min, clean.max]
    end

    def ranges_overlap?(a, b)
      return true if a.nil? || b.nil?

      a[0] <= b[1] && b[0] <= a[1]
    end

    # Parse `ps -o pid=,rss=,time=` for a set of PIDs (macOS & Linux compatible).
    # Returns { cpu_s: Float, rss_mb: Float } summed across all live PIDs in the set.
    def sample_pids(pids)
      live = pids.compact.map(&:to_i).select { |p| p > 0 }.uniq
      return { cpu_s: 0.0, rss_mb: 0.0 } if live.empty?

      out, _err, status = Open3.capture3("ps", "-o", "pid=,rss=,time=", "-p", live.join(","))
      return { cpu_s: 0.0, rss_mb: 0.0 } unless status.success?

      total_rss_kb = 0
      total_cpu_s = 0.0
      out.each_line do |line|
        parts = line.strip.split
        next if parts.size < 3

        total_rss_kb += parts[1].to_i
        total_cpu_s += parse_ps_time(parts[2])
      end
      { cpu_s: total_cpu_s, rss_mb: (total_rss_kb / 1024.0).round(2) }
    end

    # Collects all descendant PIDs of the given root PIDs (macOS & Linux).
    def process_tree(root_pids)
      roots = root_pids.compact.map(&:to_i).select { |p| p > 0 }.uniq
      return [] if roots.empty?

      out, _err, status = Open3.capture3("ps", "-eo", "pid=,ppid=")
      return roots unless status.success?

      children = Hash.new { |h, k| h[k] = [] }
      out.each_line do |line|
        parts = line.strip.split
        next if parts.size < 2

        children[parts[1].to_i] << parts[0].to_i
      end

      seen = {}
      queue = roots.dup
      while (pid = queue.shift)
        next if seen[pid]

        seen[pid] = true
        children[pid].each { |c| queue << c }
      end
      seen.keys
    end

    def parse_ps_time(str)
      # Formats: "MM:SS.cc", "HH:MM:SS", "D-HH:MM:SS"
      days = 0
      rest = str
      if rest.include?("-")
        d, rest = rest.split("-", 2)
        days = d.to_i
      end
      parts = rest.split(":")
      case parts.size
      when 2
        (days * 86_400) + (parts[0].to_i * 60) + parts[1].to_f
      when 3
        (days * 86_400) + (parts[0].to_i * 3600) + (parts[1].to_i * 60) + parts[2].to_f
      else
        parts[0].to_f
      end
    end

    # Background sampler that tracks peak total RSS and cumulative CPU delta
    # across a dynamic list of PIDs (e.g., DB + queue server + workers).
    class StackMonitor
      attr_reader :peak_rss_mb, :last_cpu_s

      def initialize(interval_s: 0.3, &pid_provider)
        @interval_s = interval_s
        @pid_provider = pid_provider
        @peak_rss_mb = 0.0
        @start_cpu_by_pid = {}
        @max_cpu_by_pid = Hash.new(0.0)
        @stop = false
        @thread = nil
      end

      def start
        record_baseline
        @thread = Thread.new do
          until @stop
            sample_once
            sleep @interval_s
          end
          sample_once
        end
        self
      end

      def stop
        @stop = true
        @thread&.join
        sample_once
        cpu_delta = 0.0
        @max_cpu_by_pid.each do |pid, cpu|
          base = @start_cpu_by_pid[pid] || 0.0
          delta = cpu - base
          cpu_delta += delta if delta > 0.0
        end
        {
          "peak_rss_mb" => @peak_rss_mb.round(2),
          "stack_cpu_s" => cpu_delta.round(4)
        }
      end

      private

      def record_baseline
        pids = Metrics.process_tree(@pid_provider.call)
        read_per_pid(pids).each do |pid, info|
          @start_cpu_by_pid[pid] = info[:cpu_s]
          @max_cpu_by_pid[pid] = info[:cpu_s]
        end
      end

      def sample_once
        roots = @pid_provider.call.compact.map(&:to_i).select { |p| p > 0 }.uniq
        return if roots.empty?

        rows = read_per_pid(Metrics.process_tree(roots))
        rss = 0.0
        rows.each do |pid, info|
          rss += info[:rss_mb]
          @max_cpu_by_pid[pid] = info[:cpu_s] if info[:cpu_s] > @max_cpu_by_pid[pid]
        end
        @peak_rss_mb = rss if rss > @peak_rss_mb
      end

      # Linux ps rounds to whole seconds. Read the whole process, including threads.
      def linux_cpu_seconds(pid)
        return unless RUBY_PLATFORM.include?("linux")

        # Fields after the final ')' begin at field 3. utime and stime are 14 and 15.
        fields = File.read("/proc/#{pid}/stat").rpartition(")").last.split
        (fields.fetch(11).to_i + fields.fetch(12).to_i).fdiv(Etc.sysconf(Etc::SC_CLK_TCK))
      rescue SystemCallError
        nil
      end

      def read_per_pid(pids)
        return {} if pids.empty?

        out, _err, status = Open3.capture3("ps", "-o", "pid=,rss=,time=", "-p", pids.join(","))
        return {} unless status.success?

        result = {}
        out.each_line do |line|
          parts = line.strip.split
          next if parts.size < 3

          result[parts[0].to_i] = {
            rss_mb: parts[1].to_i / 1024.0,
            cpu_s: linux_cpu_seconds(parts[0]) || Metrics.parse_ps_time(parts[2])
          }
        end
        result
      end
    end
  end
end
