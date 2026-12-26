#!/usr/bin/env ruby
# frozen_string_literal: true

# SpinJobs benchmark runner — runs identically on CRuby and Spinel native.
#
# Modes:
#   enqueue       <db_spec> <out_dir> <count> <single|bulk>
#   drain         <db_spec> <out_dir> <count> <poll_ms>
#   drain_only    <db_spec> <out_dir> <poll_ms>
#   produce_mixed <db_spec> <out_dir> <count> <rate_per_sec>
#   work_mixed    <db_spec> <out_dir> <expected_count> <http_port> <poll_ms>
#   fault         <db_spec> <out_dir>

require "spinoff"
require "spinoff/postgres"
require "spin_jobs"
require "socket"
require "digest"

def open_db(spec)
  if spec.start_with?("postgres://") || spec.start_with?("postgresql://")
    Spinoff.postgres(spec)
  else
    db = Spinoff.sqlite(spec)
    db.run("PRAGMA journal_mode=WAL")
    db.run("PRAGMA busy_timeout=5000")
    db.run("PRAGMA synchronous=NORMAL")
    db
  end
end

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
  i = 0
  while i < rounds
    cur = Digest::SHA256.hexdigest(cur)
    i += 1
  end
  cur
end

class NoopHandler
  def initialize(comp_io)
    @comp_io = comp_io
    @handler_us = 0
    @count = 0
  end

  attr_reader :handler_us, :count

  def perform(job)
    t0 = mono_us
    @comp_io.puts(job.key)
    @count += 1
    @handler_us += (mono_us - t0)
  end
end

class MixedHandler
  def initialize(comp_io, lat_io, http_port)
    @comp_io = comp_io
    @lat_io = lat_io
    @http_port = http_port
    @handler_us = 0
    @count = 0
  end

  attr_reader :handler_us, :count

  def perform(job)
    t0 = mono_us
    parts = job.payload.split("|")
    kind = parts[0]
    enq_ms = parts[1].to_i
    if kind == "notify"
      http_get(@http_port, "/notify?ms=2")
    elsif kind == "preview"
      http_get(@http_port, "/preview?ms=15")
      cpu_digest(job.key, 50)
    else
      cpu_digest(job.key, 20)
    end
    @comp_io.puts(job.key)
    @count += 1
    if enq_ms > 0
      lat = real_ms - enq_ms
      lat = 0 if lat < 0
      @lat_io.puts("#{job.key}\t#{lat}")
    end
    @handler_us += (mono_us - t0)
  end
end

class FaultHandler
  def initialize(comp_io, effects_io, seen_effects)
    @comp_io = comp_io
    @effects_io = effects_io
    @seen_effects = seen_effects
  end

  def perform(job)
    if job.payload == "retry_once" && job.attempt == 1
      raise StandardError, "transient error"
    elsif job.payload == "permanent"
      raise SpinJobs::Permanent, "bad input"
    end
    unless @seen_effects[job.key]
      @seen_effects[job.key] = true
      @effects_io.puts(job.key)
      @effects_io.flush
    end
    @comp_io.puts(job.key)
    @comp_io.flush
  end
end

def write_kv(path, pairs)
  File.open(path, "w") do |f|
    pairs.each { |k, v| f.puts("#{k}=#{v}") }
  end
end

def dump_queue_states(db, out_dir)
  failed_io = File.open(File.join(out_dir, "failed.txt"), "w")
  out_io = File.open(File.join(out_dir, "outstanding.txt"), "w")
  db.each_values("SELECT key, state FROM spin_jobs WHERE state != 'done'", []) do |r|
    if r[1].to_s == "failed"
      failed_io.puts(r[0].to_s)
    else
      out_io.puts(r[0].to_s)
    end
  end
  failed_io.close
  out_io.close
end

mode = ARGV[0]
db_spec = ARGV[1]
out_dir = ARGV[2]

if mode.nil? || db_spec.nil? || out_dir.nil?
  warn "usage: spin_jobs_runner <mode> <db_spec> <out_dir> [args...]"
  exit 1
end

db = open_db(db_spec)
SpinJobs.install(db)
queue = SpinJobs::Queue.new(db)

if mode == "enqueue"
  count = (ARGV[3] || "1000").to_i
  style = ARGV[4] || "bulk"
  acc_io = File.open(File.join(out_dir, "accepted.txt"), "w")
  t0 = mono_us
  if style == "single"
    i = 0
    while i < count
      key = "job-#{i}"
      id = queue.enqueue(key, "noop", "")
      acc_io.puts(key) unless id.nil?
      i += 1
    end
  else
    batch = 500
    i = 0
    while i < count
      stop = i + batch
      stop = count if stop > count
      keys = []
      payloads = []
      j = i
      while j < stop
        k = "job-#{j}"
        keys << k
        payloads << ""
        acc_io.puts(k)
        j += 1
      end
      raise "incomplete bulk enqueue" unless queue.enqueue_many("noop", keys, payloads) == keys.length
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
    ["rate_per_sec", (count * 1_000_000.0 / (elapsed_us > 0 ? elapsed_us : 1)).round(2)]
  ])
elsif mode == "drain"
  count = (ARGV[3] || "1000").to_i
  poll_ms = (ARGV[4] || "10").to_i
  acc_io = File.open(File.join(out_dir, "accepted.txt"), "w")
  batch = 500
  i = 0
  t_enq0 = mono_us
  while i < count
    stop = i + batch
    stop = count if stop > count
    keys = []
    payloads = []
    j = i
    while j < stop
      k = "job-#{j}"
      keys << k
      payloads << ""
      acc_io.puts(k)
      j += 1
    end
    raise "incomplete bulk enqueue" unless queue.enqueue_many("noop", keys, payloads) == keys.length
    i = stop
  end
  enq_us = mono_us - t_enq0
  acc_io.close

  comp_io = File.open(File.join(out_dir, "completions.txt"), "w")
  handler = NoopHandler.new(comp_io)
  registry = SpinJobs::Registry.new.register("noop", handler)
  worker = SpinJobs::Worker.new(queue, registry, poll_ms: poll_ms)

  t0 = mono_us
  loop do
    res = worker.work_once
    break if res == :idle
  end
  elapsed_us = mono_us - t0
  comp_io.close
  dump_queue_states(db, out_dir)
  storage_us = elapsed_us - handler.handler_us
  storage_us = 0 if storage_us < 0
  write_kv(File.join(out_dir, "run.kv"), [
    ["mode", "drain"],
    ["count", count],
    ["completed", handler.count],
    ["enqueue_ms", (enq_us / 1000.0).round(3)],
    ["elapsed_ms", (elapsed_us / 1000.0).round(3)],
    ["rate_per_sec", (handler.count * 1_000_000.0 / (elapsed_us > 0 ? elapsed_us : 1)).round(2)],
    ["handler_ms", (handler.handler_us / 1000.0).round(3)],
    ["storage_wait_ms", (storage_us / 1000.0).round(3)]
  ])
elsif mode == "drain_only"
  poll_ms = (ARGV[3] || "10").to_i
  worker_id = ARGV[4] || "w0"
  comp_io = File.open(File.join(out_dir, "completions-#{worker_id}.txt"), "w")
  handler = NoopHandler.new(comp_io)
  registry = SpinJobs::Registry.new.register("noop", handler)
  worker = SpinJobs::Worker.new(queue, registry, poll_ms: poll_ms)

  t0 = mono_us
  busy_retries = 0
  loop do
    res = worker.work_once
    if res == :busy
      busy_retries += 1
      sleep 0.002
      next
    end
    break if res == :idle
  end
  elapsed_us = mono_us - t0
  comp_io.close
  storage_us = elapsed_us - handler.handler_us
  storage_us = 0 if storage_us < 0
  write_kv(File.join(out_dir, "worker-#{worker_id}.kv"), [
    ["completed", handler.count],
    ["elapsed_ms", (elapsed_us / 1000.0).round(3)],
    ["handler_ms", (handler.handler_us / 1000.0).round(3)],
    ["storage_wait_ms", (storage_us / 1000.0).round(3)],
    ["busy_retries", busy_retries]
  ])
elsif mode == "produce_mixed"
  count = (ARGV[3] || "100").to_i
  rate = (ARGV[4] || "50").to_f
  acc_io = File.open(File.join(out_dir, "accepted.txt"), "w")
  # Single wake-up probe job first
  enq_ok = false
  until enq_ok
    begin
      queue.enqueue("wake-0", "mixed", "notify|#{real_ms}")
      enq_ok = true
    rescue Spinoff::DatabaseBusy
      sleep 0.005
    end
  end
  acc_io.puts("wake-0")
  acc_io.flush
  sleep 0.15

  interval_s = rate > 0.0 ? 1.0 / rate : 0.0
  t0 = mono_s
  i = 0
  while i < count
    target = t0 + (i * interval_s)
    rem = target - mono_s
    sleep(rem) if rem > 0.001
    kind = (i % 5 == 0) ? "preview" : "notify"
    key = "mix-#{i}"
    done_enq = false
    until done_enq
      begin
        queue.enqueue(key, "mixed", "#{kind}|#{real_ms}")
        done_enq = true
      rescue Spinoff::DatabaseBusy
        sleep 0.005
      end
    end
    acc_io.puts(key)
    i += 1
  end
  elapsed = mono_s - t0
  acc_io.close
  write_kv(File.join(out_dir, "producer.kv"), [
    ["count", count + 1],
    ["offered_rate", rate],
    ["achieved_rate", (count / (elapsed > 0.001 ? elapsed : 0.001)).round(2)],
    ["producer_ms", (elapsed * 1000.0).round(3)]
  ])
elsif mode == "work_mixed"
  expected = (ARGV[3] || "101").to_i
  http_port = (ARGV[4] || "0").to_i
  poll_ms = (ARGV[5] || "50").to_i
  worker_id = ARGV[6] || "w0"
  comp_io = File.open(File.join(out_dir, "completions-#{worker_id}.txt"), "w")
  lat_io = File.open(File.join(out_dir, "latencies-#{worker_id}.txt"), "w")
  handler = MixedHandler.new(comp_io, lat_io, http_port)
  registry = SpinJobs::Registry.new.register("mixed", handler)
  worker = SpinJobs::Worker.new(queue, registry, poll_ms: poll_ms)

  t0 = mono_us
  stop_flag = File.join(out_dir, "stop.flag")
  done_total = 0
  cur_poll = poll_ms < 10 ? poll_ms : 10
  use_adaptive = queue.respond_to?(:wait_for_work)
  loop do
    res = worker.work_once
    if res == :idle || res == :busy
      if File.exist?(stop_flag)
        c = queue.counts
        break if c[SpinJobs::PENDING] == 0 && c[SpinJobs::RUNNING] == 0
      end
      if use_adaptive && queue.notify? && res == :idle
        queue.wait_for_work(poll_ms < 50 ? poll_ms : 50)
      elsif use_adaptive
        sleep(cur_poll / 1000.0)
        cur_poll = cur_poll * 2
        cur_poll = poll_ms if cur_poll > poll_ms
      else
        sleep(poll_ms / 1000.0)
      end
    else
      cur_poll = poll_ms < 10 ? poll_ms : 10
      done_total += 1
      break if expected > 0 && done_total >= expected
    end
  end
  elapsed_us = mono_us - t0
  comp_io.close
  lat_io.close
  write_kv(File.join(out_dir, "worker-#{worker_id}.kv"), [
    ["completed", handler.count],
    ["elapsed_ms", (elapsed_us / 1000.0).round(3)],
    ["handler_ms", (handler.handler_us / 1000.0).round(3)]
  ])
elsif mode == "fault"
  acc_io = File.open(File.join(out_dir, "accepted.txt"), "w")
  comp_io = File.open(File.join(out_dir, "completions.txt"), "w")
  effects_io = File.open(File.join(out_dir, "effects.txt"), "w")

  keys = %w[f-ok-1 f-ok-2 f-ok-3 f-ok-4 f-ok-5 f-ok-6 f-retry f-perm]
  payloads = %w[ok ok ok ok ok ok retry_once permanent]
  clock = SpinJobs::ManualClock.new(100_000)
  q = SpinJobs::Queue.new(db, clock, SpinJobs::Backoff.new(100, 1000))
  i = 0
  while i < keys.length
    q.enqueue(keys[i], "fault", payloads[i], max_attempts: 3)
    acc_io.puts(keys[i])
    i += 1
  end
  seen = {}
  reg = SpinJobs::Registry.new.register("fault", FaultHandler.new(comp_io, effects_io, seen))
  worker = SpinJobs::Worker.new(q, reg, lease_ms: 500, poll_ms: 10)
  8.times { worker.work_once }
  clock.advance(200)
  worker.work_once

  # Isolate retries from crash probes so a ready job cannot take the
  # retry's place. Use wall time for actual recovery, including the lease.
  live = SpinJobs::Queue.new(db)
  rec_us = 0
  ["after-claim", "after-effect"].each do |key|
    live.enqueue(key, "fault", key)
    acc_io.puts(key)
    acc_io.flush
    db.close
    pid = fork do
      child = SpinJobs::Queue.new(open_db(db_spec))
      job = child.claim(500)
      exit! 2 if job.nil? || job.key != key
      if key == "after-effect"
        effects_io.puts(key)
        effects_io.flush
        comp_io.puts(key)
        comp_io.flush
      end
      Process.kill("KILL", Process.pid)
      exit! 3
    end
    _, status = Process.wait2(pid)
    raise "crash point not reached" unless status.termsig == 9
    seen[key] = true if key == "after-effect"
    started = mono_us
    db = open_db(db_spec)
    live = SpinJobs::Queue.new(db)
    survivor = SpinJobs::Worker.new(live, reg, lease_ms: 500)
    while survivor.work_once == :idle
      raise "abandoned job not recovered" if mono_us - started > 5_000_000
      sleep 0.005
    end
    elapsed = mono_us - started
    rec_us = elapsed if elapsed > rec_us
  end
  # Independently check fencing while a newer claim is still active.
  q = SpinJobs::Queue.new(db, clock)
  q.enqueue("paused", "fault", "paused")
  acc_io.puts("paused")
  acc_io.close
  stale = q.claim(500)
  clock.advance(600)
  fresh = q.claim(500)
  stale_rejected = !q.finish(stale)
  raise "lease fencing failed" unless stale_rejected && q.finish(fresh)
  comp_io.puts("paused")
  effects_io.puts("paused")
  comp_io.close
  effects_io.close
  dump_queue_states(db, out_dir)
  write_kv(File.join(out_dir, "run.kv"), [
    ["mode", "fault"],
    ["stale_rejected", stale_rejected],
    ["recovery_ms", (rec_us / 1000.0).round(3)],
    ["reliability_note", "SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes"]
  ])
else
  warn "unknown mode: #{mode}"
  exit 1
end

db.close
