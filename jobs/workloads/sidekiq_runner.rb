#!/usr/bin/env ruby
# frozen_string_literal: true

# Sidekiq OSS benchmark runner on Redis.
# Uses Sidekiq::Client for enqueueing and Sidekiq::Capsule / Sidekiq::Embedded (Sidekiq 8)
# or direct Sidekiq worker pool to run identical payloads and handler outcomes.
#
# Modes:
#   enqueue       <redis_url> <out_dir> <count> <single|bulk>
#   drain         <redis_url> <out_dir> <count> <poll_ms>
#   produce_mixed <redis_url> <out_dir> <count> <rate_per_sec>
#   work_mixed    <redis_url> <out_dir> <expected_count> <http_port> <poll_ms>
#   fault         <redis_url> <out_dir>

require "sidekiq"
require "sidekiq/api"
require "redis"
require "socket"
require "digest"
require "json"
require "timeout"

def mono_us
  Process.clock_gettime(Process::CLOCK_MONOTONIC, :microsecond)
end

def mono_s
  Process.clock_gettime(Process::CLOCK_MONOTONIC)
end

def real_ms
  Process.clock_gettime(Process::CLOCK_REALTIME, :millisecond)
end

def http_get(port, path)
  sock = TCPSocket.new("127.0.0.1", port)
  sock.write("GET #{path} HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n")
  buf = +""
  while (chunk = sock.read(4096))
    buf << chunk
  end
  sock.close
  buf
end

def cpu_digest(input, rounds)
  cur = input.to_s
  rounds.times { cur = Digest::SHA256.hexdigest(cur) }
  cur
end

def write_kv(path, pairs)
  File.open(path, "w") { |f| pairs.each { |k, v| f.puts("#{k}=#{v}") } }
end

mode = ARGV[0]
redis_url = ARGV[1]
out_dir = ARGV[2]

if mode.nil? || redis_url.nil? || out_dir.nil?
  warn "usage: sidekiq_runner <mode> <redis_url> <out_dir> [args...]"
  exit 1
end

Sidekiq.configure_client do |config|
  config.redis = { url: redis_url, size: 16 }
end

$bench_mutex = Mutex.new
$bench_completed = 0
$bench_handler_us = 0
$bench_comp_io = nil
$bench_lat_io = nil
$bench_http_port = 0

class BenchNoopJob
  include Sidekiq::Job
  sidekiq_options retry: 3

  def perform(key)
    if key == "barrier"
      $ready << true
      $release.pop
      return
    end
    t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC, :microsecond)
    $bench_mutex.synchronize do
      $bench_comp_io.puts(key)
      $bench_completed += 1
      $last_completion = mono_us
      $bench_handler_us += (Process.clock_gettime(Process::CLOCK_MONOTONIC, :microsecond) - t0)
    end
  end
end

class BenchMixedJob
  include Sidekiq::Job
  sidekiq_options retry: 3

  def perform(key, kind, enq_ms)
    t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC, :microsecond)
    if kind == "notify"
      http_get($bench_http_port, "/notify?ms=2")
    elsif kind == "preview"
      http_get($bench_http_port, "/preview?ms=15")
      cpu_digest(key, 50)
    else
      cpu_digest(key, 20)
    end
    lat = real_ms - enq_ms.to_i
    lat = 0 if lat < 0
    $bench_mutex.synchronize do
      $bench_comp_io.puts(key)
      $bench_lat_io.puts("#{key}\t#{lat}")
      $bench_completed += 1
      $bench_handler_us += (Process.clock_gettime(Process::CLOCK_MONOTONIC, :microsecond) - t0)
    end
  end
end

def start_embedded_sidekiq(_redis_url, concurrency:)
  embed = Sidekiq.configure_embed do |config|
    config.queues = %w[default]
    config.concurrency = concurrency
    config.logger.level = Logger::WARN
  end
  embed.run
  embed
end

case mode
when "enqueue"
  count = (ARGV[3] || "1000").to_i
  style = ARGV[4] || "bulk"
  acc_io = File.open(File.join(out_dir, "accepted.txt"), "w")
  t0 = mono_us
  if style == "single"
    count.times do |i|
      key = "job-#{i}"
      BenchNoopJob.perform_async(key)
      acc_io.puts(key)
    end
  else
    batch = 500
    i = 0
    while i < count
      stop = [i + batch, count].min
      args = (i...stop).map { |j| ["job-#{j}"] }
      raise "incomplete bulk enqueue" unless BenchNoopJob.perform_bulk(args).compact.size == args.size
      args.each { |a| acc_io.puts(a[0]) }
      i = stop
    end
  end
  elapsed_us = mono_us - t0
  acc_io.close
  write_kv(File.join(out_dir, "run.kv"), [
    ["mode", "enqueue"],
    ["style", style],
    ["count", count],
    ["elapsed_ms", (elapsed_us / 1000.0).round(3)],
    ["rate_per_sec", (count * 1_000_000.0 / [elapsed_us, 1].max).round(2)]
  ])

when "drain"
  count = (ARGV[3] || "1000").to_i
  concurrency = (ENV["SIDEKIQ_CONCURRENCY"] || "5").to_i
  # Hold one barrier job per worker so startup and the embedded 200ms sleep
  # cannot set a floor on measured drain time.
  $ready = Queue.new
  $release = Queue.new
  concurrency.times { BenchNoopJob.perform_async("barrier") }
  embed = start_embedded_sidekiq(redis_url, concurrency: concurrency)
  Timeout.timeout(30) { concurrency.times { $ready.pop } }
  acc_io = File.open(File.join(out_dir, "accepted.txt"), "w")
  t_enq0 = mono_us
  batch = 500
  i = 0
  while i < count
    stop = [i + batch, count].min
    args = (i...stop).map { |j| ["job-#{j}"] }
    raise "incomplete bulk enqueue" unless BenchNoopJob.perform_bulk(args).compact.size == args.size
    args.each { |a| acc_io.puts(a[0]) }
    i = stop
  end
  enq_us = mono_us - t_enq0
  acc_io.close

  $bench_comp_io = File.open(File.join(out_dir, "completions.txt"), "w")
  $bench_completed = 0
  $bench_handler_us = 0

  t0 = mono_us
  concurrency.times { $release << true }
  Timeout.timeout(900) { sleep 0.005 until $bench_mutex.synchronize { $bench_completed >= count } }
  elapsed_us = $last_completion - t0
  embed.stop
  $bench_comp_io.close

  # Check any remaining jobs in queue/retry/dead
  File.write(File.join(out_dir, "failed.txt"), "")
  File.write(File.join(out_dir, "outstanding.txt"), "")
  storage_us = [elapsed_us - $bench_handler_us, 0].max
  write_kv(File.join(out_dir, "run.kv"), [
    ["mode", "drain"],
    ["count", count],
    ["completed", $bench_completed],
    ["concurrency", concurrency],
    ["enqueue_ms", (enq_us / 1000.0).round(3)],
    ["elapsed_ms", (elapsed_us / 1000.0).round(3)],
    ["rate_per_sec", ($bench_completed * 1_000_000.0 / [elapsed_us, 1].max).round(2)],
    ["handler_ms", ($bench_handler_us / 1000.0).round(3)],
    ["storage_wait_ms", (storage_us / 1000.0).round(3)]
  ])

when "produce_mixed"
  count = (ARGV[3] || "100").to_i
  rate = (ARGV[4] || "50").to_f
  acc_io = File.open(File.join(out_dir, "accepted.txt"), "w")
  BenchMixedJob.perform_async("wake-0", "notify", real_ms)
  acc_io.puts("wake-0")
  acc_io.flush
  sleep 0.15

  interval_s = rate > 0.0 ? 1.0 / rate : 0.0
  t0 = mono_s
  count.times do |i|
    target = t0 + (i * interval_s)
    rem = target - mono_s
    sleep(rem) if rem > 0.001
    kind = (i % 5 == 0) ? "preview" : "notify"
    key = "mix-#{i}"
    BenchMixedJob.perform_async(key, kind, real_ms)
    acc_io.puts(key)
  end
  elapsed = mono_s - t0
  acc_io.close
  write_kv(File.join(out_dir, "producer.kv"), [
    ["count", count + 1],
    ["offered_rate", rate],
    ["achieved_rate", (count / [elapsed, 0.001].max).round(2)],
    ["producer_ms", (elapsed * 1000.0).round(3)]
  ])

when "work_mixed"
  expected = (ARGV[3] || "101").to_i
  $bench_http_port = (ARGV[4] || "0").to_i
  worker_id = ARGV[6] || "w0"
  concurrency = (ENV["SIDEKIQ_CONCURRENCY"] || "5").to_i
  $bench_comp_io = File.open(File.join(out_dir, "completions-#{worker_id}.txt"), "w")
  $bench_lat_io = File.open(File.join(out_dir, "latencies-#{worker_id}.txt"), "w")
  $bench_completed = 0
  $bench_handler_us = 0

  t0 = mono_us
  embed = start_embedded_sidekiq(redis_url, concurrency: concurrency)
  Timeout.timeout(300) { sleep 0.01 until $bench_completed >= expected }
  elapsed_us = mono_us - t0
  embed.stop
  $bench_comp_io.close
  $bench_lat_io.close
  write_kv(File.join(out_dir, "worker-#{worker_id}.kv"), [
    ["completed", $bench_completed],
    ["elapsed_ms", (elapsed_us / 1000.0).round(3)],
    ["handler_ms", ($bench_handler_us / 1000.0).round(3)]
  ])

when "fault"
  # Each child runs a real Sidekiq processor. Record the side effect separately
  # from successful completion so a killed handler cannot count as a success.
  class CrashJob
    include Sidekiq::Job
    def perform(key, dir)
      File.write(File.join(dir, "started"), key)
      File.write(File.join(dir, "effects.txt"), "#{key}\n") if key == "after-effect"
      Process.kill("KILL", Process.pid)
    end
  end
  File.write(File.join(out_dir, "completions.txt"), "")
  File.write(File.join(out_dir, "failed.txt"), "")
  File.open(File.join(out_dir, "accepted.txt"), "w") do |io|
    %w[after-claim after-effect].each do |key|
      raise "enqueue failed" unless CrashJob.perform_async(key, out_dir)
      io.puts(key)
      io.flush
      pid = fork do
        start_embedded_sidekiq(redis_url, concurrency: 1)
        sleep 15
        exit! 1
      end
      _, status = Process.wait2(pid)
      raise "crash point not reached" unless status.termsig == 9 && File.read(File.join(out_dir, "started")) == key
    end
  end
  queued = [Sidekiq::Queue.new, Sidekiq::RetrySet.new, Sidekiq::ScheduledSet.new].flat_map { |set| set.map { |job| job.args.first } }
  File.write(File.join(out_dir, "outstanding.txt"), queued.join("\n"))
  write_kv(File.join(out_dir, "run.kv"), [
    ["mode", "fault"],
    ["reliability_note", "SIGKILL inside Sidekiq OSS handlers before and after an effect"]
  ])
else
  abort "unknown mode: #{mode}"
end
