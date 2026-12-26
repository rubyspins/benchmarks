# Jobs Benchmark Report: `mac-review-cross`

- **Host:** macOS 15.8.1 (arm64, 10 CPUs, 64.0 GiB)
- **Recorded:** 2026-12-26T11:12:36Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [arm64-darwin24] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [apple clang 17.0.0 (cc)]
- **Rust / Go:** rustc 1.100.1 (20ddd0171 2026-11-25) (Homebrew) / go version go1.27.1 darwin/arm64
- **Services:** Redis=Redis server v=8.12.2 sha=00000000:1 malloc=libc bits=64 build=655009078d4f6ff5; Postgres=postgres (PostgreSQL) 16.16 (Homebrew); SQLite=3.43.2 2023-10-10 13:08:14 1b37c146ee9ebb7acd0160c0ab1fd11017a419fa8a3187386ed8cb32b709aapl (64-bit)

SpinKick drain uses one consumer. Maximum jobs per claim = 16.
Sidekiq worker threads = 5.

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| apalis-redis | 5,000 | 12,526 (11,814–15,188) | 7,398 (7,014–8,043) | 21.8 (21.7–22.1) | 0.1 (0.1–0.1) | 399.1 (329.1–423.1) | 0 / 0 |
| asynq-redis | 5,000 | 12,969 (12,448–13,622) | 4,739 (4,623–4,887) | 35.6 (35.4–36.3) | 12.6 (12.4–13.5) | 372.9 (354.7–388.2) | 0 / 0 |
| faktory-ruby | 5,000 | 732 (311–757) | – | 81.3 (76.7–84.8) | 11.4 (11.0–14.3) | 6819.9 (6590.4–16053.4) | 0 / 0 |
| sidekiq-oss-redis | 5,000 | 22,717 (22,142–23,045) | 7,095 (6,953–7,358) | 53.4 (53.3–53.7) | 6.8 (6.3–7.1) | 213.8 (209.9–219.0) | 0 / 0 |
| spin-kick-cruby | 5,000 | 30,595 (29,997–31,093) | 17,347 (17,309–18,177) | 30.8 (29.6–30.9) | 1.7 (1.5–1.7) | 161.7 (159.3–165.0) | 0 / 0 |
| spin-kick-native | 5,000 | 33,792 (32,689–38,545) | 25,491 (24,079–26,125) | 24.1 (23.7–24.8) | 0.5 (0.5–0.5) | 147.4 (129.2–152.4) | 0 / 0 |

## Range overlap check (drain throughput)

- **Inconclusive (ranges overlap):** `apalis-redis` (11,814–15,188) vs `asynq-redis` (12,448–13,622)
