# Jobs Benchmark Report: `2026-12-26-vultr-jobs-pool-1`

- **Host:** Linux 6.8.0-155-generic (x86_64, 8 CPUs, 15.6 GiB)
- **Recorded:** 2026-12-26T16:54:32Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [x86_64-linux] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [gcc 13.3.0 (cc)]
- **Services:** Redis=Redis server v=8.12.2 sha=00000000:1 malloc=jemalloc-5.3.0 bits=64 build=4075812f0896f161; Postgres=postgres (PostgreSQL) 16.16 (Ubuntu 16.16-0ubuntu0.24.04.1); SQLite=3.45.1 2024-01-30 16:01:20 e876e51a0ed5c5b3126f52e532044363a014bc594cfefa87ffb5b82257ccalt1 (64-bit)

SpinKick pool workers = 1. Maximum jobs per claim = 1.
Sidekiq worker threads = 1.

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | 500,000 | 16,753 (16,474–16,986) | 14,482 (14,366–14,669) | 203.6 (200.3–207.7) | 471.2 (456.3–481.4) | 29388.4 (28955.4–29880.0) | 0 / 0 |
| spin-kick-native | 500,000 | 14,607 (14,598–15,109) | 11,287 (11,254–11,606) | 176.2 (172.3–176.9) | 115.7 (111.5–123.5) | 34118.5 (32970.5–34136.6) | 0 / 0 |

## Range overlap check (drain throughput)

Observed drain ranges did not overlap. This does not establish statistical significance.
