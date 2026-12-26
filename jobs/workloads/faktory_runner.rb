#!/usr/bin/env ruby
# frozen_string_literal: true

# Faktory + Ruby worker benchmark runner (separate Faktory server configuration).
#
# Modes:
#   enqueue       <faktory_url> <out_dir> <count> <single|bulk>
#   drain         <faktory_url> <out_dir> <count> <poll_ms>
#   fault         <faktory_url> <out_dir>

require "faktory"
require "json"

def mono_us
  Process.clock_gettime(Process::CLOCK_MONOTONIC, :microsecond)
end

def write_kv(path, pairs)
  File.open(path, "w") { |f| pairs.each { |k, v| f.puts("#{k}=#{v}") } }
end

mode = ARGV[0]
faktory_url = ARGV[1]
out_dir = ARGV[2]

if mode.nil? || faktory_url.nil? || out_dir.nil?
  warn "usage: faktory_runner <mode> <faktory_url> <out_dir> [args...]"
  exit 1
end

ENV["FAKTORY_URL"] = faktory_url

case mode
when "enqueue"
  count = (ARGV[3] || "1000").to_i
  style = ARGV[4] || "bulk"
  client = Faktory::Client.new(url: faktory_url)
  acc_io = File.open(File.join(out_dir, "accepted.txt"), "w")
  t0 = mono_us
  if style == "single"
    count.times do |i|
      key = "job-#{i}"
      client.push("jid" => "j#{i}", "jobtype" => "BenchNoop", "args" => [key], "queue" => "default")
      acc_io.puts(key)
    end
  else
    batch = 500
    i = 0
    while i < count
      stop = [i + batch, count].min
      jobs = (i...stop).map { |j| { "jid" => "j#{j}", "jobtype" => "BenchNoop", "args" => ["job-#{j}"], "queue" => "default" } }
      client.push_bulk(jobs)
      (i...stop).each { |j| acc_io.puts("job-#{j}") }
      i = stop
    end
  end
  elapsed_us = mono_us - t0
  acc_io.close
  client.close
  write_kv(File.join(out_dir, "run.kv"), [
    ["mode", "enqueue"],
    ["style", style],
    ["count", count],
    ["elapsed_ms", (elapsed_us / 1000.0).round(3)],
    ["rate_per_sec", (count * 1_000_000.0 / [elapsed_us, 1].max).round(2)]
  ])

when "drain"
  count = (ARGV[3] || "1000").to_i
  client = Faktory::Client.new(url: faktory_url)
  acc_io = File.open(File.join(out_dir, "accepted.txt"), "w")
  t_enq0 = mono_us
  batch = 500
  i = 0
  while i < count
    stop = [i + batch, count].min
    jobs = (i...stop).map { |j| { "jid" => "j#{j}", "jobtype" => "BenchNoop", "args" => ["job-#{j}"], "queue" => "default" } }
    client.push_bulk(jobs)
    (i...stop).each { |j| acc_io.puts("job-#{j}") }
    i = stop
  end
  enq_us = mono_us - t_enq0
  acc_io.close

  comp_io = File.open(File.join(out_dir, "completions.txt"), "w")
  completed = 0
  handler_us = 0
  t0 = mono_us
  while completed < count
    job = client.fetch("default")
    break unless job

    th0 = mono_us
    comp_io.puts(job["args"][0])
    completed += 1
    handler_us += (mono_us - th0)
    client.ack(job["jid"])
  end
  elapsed_us = mono_us - t0
  comp_io.close
  client.close
  File.write(File.join(out_dir, "failed.txt"), "")
  File.write(File.join(out_dir, "outstanding.txt"), "")
  storage_us = [elapsed_us - handler_us, 0].max
  write_kv(File.join(out_dir, "run.kv"), [
    ["mode", "drain"],
    ["count", count],
    ["completed", completed],
    ["enqueue_ms", (enq_us / 1000.0).round(3)],
    ["elapsed_ms", (elapsed_us / 1000.0).round(3)],
    ["rate_per_sec", (completed * 1_000_000.0 / [elapsed_us, 1].max).round(2)],
    ["handler_ms", (handler_us / 1000.0).round(3)],
    ["storage_wait_ms", (storage_us / 1000.0).round(3)]
  ])
else
  warn "unsupported mode for faktory_runner: #{mode}"
  exit 1
end
