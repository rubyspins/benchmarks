# Jobs Benchmark Report: `2026-12-26-mac-spinjobs-ab`

- **Host:** macOS 15.8.1 (arm64, 10 CPUs, 64.0 GiB)
- **Recorded:** 2026-12-26T08:18:10Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [arm64-darwin24] (YJIT=false)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [apple clang 17.0.0 (cc)]
- **Rust / Go:** rustc 1.100.1 (20ddd0171 2026-11-25) (Homebrew) / go version go1.27.1 darwin/arm64
- **Services:** Redis=Redis server v=8.12.2 sha=00000000:1 malloc=libc bits=64 build=655009078d4f6ff5; Postgres=postgres (PostgreSQL) 16.16 (Homebrew); SQLite=3.43.2 2023-10-10 13:08:14 1b37c146ee9ebb7acd0160c0ab1fd11017a419fa8a3187386ed8cb32b709aapl (64-bit)

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

**Historical run.** The earlier harness included embedded Sidekiq startup in drain timing, could miss runner CPU and memory, and simulated worker crashes. Use the review runs for comparisons.

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| spin-jobs-opt-pg-cruby | 500 | 3,076 (2,901–3,109) | – | 29.1 (29.1–29.2) | 0.3 (0.3–0.6) | 162.2 (160.5–171.7) | 0 / 0 |
| spin-jobs-opt-sqlite-cruby | 500 | 12,903 (12,425–13,270) | – | 1.4 (1.2–1.8) | 0.2 (0.2–0.3) | 38.5 (37.4–40.0) | 0 / 0 |
| spin-jobs-v0.3-pg-cruby | 500 | 3,045 (3,017–3,119) | 50,000 | 29.1 (29.0–30.9) | 0.4 (0.3–0.4) | 163.8 (159.9–165.4) | 0 / 0 |
| spin-jobs-v0.3-sqlite-cruby | 500 | 13,215 (11,975–13,362) | – | 1.2 (1.0–1.5) | 0.2 (0.2–0.2) | 37.6 (37.2–41.5) | 0 / 0 |

## Mixed workload (end-to-end latency & idle wake-up)

| System | Target / Producer (j/s) | Wake-up (ms) | p50 (ms) | p95 (ms) | p99 (ms) | RSS estimate (MiB) | Missing / Dup |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| spin-jobs-opt-pg-cruby | 40.0 / 40.9 | 6.0 (5.0–7.0) | 5.0 (5.0–6.0) | 25.0 (23.0–25.0) | 26.0 (25.0–31.0) | 51.7 (51.7–52.1) | 0 / 0 |
| spin-jobs-opt-sqlite-cruby | 40.0 / 40.8 | 38.0 (35.0–45.0) | 25.0 (21.0–27.0) | 56.0 (53.0–68.0) | 83.0 (79.0–96.0) | 24.8 (24.3–25.2) | 0 / 0 |
| spin-jobs-v0.3-pg-cruby | 40.0 / 40.9 | 73.0 (63.0–75.0) | 102.0 (98.0–109.0) | 204.0 (194.0–208.0) | 208.0 (208.0–210.0) | 51.1 (51.0–52.0) | 0 / 0 |
| spin-jobs-v0.3-sqlite-cruby | 40.0 / 40.9 | 60.0 (58.0–63.0) | 99.0 (95.0–99.0) | 195.0 (189.0–199.0) | 204.0 (202.0–204.0) | 23.5 (23.2–23.5) | 0 / 0 |

## Fault & crash recovery

| System | Accepted | Unique Completed | Failed | Missing | Duplicates (Suppressed) | Stale Ack Rejected | Recovery (ms) | Notes |
| --- | ---: | ---: | ---: | ---: | --- | --- | ---: | --- |
| spin-jobs-opt-pg-cruby | 10 | 9 | 1 | 0 | 1 (1) | true | 0.9 | at-least-once lease recovery |
| spin-jobs-opt-sqlite-cruby | 10 | 9 | 1 | 0 | 1 (1) | true | 0.1 | at-least-once lease recovery |
| spin-jobs-v0.3-pg-cruby | 10 | 9 | 1 | 0 | 1 (1) | true | 1.0 | at-least-once lease recovery |
| spin-jobs-v0.3-sqlite-cruby | 10 | 9 | 1 | 0 | 1 (1) | true | 0.1 | at-least-once lease recovery |

## Range overlap check (drain throughput)

- **Inconclusive (ranges overlap):** `spin-jobs-opt-pg-cruby` (2,901–3,109) vs `spin-jobs-v0.3-pg-cruby` (3,017–3,119)
- **Inconclusive (ranges overlap):** `spin-jobs-opt-sqlite-cruby` (12,425–13,270) vs `spin-jobs-v0.3-sqlite-cruby` (11,975–13,362)
