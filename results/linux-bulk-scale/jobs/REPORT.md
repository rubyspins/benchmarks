# Jobs Benchmark Report: `linux-bulk-scale`

- **Host:** Linux 6.8.0-155-generic (x86_64, 8 CPUs, 15.6 GiB)
- **Recorded:** 2026-12-26T12:23:59Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [x86_64-linux] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [gcc 13.3.0 (cc)]
- **Services:** Redis=Redis server v=8.12.2 sha=00000000:1 malloc=jemalloc-5.3.0 bits=64 build=4075812f0896f161; Postgres=postgres (PostgreSQL) 16.16 (Ubuntu 16.16-0ubuntu0.24.04.1); SQLite=3.45.1 2024-01-30 16:01:20 e876e51a0ed5c5b3126f52e532044363a014bc594cfefa87ffb5b82257ccalt1 (64-bit)

SpinKick drain uses one consumer. Maximum jobs per claim = 1.
Sidekiq worker threads = 5.

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Enqueue throughput

| System | Style | Count | Enqueues/s (median, range) | RSS estimate (MiB) | Accepted IDs |
| --- | --- | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | bulk | 1,000,000 | 218,584 | 386.4 | ok |
| spin-kick-cruby | bulk | 1,000,000 | 190,112 | 243.2 | ok |
| spin-kick-native | bulk | 1,000,000 | 209,793 | 241.3 | ok |

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | 500,000 | 16,072 | 10,198 | 210.1 | 1475.4 | 29635.6 | 0 / 0 |
| spin-kick-cruby | 500,000 | 11,700 | 10,202 | 175.1 | 293.5 | 42441.9 | 0 / 0 |
| spin-kick-native | 500,000 | 12,883 | 11,380 | 168.0 | 93.9 | 38715.7 | 0 / 0 |

## Fault & crash recovery

| System | Accepted | Unique Completed | Failed | Missing | Duplicates (Suppressed) | Stale Ack Rejected | Recovery (ms) | Notes |
| --- | ---: | ---: | ---: | ---: | --- | --- | ---: | --- |
| sidekiq-oss-redis | 2 | 0 | 0 | 2 | 0 (0) |  | – | SIGKILL inside Sidekiq OSS handlers before and after an effect |
| spin-kick-cruby | 11 | 10 | 1 | 0 | 1 (1) | true | 519.5 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |
| spin-kick-native | 11 | 10 | 1 | 0 | 1 (1) | true | 502.1 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |
