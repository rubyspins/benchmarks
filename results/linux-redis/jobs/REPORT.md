# Jobs Benchmark Report: `linux-redis`

- **Host:** Linux 6.8.0-155-generic (x86_64, 8 CPUs, 15.6 GiB)
- **Recorded:** 2026-12-26T11:20:00Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [x86_64-linux] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [gcc 13.3.0 (cc)]
- **Rust / Go:** rustc 1.101.0 (4fe83d837 2026-12-22) / go version go1.22.2 linux/amd64
- **Services:** Redis=Redis server v=7.0.15 sha=00000000:0 malloc=jemalloc-5.3.0 bits=64 build=9d5b9ad0902a17d6; Postgres=postgres (PostgreSQL) 16.16 (Ubuntu 16.16-0ubuntu0.24.04.1); SQLite=3.45.1 2024-01-30 16:01:20 e876e51a0ed5c5b3126f52e532044363a014bc594cfefa87ffb5b82257ccalt1 (64-bit)

SpinKick drain uses one consumer. Maximum jobs per claim = 16.
Sidekiq worker threads = 5.

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| apalis-redis | 5,000 | 10,265 (9,757–11,294) | 4,762 (4,690–5,184) | 29.5 (29.3–29.5) | 0.1 (0.1–0.2) | 486.9 (442.6–512.3) | 0 / 0 |
| asynq-redis | 5,000 | 13,554 (12,382–14,086) | 4,186 (3,812–4,294) | 39.6 (39.6–39.8) | 20.7 (20.1–23.4) | 348.2 (334.9–380.4) | 0 / 0 |
| sidekiq-oss-redis | 5,000 | 14,778 (12,645–14,887) | 4,757 (4,574–5,084) | 58.9 (58.9–59.0) | 13.1 (12.6–18.9) | 325.7 (322.7–376.5) | 0 / 0 |
| spin-kick-cruby | 5,000 | 23,142 (23,002–26,062) | 12,463 (12,056–13,038) | 33.2 (33.0–33.2) | 2.6 (2.3–2.8) | 213.3 (189.5–214.8) | 0 / 0 |
| spin-kick-native | 5,000 | 39,558 (38,369–41,108) | 22,942 (22,372–23,645) | 27.3 (27.2–27.4) | 0.5 (0.4–0.5) | 125.9 (121.2–129.8) | 0 / 0 |

## Range overlap check (drain throughput)

- **Inconclusive (ranges overlap):** `asynq-redis` (12,382–14,086) vs `sidekiq-oss-redis` (12,645–14,887)
