# Jobs Benchmark Report: `mac-review-scale`

- **Host:** macOS 15.8.1 (arm64, 10 CPUs, 64.0 GiB)
- **Recorded:** 2026-12-26T11:10:05Z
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
| sidekiq-oss-redis | bulk | 1,000,000 | 266,506 | 248.5 | ok |
| spin-kick-cruby | bulk | 1,000,000 | 41,883 | 408.5 | ok |
| spin-kick-native | bulk | 1,000,000 | 67,177 | 350.8 | ok |

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | 500,000 | 25,249 | 15,077 | 142.9 | 668.0 | 19134.6 | 0 / 0 |
| spin-kick-cruby | 500,000 | 34,653 | 20,674 | 227.1 | 124.3 | 14304.3 | 0 / 0 |
| spin-kick-native | 500,000 | 39,557 | 23,680 | 231.5 | 67.1 | 12572.7 | 0 / 0 |
