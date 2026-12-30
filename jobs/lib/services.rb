# frozen_string_literal: true

require "fileutils"
require "open3"
require "socket"
require "timeout"
require "tmpdir"

module JobsBench
  # Manages disposable local database and queue services on ephemeral ports.
  # Every service runs in a fresh temporary directory and is torn down on stop.
  module Services
    extend self

    def stack_prefix = ENV["JOBS_STACK_CPUS"] ? ["taskset", "-c", ENV.fetch("JOBS_STACK_CPUS")] : []

    def free_port
      server = TCPServer.new("127.0.0.1", 0)
      port = server.addr[1]
      server.close
      port
    end

    def executable(name)
      ENV.fetch("PATH").split(File::PATH_SEPARATOR).map { |dir| File.join(dir, name) }
        .find { |file| File.executable?(file) }
    end

    def pg_bin_dir
      candidates = [
        ENV["PG_BIN"],
        "/opt/homebrew/opt/postgresql@16/bin",
        "/usr/local/opt/postgresql@16/bin",
        "/usr/lib/postgresql/16/bin"
      ].compact
      found = candidates.find { |d| File.executable?(File.join(d, "initdb")) }
      found || File.dirname(executable("initdb") || "initdb")
    end

    def redis_server_bin = ENV["REDIS_SERVER"] || executable("redis-server").to_s

    class SqliteService
      attr_reader :dir, :db_path

      def initialize(prefix: "jobs-sqlite-")
        @dir = Dir.mktmpdir(prefix)
        @db_path = File.join(@dir, "jobs.sqlite3")
      end

      def start = self
      def pids = []
      def placement = "local-file"
      def persistence = "wal+normal"

      def stop
        FileUtils.rm_rf(@dir) if @dir && Dir.exist?(@dir)
      end
    end

    class PostgresService
      attr_reader :dir, :port, :url, :pid

      def initialize(prefix: "jobs-pg-", sync_commit: "on")
        @dir = Dir.mktmpdir(prefix)
        @data_dir = File.join(@dir, "data")
        @log_path = File.join(@dir, "postgres.log")
        @port = Services.free_port
        @sync_commit = sync_commit
        @url = "postgres://127.0.0.1:#{@port}/jobs_bench"
        @pid = nil
      end

      def start
        bin = Services.pg_bin_dir
        initdb = File.join(bin, "initdb")
        postgres = File.join(bin, "postgres")
        createdb = File.join(bin, "createdb")
        pg_isready = File.join(bin, "pg_isready")

        out, err, st = Open3.capture3(
          { "LC_ALL" => "en_US.UTF-8" },
          initdb, "-D", @data_dir, "-A", "trust", "--encoding=UTF8", "--no-locale"
        )
        raise "initdb failed: #{err}#{out}" unless st.success?

        @pid = Process.spawn(
          *Services.stack_prefix, postgres,
          "-D", @data_dir,
          "-k", @dir,
          "-h", "127.0.0.1",
          "-p", @port.to_s,
          "-c", "shared_buffers=256MB",
          "-c", "max_connections=100",
          "-c", "synchronous_commit=#{@sync_commit}",
          "-c", "log_min_messages=warning",
          out: @log_path, err: @log_path
        )

        50.times do
          _, _, ready = Open3.capture3(pg_isready, "-h", "127.0.0.1", "-p", @port.to_s)
          break if ready.success?

          sleep 0.1
        end

        out, err, st = Open3.capture3(createdb, "-h", "127.0.0.1", "-p", @port.to_s, "jobs_bench")
        raise "createdb failed: #{err}#{out}" unless st.success?

        self
      end

      def pids = @pid ? [@pid] : []
      def placement = "local-loopback"
      def persistence = "wal+sync_commit=#{@sync_commit}"

      def stop
        if @pid
          pg_ctl = File.join(Services.pg_bin_dir, "pg_ctl")
          Open3.capture3(pg_ctl, "-D", @data_dir, "-m", "fast", "stop") if Dir.exist?(@data_dir)
          begin
            Timeout.timeout(5) { Process.wait(@pid) }
          rescue StandardError
            begin
              Process.kill("INT", @pid)
            rescue StandardError
              nil
            end
            begin
              Timeout.timeout(2) { Process.wait(@pid) }
            rescue StandardError
              begin
                Process.kill("KILL", @pid)
              rescue StandardError
                nil
              end
              begin
                Process.wait(@pid)
              rescue StandardError
                nil
              end
            end
          end
          @pid = nil
        end
        FileUtils.rm_rf(@dir) if @dir && Dir.exist?(@dir)
      end
    end

    class RedisService
      attr_reader :dir, :port, :url, :pid

      # persistence: "none", "rdb", or "aof-everysec"
      def initialize(prefix: "jobs-redis-", persistence: "aof-everysec")
        @dir = Dir.mktmpdir(prefix)
        @port = Services.free_port
        @persistence = persistence
        @url = "redis://127.0.0.1:#{@port}/0"
        @log_path = File.join(@dir, "redis.log")
        @pid = nil
      end

      def start
        bin = Services.redis_server_bin
        raise "redis-server not found on PATH" if bin.empty?

        args = [
          bin,
          "--bind", "127.0.0.1",
          "--port", @port.to_s,
          "--dir", @dir,
          "--daemonize", "no",
          "--loglevel", "warning",
          "--save", ""
        ]
        case @persistence
        when "aof-everysec"
          args.push("--appendonly", "yes", "--appendfsync", "everysec")
        when "aof-always"
          args.push("--appendonly", "yes", "--appendfsync", "always")
        when "rdb"
          args.push("--appendonly", "no", "--save", "60 1")
        else
          args.push("--appendonly", "no")
        end

        @pid = Process.spawn(*Services.stack_prefix, *args, out: @log_path, err: @log_path)

        50.times do
          s = TCPSocket.new("127.0.0.1", @port)
          s.write("*1\r\n$4\r\nPING\r\n")
          resp = s.gets
          s.close
          return self if resp&.start_with?("+PONG")
        rescue SystemCallError
          sleep 0.05
        end
        raise "Redis did not respond on port #{@port}"
      end

      def pids = @pid ? [@pid] : []
      def placement = "local-loopback"
      attr_reader :persistence

      def stop
        if @pid
          begin
            Process.kill("TERM", @pid)
          rescue StandardError
            nil
          end
          begin
            Timeout.timeout(3) { Process.wait(@pid) }
          rescue StandardError
            begin
              Process.kill("KILL", @pid)
            rescue StandardError
              nil
            end
            begin
              Process.wait(@pid)
            rescue StandardError
              nil
            end
          end
          @pid = nil
        end
        FileUtils.rm_rf(@dir) if @dir && Dir.exist?(@dir)
      end
    end

    class FaktoryService
      attr_reader :port, :url, :container_id

      def initialize(image: "contribsys/faktory:latest")
        @image = image
        @port = Services.free_port
        @url = "tcp://127.0.0.1:#{@port}"
        @container_id = nil
      end

      def start
        out, err, st = Open3.capture3(
          "docker", "run", "-d", "--rm",
          "-p", "127.0.0.1:#{@port}:7419",
          @image, "/faktory", "-b", ":7419", "-e", "development"
        )
        raise "faktory docker start failed: #{err}#{out}" unless st.success?

        @container_id = out.strip
        ready = false
        60.times do
          begin
            s = TCPSocket.new("127.0.0.1", @port)
            banner = s.gets
            s.close
            if banner&.start_with?("+HI")
              ready = true
              break
            end
          rescue StandardError
            nil
          end
          sleep 0.1
        end
        raise "faktory did not become ready on port #{@port}" unless ready

        self
      end

      def pids = []
      def placement = RUBY_PLATFORM.include?("darwin") ? "docker-vm-loopback" : "docker-local-loopback"
      def persistence = "rocksdb-default"

      def stop
        return unless @container_id

        Open3.capture3("docker", "rm", "-f", @container_id)
        @container_id = nil
      end
    end
  end
end
