# Jobs Benchmark Report: `2026-12-26-mac-sidekiq-500k`

- **Host:** macOS 15.8.1 (arm64, 10 CPUs, 64.0 GiB)
- **Recorded:** 2026-12-26T08:01:17Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [arm64-darwin24] (YJIT=false)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [apple clang 17.0.0 (cc)]
- **Rust / Go:** rustc 1.100.1 (20ddd0171 2026-11-25) (Homebrew) / go version go1.27.1 darwin/arm64
- **Services:** Redis=Redis server v=8.12.2 sha=00000000:1 malloc=libc bits=64 build=655009078d4f6ff5; Postgres=postgres (PostgreSQL) 16.16 (Homebrew); SQLite=3.43.2 2023-10-10 13:08:14 1b37c146ee9ebb7acd0160c0ab1fd11017a419fa8a3187386ed8cb32b709aapl (64-bit)

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

**Historical run.** The earlier harness included embedded Sidekiq startup in drain timing, could miss runner CPU and memory, and simulated worker crashes. Use the review runs for comparisons.

## Enqueue throughput

| System | Style | Count | Enqueues/s (median, range) | RSS estimate (MiB) | Accepted IDs |
| --- | --- | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | bulk | 1,000,000 | 39,755 | 221.7 | ok |

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | 500,000 | 2,869 | 7,309 | 141.5 | 4298.7 | 169977.8 | 0 / 0 |
