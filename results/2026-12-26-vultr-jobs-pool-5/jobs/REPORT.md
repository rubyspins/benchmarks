# Jobs Benchmark Report: `2026-12-26-vultr-jobs-pool-5`

- **Host:** Linux 6.8.0-155-generic (x86_64, 8 CPUs, 15.6 GiB)
- **Recorded:** 2026-12-26T16:58:12Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [x86_64-linux] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [gcc 13.3.0 (cc)]
- **Services:** Redis=Redis server v=8.12.2 sha=00000000:1 malloc=jemalloc-5.3.0 bits=64 build=4075812f0896f161; Postgres=postgres (PostgreSQL) 16.16 (Ubuntu 16.16-0ubuntu0.24.04.1); SQLite=3.45.1 2024-01-30 16:01:20 e876e51a0ed5c5b3126f52e532044363a014bc594cfefa87ffb5b82257ccalt1 (64-bit)

SpinKick pool workers = 5. Maximum jobs per claim = 1.
Sidekiq worker threads = 5.

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | 500,000 | 17,457 (16,405–17,626) | 10,991 (10,469–11,131) | 208.7 (143.0–211.6) | 1443.8 (1365.4–1566.7) | 27198.6 (27002.5–28911.4) | 0 / 0 |
| spin-kick-native | 500,000 | 29,258 (29,134–29,947) | 14,306 (14,258–14,938) | 178.4 (174.5–178.6) | 317.6 (243.9–333.8) | 16755.6 (16452.4–16844.6) | 0 / 0 |

## Range overlap check (drain throughput)

Observed drain ranges did not overlap. This does not establish statistical significance.
