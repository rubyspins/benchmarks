#!/usr/bin/env ruby
# frozen_string_literal: true

require "socket"
require "digest"

module JobsBench
  # Lightweight local HTTP fixture server with deterministic fixed delays.
  # GET /notify?ms=5  -> sleeps 5ms, responds 200 OK
  # GET /preview?ms=25 -> sleeps 25ms, responds 200 OK
  class HttpFixture
    attr_reader :port

    def initialize(host: "127.0.0.1", port: 0)
      @server = TCPServer.new(host, port)
      @port = @server.addr[1]
      @stopping = false
      @threads = []
    end

    def url(path) = "http://127.0.0.1:#{@port}#{path}"

    def start
      @accept_thread = Thread.new do
        until @stopping
          begin
            client = @server.accept
          rescue IOError, Errno::EBADF
            break
          end
          Thread.new(client) do |sock|
            handle(sock)
          ensure
            begin
              sock.close
            rescue StandardError
              nil
            end
          end
        end
      end
      self
    end

    def stop
      @stopping = true
      begin
        @server.close
      rescue StandardError
        nil
      end
      @accept_thread&.join(1)
    end

    # Deterministic CPU task with verifiable output across Ruby, Rust, and Go.
    # Computes `rounds` iterated SHA-256 hex digests starting from `input`.
    def self.cpu_digest(input, rounds = 200)
      cur = input.to_s
      rounds.times { cur = Digest::SHA256.hexdigest(cur) }
      cur
    end

    private

    def handle(sock)
      req = sock.gets
      return unless req

      # Drain headers
      while (line = sock.gets)
        break if line == "\r\n" || line == "\n"
      end

      path = req.split[1] || "/"
      delay_ms = 0
      delay_ms = Regexp.last_match(1).to_i if path =~ /[?&]ms=(\d+)/
      sleep(delay_ms / 1000.0) if delay_ms > 0

      body = "ok:#{delay_ms}"
      sock.write("HTTP/1.1 200 OK\r\nContent-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n#{body}")
    rescue StandardError
      nil
    end
  end
end

if $PROGRAM_NAME == __FILE__
  port = (ARGV[0] || 0).to_i
  fixture = JobsBench::HttpFixture.new(port:).start
  $stdout.sync = true
  puts fixture.port
  Signal.trap("TERM") do
    fixture.stop
    exit 0
  end
  Signal.trap("INT") do
    fixture.stop
    exit 0
  end
  sleep
end
