# Jobs Benchmark Report: `linux-single`

- **Host:** Linux 6.8.0-155-generic (x86_64, 8 CPUs, 15.6 GiB)
- **Recorded:** 2026-12-26T11:22:03Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [x86_64-linux] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [gcc 13.3.0 (cc)]
- **Rust / Go:** rustc 1.101.0 (4fe83d837 2026-12-22) / go version go1.22.2 linux/amd64
- **Services:** Redis=Redis server v=7.0.15 sha=00000000:0 malloc=jemalloc-5.3.0 bits=64 build=9d5b9ad0902a17d6; Postgres=postgres (PostgreSQL) 16.16 (Ubuntu 16.16-0ubuntu0.24.04.1); SQLite=3.45.1 2024-01-30 16:01:20 e876e51a0ed5c5b3126f52e532044363a014bc594cfefa87ffb5b82257ccalt1 (64-bit)

SpinKick drain uses one consumer. Maximum jobs per claim = 1.
Sidekiq worker threads = 5.

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | 5,000 | 15,605 (14,751–15,940) | 5,026 (4,987–5,060) | 59.0 (58.8–59.1) | 11.7 (11.7–13.4) | 308.8 (301.9–325.5) | 0 / 0 |
| spin-kick-cruby | 5,000 | 7,227 (7,131–8,246) | 5,512 (5,468–6,314) | 32.9 (32.9–33.0) | 3.5 (3.5–4.1) | 687.7 (602.8–697.6) | 0 / 0 |
| spin-kick-native | 5,000 | 9,770 (9,325–10,121) | 7,815 (7,507–7,873) | 27.2 (27.0–27.3) | 0.8 (0.7–0.9) | 511.1 (493.2–535.3) | 0 / 0 |

## Range overlap check (drain throughput)

Observed drain ranges did not overlap. This does not establish statistical significance.
