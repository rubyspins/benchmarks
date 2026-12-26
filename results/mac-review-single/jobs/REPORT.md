# Jobs Benchmark Report: `mac-review-single`

- **Host:** macOS 15.8.1 (arm64, 10 CPUs, 64.0 GiB)
- **Recorded:** 2026-12-26T11:16:17Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [arm64-darwin24] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [apple clang 17.0.0 (cc)]
- **Rust / Go:** rustc 1.100.1 (20ddd0171 2026-11-25) (Homebrew) / go version go1.27.1 darwin/arm64
- **Services:** Redis=Redis server v=8.12.2 sha=00000000:1 malloc=libc bits=64 build=655009078d4f6ff5; Postgres=postgres (PostgreSQL) 16.16 (Homebrew); SQLite=3.43.2 2023-10-10 13:08:14 1b37c146ee9ebb7acd0160c0ab1fd11017a419fa8a3187386ed8cb32b709aapl (64-bit)

SpinKick drain uses one consumer. Maximum jobs per claim = 1.
Sidekiq worker threads = 5.

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | 10,000 | 21,116 (20,181–24,286) | 8,968 (8,703–9,606) | 56.5 (56.1–57.8) | 12.9 (12.9–14.4) | 460.6 (398.8–481.1) | 0 / 0 |
| spin-kick-cruby | 10,000 | 8,628 (6,916–9,127) | 8,497 (7,936–8,654) | 32.3 (32.3–33.2) | 8.3 (6.7–9.0) | 1149.9 (1088.9–1437.5) | 0 / 0 |
| spin-kick-native | 10,000 | 9,672 (4,765–10,269) | 9,872 (7,640–9,999) | 27.7 (26.1–28.1) | 4.1 (2.3–4.6) | 1029.8 (971.5–2094.2) | 0 / 0 |

## Fault & crash recovery

| System | Accepted | Unique Completed | Failed | Missing | Duplicates (Suppressed) | Stale Ack Rejected | Recovery (ms) | Notes |
| --- | ---: | ---: | ---: | ---: | --- | --- | ---: | --- |
| sidekiq-oss-redis | 2 | 0 | 0 | 2 | 0 (0) |  | – | SIGKILL inside Sidekiq OSS handlers before and after an effect |
| spin-kick-cruby | 11 | 10 | 1 | 0 | 1 (1) | true | 513.6 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |
| spin-kick-native | 11 | 10 | 1 | 0 | 1 (1) | true | 504.2 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |

## Range overlap check (drain throughput)

- **Inconclusive (ranges overlap):** `spin-kick-cruby` (6,916–9,127) vs `spin-kick-native` (4,765–10,269)
