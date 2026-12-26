# Jobs benchmarks

Compare SpinJobs (SQLite and PostgreSQL), SpinKick (Redis), Sidekiq OSS, Rust Apalis, Go River, Go Asynq and Faktory with Ruby workers.

Run from the repository root with Ruby and Bundler, spin-off, Spinel, Python 3.9+, Rust, Go, Redis and PostgreSQL installed. Faktory needs Docker. Check out spin-kick next to benchmarks. Set SPIN_JOBS_LIB to the candidate's absolute lib directory for both setup and runs. Setup checks out v0.3.1 separately.

```sh
jobs/setup
jobs/run quick --suite smoke
jobs/run comparison --suite compare --rounds 3
SPIN_KICK_BATCH=1 jobs/run single --suite compare --systems spin-kick-native,sidekiq-oss-redis --workloads drain --drain-count 5000 --rounds 3
jobs/report single
ruby jobs/test/reconcile_test.rb
```

Use a fresh label per run. Each results directory contains the configuration, tool versions and raw rounds. Use `--suite full` for all systems. Unsupported workloads are marked explicitly. Apalis Redis is excluded from large drains after a 10,000-job stall.

## Native pool with matched worker counts

Vultr used 8 vCPUs and Redis 8.12.2 with AOF fsync every second. The runner
and Redis shared four CPU cores. The parent harness ran on the other four.
Spinel used four scheduler threads. SpinKick used one job per lease, with
its default 60-second lease and 24-hour deduplication window.

```sh
export SPIN_KICK_BATCH=1 SPINEL_WORKERS=4
for workers in 1 5; do
  jobs/run "pool-$workers" --suite compare --systems spin-kick-native,sidekiq-oss-redis \
    --workloads drain --rounds 3 --warmup 0 --drain-count 500000 \
    --spin-kick-workers "$workers" --concurrency "$workers"
done
```

Both systems preloaded the backlog and used a synchronized completion log.
SpinKick timing includes starting the pool and draining it to completion.
Sidekiq timing starts with its threads ready and ends when its last handler
records completion. Sidekiq OSS uses its standard fetch without lease recovery.

| Workers per system | Native SpinKick jobs/s | Sidekiq OSS jobs/s | SpinKick / Sidekiq peak RSS |
| ---: | ---: | ---: | ---: |
| 1 | 14,607 (14,598–15,109) | 16,753 (16,474–16,986) | 176 / 204 MiB |
| 5 | 29,258 (29,134–29,947) | 17,457 (16,405–17,626) | 178 / 209 MiB |

The table shows medians and observed throughput ranges. All 12 drains
reconciled all 500,000 jobs. The native recovery test killed a five-worker
process with five leases. Three other jobs were still ready. A replacement
pool completed all eight and duplicate submissions remained blocked.

[One worker](../results/linux-pool-1/jobs/REPORT.md) ·
[Five workers](../results/linux-pool-5/jobs/REPORT.md) ·
[Recovery log](../results/linux-pool-5/jobs/recovery.log)

## 500,000-job backlog drain

Compare SpinKick `612a0c9` and `62fca42` with Redis 8.12.2,
AOF every second, and one job per claim. Use the `SPIN_KICK_LIB`
and `SPIN_KICK_NATIVE` paths for each revision.

```sh
SPIN_KICK_BATCH=1 jobs/run backlog --suite compare --systems spin-kick-native,sidekiq-oss-redis --workloads drain --drain-count 500000 --rounds 1 --warmup 0
```

The Linux comparison alternates the revision order across three trials on the
same VPS. Each revision gets a fresh Redis and a Sidekiq OSS comparison with
five threads. SpinKick uses one worker, 60-second leases and the default
24-hour deduplication window. The handler records each completed ID.
The benchmark starts timing after the full backlog is queued.

| Linux 500k drain, median of 3 | Native before | Native after | Sidekiq OSS (matched runs) |
| --- | ---: | ---: | ---: |
| Jobs/s | 14,835 (14,588–14,867) | 16,220 (15,264–17,049) | 17,153 (17,116–17,431) |
| Jobs per CPU second, including preload | 13,003 | 14,058 | 10,876 |
| Estimated peak RSS (MiB) | 165.3 | 168.0 | 204.2 |

All 13 measured drains reconciled all 500,000 jobs. The optimized CRuby
runner drained 13,903 jobs/s in one separate run. The worker-kill test found
zero missing completions for SpinKick and two for Sidekiq OSS.

| Trial | Baseline | Candidate |
| --- | --- | --- |
| 1 | [Report](../results/linux-drain-before-1/jobs/REPORT.md) | [Report](../results/linux-drain-after-1/jobs/REPORT.md) |
| 2 | [Report](../results/linux-drain-before-2/jobs/REPORT.md) | [Report](../results/linux-drain-after-2/jobs/REPORT.md) |
| 3 | [Report](../results/linux-drain-before-3/jobs/REPORT.md) | [Report](../results/linux-drain-after-3/jobs/REPORT.md) |

[CRuby run](../results/linux-drain-cruby/jobs/REPORT.md) ·
[Fault and recovery](../results/linux-drain-fault/jobs/REPORT.md)

## Redis 8 bulk enqueue and backlog memory

Use Redis 8.12.2 with AOF and fsync every second. Compare SpinKick `3e56490`
and `612a0c9` on the same host. Set `SPIN_KICK_LIB` and `SPIN_KICK_NATIVE`
to each revision's library and native runner. Use a fresh label for each run.

```sh
jobs/run bulk --suite compare --systems spin-kick-native,sidekiq-oss-redis,spin-kick-cruby --workloads enqueue_bulk --rounds 3 --warmup 1 --enqueue-count 100000
jobs/redis_memory 1000000 /path/to/before/lib /path/to/after/lib
```

The workload uses unique input keys with SpinKick's default 24-hour
deduplication. Sidekiq OSS uses its standard bulk API. The memory probe
subtracts idle Redis allocation at a verified depth of one million jobs.
Its byte counts exclude worker memory and vary by allocator.

| Metric | Native before | Native after | Sidekiq OSS |
| --- | ---: | ---: | ---: |
| Linux bulk enqueues/s (100k, median of 3) | 190,527 | 248,660 | 217,652 |
| Linux Redis bytes per queued job (1M) | 151.64 | 131.12 | 168.15 |
| macOS bulk enqueues/s (100k, median of 3) | 153,943 | 234,070 | 244,021 |
| macOS Redis bytes per queued job (1M) | 159.46 | 147.40 | 168.31 |

In one Linux scale run, native SpinKick enqueued 209,793 jobs/s at 241 MiB
estimated RSS, versus Sidekiq's 218,584 jobs/s at 386 MiB. With a 500,000-job
backlog, SpinKick drained 12,883 jobs/s at 168 MiB and Sidekiq drained 16,072
jobs/s at 210 MiB. Both drained every job. The worker-kill test observed zero
missing completions for SpinKick and two for Sidekiq OSS.

| Host | Before | After | Scale, memory and worker crashes |
| --- | --- | --- | --- |
| Linux (8 vCPUs) | [Report](../results/linux-bulk-before/jobs/REPORT.md) | [Report](../results/linux-bulk-after/jobs/REPORT.md) | [Report](../results/linux-bulk-scale/jobs/REPORT.md), [memory](../results/linux-bulk-scale/jobs/memory.json) |
| macOS | [Report](../results/mac-bulk-before/jobs/REPORT.md) | [Report](../results/mac-bulk-after/jobs/REPORT.md) | [Report](../results/mac-bulk-scale/jobs/REPORT.md), [memory](../results/mac-bulk-scale/jobs/memory.json) |

## SpinKick single-job comparison

On the same Linux server, rebuild the native runner with SpinKick `8ce7385`
([before](../results/linux-worker-before/jobs/REPORT.md)) and `3e56490`
([after](../results/linux-worker-after/jobs/REPORT.md)). Use a fresh label for each run.

```sh
SPIN_KICK_BATCH=1 jobs/run worker --suite compare --systems spin-kick-native,sidekiq-oss-redis,spin-kick-cruby --workloads drain,enqueue_bulk --rounds 3 --warmup 1 --drain-count 20000 --enqueue-count 100000
jobs/redis_memory 1000000 /path/to/before/lib /path/to/after/lib
```

At one job per claim the runner uses `Worker#drain` with no event callback.
Both revisions use the same handler, 60-second leases, 24-hour deduplication
and Redis AOF with fsync every second. Sidekiq OSS uses its standard fetch
and bulk push APIs. These are different delivery guarantees.

| Median of three rounds | Native before | Native after | CRuby after | Sidekiq (5 threads, after) |
| --- | ---: | ---: | ---: | ---: |
| Jobs drained/s | 9,425 | 14,497 | 11,850 | 14,534 |
| Bulk enqueues/s | 60,770 | 166,008 | 125,636 | 198,564 |
| Bulk RSS estimate (MiB) | 58.3 | 48.2 | 54.3 | 68.8 |
| Jobs per CPU second, including preload | 7,834 | 13,014 | 10,149 | 7,627 |

Native and Sidekiq drain ranges overlap. Sidekiq varied between runs, including
a median of 16,220 jobs/s during the baseline. In the single 500,000-job run,
Sidekiq drained 17,027 jobs/s at 204 MiB estimated RSS and native SpinKick
drained 13,993 jobs/s at 255 MiB. For additional controls see
[one thread](../results/linux-worker-one/jobs/REPORT.md),
[crashes and latency](../results/linux-worker-check/jobs/REPORT.md) and
[one scale run](../results/linux-worker-scale/jobs/REPORT.md).
With one thread each, native SpinKick and Sidekiq drained 14,573 and
14,462 jobs/s respectively. Those ranges also overlap.

The [memory probe](../results/linux-worker-scale/jobs/memory.json) uses
`redis-cli INFO memory` to subtract empty-server allocation from loaded
allocation after verifying the ready list depth. At one million pending jobs,
SpinKick fell from 295 to 230 bytes/job (22% less). Sidekiq used 168 bytes/job
with its standard bulk API, which has no keyed deduplication. This excludes
worker RSS.

## Reading the results

- Drain measures a preloaded backlog. SpinKick uses one consumer and defaults **in this benchmark** to 16 jobs per claim. The production pool defaults to one. Sidekiq uses five threads by default and starts timing after worker readiness. Enqueue checks accepted IDs only.
- Drain and mixed runs require one completion per accepted ID. Fault runs kill workers before and after a side effect. The handler suppresses repeated effects. Missing completions alone cannot tell you whether an effect happened.
- CPU includes startup and preload. Service CPU and memory are sampled. Short runs and Docker costs make efficiency comparisons especially uncertain. Mixed achieved rate measures producer pacing.
- Linux used 8 vCPUs and 16 GiB, with CPUs 0–3 for workers and services and 4–7 for the harness and mixed producer. The earlier comparison used SpinJobs 295d1d5 and SpinKick 9356f4d. Single-round scale and SQL runs are exploratory.

### Earlier reports

| Host | Redis drain | Single claim | Scale | SQL | Mixed | Crash |
| --- | --- | --- | --- | --- | --- | --- |
| Linux | [Ruby, Rust, Go](../results/linux-redis/jobs/REPORT.md) | [Control](../results/linux-single/jobs/REPORT.md) | [500k/1M](../results/linux-scale/jobs/REPORT.md) | [SQL](../results/linux-sql/jobs/REPORT.md) | [Latency](../results/linux-mixed/jobs/REPORT.md) | [Recovery](../results/linux-crash/jobs/REPORT.md) |
| macOS | [Includes Faktory](../results/mac-review-cross/jobs/REPORT.md) | [Control](../results/mac-review-single/jobs/REPORT.md) | [500k/1M](../results/mac-review-scale/jobs/REPORT.md) | [SQL](../results/mac-review-sql/jobs/REPORT.md) | [Latency](../results/mac-review-batch/jobs/REPORT.md) | [Recovery](../results/mac-review-single/jobs/REPORT.md) |
