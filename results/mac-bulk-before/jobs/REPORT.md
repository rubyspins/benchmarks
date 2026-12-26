# Jobs Benchmark Report: `mac-bulk-before`

- **Host:** macOS 15.8.1 (arm64, 10 CPUs, 64.0 GiB)
- **Recorded:** 2026-12-26T12:17:18Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [arm64-darwin24] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [apple clang 17.0.0 (cc)]
- **Rust / Go:** rustc 1.100.1 (20ddd0171 2026-11-25) (Homebrew) / go version go1.27.1 darwin/arm64
- **Services:** Redis=Redis server v=8.12.2 sha=00000000:1 malloc=libc bits=64 build=655009078d4f6ff5; Postgres=postgres (PostgreSQL) 16.16 (Homebrew); SQLite=3.43.2 2023-10-10 13:08:14 1b37c146ee9ebb7acd0160c0ab1fd11017a419fa8a3187386ed8cb32b709aapl (64-bit)

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Enqueue throughput

| System | Style | Count | Enqueues/s (median, range) | RSS estimate (MiB) | Accepted IDs |
| --- | --- | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | bulk | 100,000 | 229,119 (228,897–231,987) | 64.8 (64.3–65.1) | ok |
| spin-kick-cruby | bulk | 100,000 | 124,893 (123,573–125,151) | 45.9 (45.7–46.1) | ok |
| spin-kick-native | bulk | 100,000 | 153,943 (153,857–156,683) | 35.4 (35.1–35.4) | ok |
