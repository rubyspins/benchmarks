# Jobs Benchmark Report: `linux-worker-before`

- **Host:** Linux 6.8.0-155-generic (x86_64, 8 CPUs, 15.6 GiB)
- **Recorded:** 2026-12-26T11:58:28Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [x86_64-linux] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [gcc 13.3.0 (cc)]
- **Services:** Redis=Redis server v=7.0.15 sha=00000000:0 malloc=jemalloc-5.3.0 bits=64 build=9d5b9ad0902a17d6; Postgres=postgres (PostgreSQL) 16.16 (Ubuntu 16.16-0ubuntu0.24.04.1); SQLite=3.45.1 2024-01-30 16:01:20 e876e51a0ed5c5b3126f52e532044363a014bc594cfefa87ffb5b82257ccalt1 (64-bit)

SpinKick drain uses one consumer. Maximum jobs per claim = 1.
Sidekiq worker threads = 5.

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Enqueue throughput

| System | Style | Count | Enqueues/s (median, range) | RSS estimate (MiB) | Accepted IDs |
| --- | --- | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | bulk | 100,000 | 193,758 (189,832–196,115) | 68.8 (68.7–68.8) | ok |
| spin-kick-cruby | bulk | 100,000 | 47,537 (43,962–52,954) | 61.7 (61.6–62.0) | ok |
| spin-kick-native | bulk | 100,000 | 60,770 (53,491–61,517) | 58.3 (58.2–58.6) | ok |

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | 20,000 | 16,220 (13,615–17,488) | 8,171 (7,281–8,668) | 61.6 (61.3–61.6) | 52.8 (51.8–65.2) | 1180.2 (1091.8–1403.8) | 0 / 0 |
| spin-kick-cruby | 20,000 | 8,843 (7,700–9,339) | 6,958 (6,170–7,331) | 37.8 (37.8–38.0) | 14.7 (12.6–15.2) | 2247.0 (2129.0–2582.3) | 0 / 0 |
| spin-kick-native | 20,000 | 9,425 (8,415–10,140) | 7,834 (7,117–8,339) | 33.5 (33.5–33.7) | 3.5 (3.4–5.0) | 2118.6 (1969.0–2371.9) | 0 / 0 |

## Range overlap check (drain throughput)

- **Inconclusive (ranges overlap):** `spin-kick-cruby` (7,700–9,339) vs `spin-kick-native` (8,415–10,140)
