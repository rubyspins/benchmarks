# Jobs Benchmark Report: `mac-review-batch`

- **Host:** macOS 15.8.1 (arm64, 10 CPUs, 64.0 GiB)
- **Recorded:** 2026-12-26T11:17:03Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [arm64-darwin24] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [apple clang 17.0.0 (cc)]
- **Rust / Go:** rustc 1.100.1 (20ddd0171 2026-11-25) (Homebrew) / go version go1.27.1 darwin/arm64
- **Services:** Redis=Redis server v=8.12.2 sha=00000000:1 malloc=libc bits=64 build=655009078d4f6ff5; Postgres=postgres (PostgreSQL) 16.16 (Homebrew); SQLite=3.43.2 2023-10-10 13:08:14 1b37c146ee9ebb7acd0160c0ab1fd11017a419fa8a3187386ed8cb32b709aapl (64-bit)

SpinKick drain uses one consumer. Maximum jobs per claim = 16.
Sidekiq worker threads = 5.

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Enqueue throughput

| System | Style | Count | Enqueues/s (median, range) | RSS estimate (MiB) | Accepted IDs |
| --- | --- | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | bulk | 50,000 | 103,019 (101,993–168,528) | 59.3 (58.9–60.2) | ok |
| spin-kick-cruby | bulk | 50,000 | 27,608 (21,664–50,057) | 43.4 (42.7–43.7) | ok |
| spin-kick-native | bulk | 50,000 | 31,732 (30,348–53,906) | 42.3 (41.8–42.6) | ok |

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | 10,000 | 18,725 (15,072–19,026) | 8,409 (8,305–8,923) | 56.8 (56.6–57.5) | 14.8 (14.5–15.2) | 519.6 (510.4–648.7) | 0 / 0 |
| spin-kick-cruby | 10,000 | 16,373 (15,045–24,102) | 16,383 (14,823–16,526) | 33.9 (33.9–34.2) | 4.1 (3.9–5.4) | 605.4 (410.8–660.8) | 0 / 0 |
| spin-kick-native | 10,000 | 26,132 (13,481–32,947) | 21,575 (14,819–23,846) | 27.9 (26.8–28.4) | 1.2 (1.1–2.2) | 381.4 (302.5–739.6) | 0 / 0 |

## Mixed workload (end-to-end latency & idle wake-up)

| System | Target / Producer (j/s) | Wake-up (ms) | p50 (ms) | p95 (ms) | p99 (ms) | RSS estimate (MiB) | Missing / Dup |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | 40.0 / 40.3 | 18.0 (15.0–44.0) | 5.0 (4.0–6.0) | 23.0 (21.0–34.0) | 36.0 (23.0–44.0) | 86.2 (85.6–86.3) | 0 / 0 |
| spin-kick-cruby | 40.0 / 40.4 | 5.0 (4.0–5.0) | 5.0 (4.0–8.0) | 22.0 (21.0–34.0) | 41.0 (23.0–47.0) | 46.8 (45.7–46.8) | 0 / 0 |
| spin-kick-native | 40.0 / 40.3 | 5.0 (5.0–5.0) | 6.0 (5.0–7.0) | 45.0 (20.0–54.0) | 62.0 (25.0–72.0) | 16.8 (16.8–16.8) | 0 / 0 |

## Range overlap check (drain throughput)

- **Inconclusive (ranges overlap):** `sidekiq-oss-redis` (15,072–19,026) vs `spin-kick-cruby` (15,045–24,102)
- **Inconclusive (ranges overlap):** `sidekiq-oss-redis` (15,072–19,026) vs `spin-kick-native` (13,481–32,947)
- **Inconclusive (ranges overlap):** `spin-kick-cruby` (15,045–24,102) vs `spin-kick-native` (13,481–32,947)
