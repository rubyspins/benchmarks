# Jobs Benchmark Report: `mac-review-sql`

- **Host:** macOS 15.8.1 (arm64, 10 CPUs, 64.0 GiB)
- **Recorded:** 2026-12-26T11:14:03Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [arm64-darwin24] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [apple clang 17.0.0 (cc)]
- **Rust / Go:** rustc 1.100.1 (20ddd0171 2026-11-25) (Homebrew) / go version go1.27.1 darwin/arm64
- **Services:** Redis=Redis server v=8.12.2 sha=00000000:1 malloc=libc bits=64 build=655009078d4f6ff5; Postgres=postgres (PostgreSQL) 16.16 (Homebrew); SQLite=3.43.2 2023-10-10 13:08:14 1b37c146ee9ebb7acd0160c0ab1fd11017a419fa8a3187386ed8cb32b709aapl (64-bit)

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| apalis-postgres | 500 | 8,862 | 2,634 | 95.3 | 0.0 | 56.4 | 0 / 0 |
| apalis-sqlite | 500 | 3,658 | 1,916 | 14.8 | 0.0 | 136.7 | 0 / 0 |
| river-postgres | 500 | 101 | 2,163 | 139.6 | 0.1 | 4954.7 | 0 / 0 |
| river-sqlite | 500 | 101 | 1,372 | 36.7 | 0.4 | 4945.9 | 0 / 0 |
| spin-jobs-opt-pg-cruby | 500 | 1,677 | 1,586 | 92.2 | 1.2 | 296.9 | 0 / 0 |
| spin-jobs-opt-pg-native | 500 | 2,149 | 3,371 | 85.2 | 0.4 | 232.3 | 0 / 0 |
| spin-jobs-opt-sqlite-cruby | 500 | 9,099 | 2,311 | 27.9 | 0.8 | 54.2 | 0 / 0 |
| spin-jobs-opt-sqlite-native | 500 | 9,877 | – | 11.6 | 0.1 | 50.5 | 0 / 0 |
| spin-jobs-v0.3-pg-native | 500 | 2,110 | 3,305 | 84.6 | 0.4 | 236.5 | 0 / 0 |
| spin-jobs-v0.3-sqlite-native | 500 | 9,759 | – | 11.1 | 0.1 | 51.1 | 0 / 0 |

## Fault & crash recovery

| System | Accepted | Unique Completed | Failed | Missing | Duplicates (Suppressed) | Stale Ack Rejected | Recovery (ms) | Notes |
| --- | ---: | ---: | ---: | ---: | --- | --- | ---: | --- |
| apalis-postgres | – | – | – | – | – | – | – | unsupported (scenario fault not implemented for apalis-postgres in harness) |
| apalis-sqlite | – | – | – | – | – | – | – | unsupported (scenario fault not implemented for apalis-sqlite in harness) |
| river-postgres | – | – | – | – | – | – | – | unsupported (scenario fault not implemented for river-postgres in harness) |
| river-sqlite | – | – | – | – | – | – | – | unsupported (scenario fault not implemented for river-sqlite in harness) |
| spin-jobs-opt-pg-cruby | 11 | 10 | 1 | 0 | 1 (1) | true | 500.5 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |
| spin-jobs-opt-pg-native | 11 | 10 | 1 | 0 | 1 (1) | true | 498.6 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |
| spin-jobs-opt-sqlite-cruby | 11 | 10 | 1 | 0 | 1 (1) | true | 508.9 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |
| spin-jobs-opt-sqlite-native | 11 | 10 | 1 | 0 | 1 (1) | true | 498.7 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |
| spin-jobs-v0.3-pg-native | 11 | 10 | 1 | 0 | 1 (1) | true | 498.5 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |
| spin-jobs-v0.3-sqlite-native | 11 | 10 | 1 | 0 | 1 (1) | true | 498.2 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |
