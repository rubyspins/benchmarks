# frozen_string_literal: true

require "json"
require "open3"
require "rbconfig"
require "time"

module JobsBench
  module Manifest
    extend self

    def capture(cmd)
      out, _err, st = Open3.capture3(*cmd)
      st.success? ? out.strip.lines.first&.strip : nil
    rescue StandardError
      nil
    end

    def host_info
      if RUBY_PLATFORM.include?("darwin")
        cpus = capture(%w[sysctl -n hw.ncpu])&.to_i
        mem_bytes = capture(%w[sysctl -n hw.memsize])&.to_i
        cpu_model = capture(%w[sysctl -n machdep.cpu.brand_string])
        os = "macOS #{capture(%w[sw_vers -productVersion])}"
      else
        cpus = capture(%w[nproc --all])&.to_i
        mem_kb = begin
          File.read("/proc/meminfo")[/MemTotal:\s+(\d+)/, 1]&.to_i
        rescue StandardError
          nil
        end
        mem_bytes = mem_kb ? mem_kb * 1024 : nil
        cpu_model = begin
          File.read("/proc/cpuinfo")[/model name\s*:\s*(.+)/, 1]&.strip
        rescue StandardError
          nil
        end
        os = capture(%w[uname -sr])
      end
      {
        "os" => os,
        "arch" => RbConfig::CONFIG["host_cpu"],
        "cpu_model" => cpu_model,
        "logical_cpus" => cpus,
        "memory_gib" => mem_bytes ? (mem_bytes / (1024.0**3)).round(1) : nil
      }
    end

    def tool_versions(spinel_bin: nil)
      pg_bin = File.join(Services.pg_bin_dir, "postgres")
      {
        "ruby" => RUBY_DESCRIPTION,
        "yjit_available" => defined?(RubyVM::YJIT) ? true : false,
        "yjit_enabled" => defined?(RubyVM::YJIT) && RubyVM::YJIT.enabled?,
        "spinel" => spinel_bin ? capture([spinel_bin, "--version"]) : capture(%w[spinel --version]),
        "rustc" => capture(%w[rustc --version]),
        "go" => capture(%w[go version]),
        "redis" => capture(%w[redis-server --version]),
        "postgres" => File.executable?(pg_bin) ? capture([pg_bin, "--version"]) : nil,
        "sqlite" => capture(%w[sqlite3 --version])
      }
    end

    def build(label:, suite:, versions:, run_config:, spinel_bin: nil)
      {
        "label" => label,
        "suite" => suite,
        "recorded_at_utc" => Time.now.utc.iso8601,
        "host" => host_info,
        "tools" => tool_versions(spinel_bin:),
        "pinned_versions" => versions,
        "run_config" => run_config
      }
    end
  end
end
