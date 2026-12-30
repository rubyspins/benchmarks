# Jobs benchmarks

`spin-jobs` (SQLite and PostgreSQL) and `spin-kick` (Redis), next to Sidekiq OSS, Apalis, River, Asynq and Faktory. Every run checks that each accepted job finished.

```sh
jobs/setup                                  # gems, native, Rust and Go runners
jobs/run smoke                              # a quick check
jobs/run compare --suite compare --rounds 3
```

Needs Ruby, Python 3.9+, Redis, PostgreSQL 16, Rust and Go. Native runs need [Spinel](https://github.com/matz/spinel) on `PATH` or in `SPINEL_BIN`; Faktory needs Docker. `jobs/ruby/Gemfile` pins the gems. To measure a checkout, set `SPIN_JOBS_LIB` or `SPIN_KICK_LIB` to its `lib` for both setup and runs.

Results go to `results/<label>/jobs`. Git keeps the report and the manifest, not the raw rounds.

## spin-jobs 0.4.1

30 December 2026, `spin-off` 0.17.0, one worker on a quiet Apple M1 Max. The median of three rounds:

| | Drain 5,000, jobs/s | Queue one by one, jobs/s | Queue in bulk, jobs/s | Latency p50 / p95, ms | Memory, MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| SQLite, CRuby | 18,015 | 30,687 | 298,811 | 18 / 39 | 34 |
| SQLite, native | 10,092 | 27,664 | 398,057 | 18 / 41 | 12 |
| PostgreSQL, CRuby | 826 | 13,284 | 72,824 | 4 / 23 | 116 |
| PostgreSQL, native | 807 | 12,933 | 87,758 | 4 / 23 | 87 |

Latency runs from queueing to the end of the job, at 40 jobs a second with small HTTP calls. Memory is from the drain. [Report with ranges](../results/2026-12-30-mac-spin-jobs/jobs/REPORT.md).

On PostgreSQL, 0.4.1 sorts the whole backlog for every claim, so draining slows down as more jobs wait. A fix is in [spin-jobs#37](https://github.com/rubyspins/spin-jobs/pull/37).

```sh
RUBYOPT=--yjit jobs/run spin-jobs --suite spin-jobs --rounds 3 --drain-count 5000 --enqueue-count 10000 --mixed-count 200
```

## spin-kick and Sidekiq

26 December 2026, `spin-kick` 0.1.0 (native) and Sidekiq OSS 8.1.8, on a Vultr server with 8 vCPUs and Redis 8.12.2 (AOF, fsync every second). Draining 500,000 queued jobs, the median and range of three rounds:

| Workers each | spin-kick, jobs/s | Sidekiq, jobs/s | Memory, MiB |
| ---: | ---: | ---: | ---: |
| 1 | 14,607 (14,598–15,109) | 16,753 (16,474–16,986) | 176 / 204 |
| 5 | 29,258 (29,134–29,947) | 17,457 (16,405–17,626) | 178 / 209 |

Reports: [one worker](../results/2026-12-26-vultr-jobs-pool-1/jobs/REPORT.md), [five workers](../results/2026-12-26-vultr-jobs-pool-5/jobs/REPORT.md), [recovery after a killed pool](../results/2026-12-26-vultr-jobs-pool-5/jobs/recovery.log).

```sh
export SPIN_KICK_BATCH=1 SPINEL_WORKERS=4
jobs/run pool-5 --suite compare --systems spin-kick-native,sidekiq-oss-redis --workloads drain \
  --rounds 3 --warmup 0 --drain-count 500000 --spin-kick-workers 5 --concurrency 5
```

Just before 0.1.0, on the same server: queueing 100,000 jobs in bulk ran at 248,660 a second (Sidekiq 217,652), and each of a million waiting jobs took 131 bytes in Redis (Sidekiq 168). [Report](../results/2026-12-26-vultr-jobs-bulk/jobs/REPORT.md), [memory](../results/2026-12-26-vultr-jobs-bulk/jobs/memory.json), measured with `jobs/redis_memory 1000000`.

## Read them with care

- The guarantees differ. `spin-kick` leases each job, so another worker finishes it after a crash, and it refuses duplicate keys for 24 hours. Sidekiq OSS does neither: a killed worker loses the job it holds.
- `spin-kick` starts its pool inside the timed part. Sidekiq's threads are ready before the clock starts.
- River runs with its default settings, which fetch ten jobs every 100 ms here, so its drain rate shows that limit and not its speed.
- Apalis on Redis stalls on a backlog of 10,000 jobs, so it is left out from 8,000 up.
- CPU includes startup and queueing. Memory adds the peaks of the runner and the services.
