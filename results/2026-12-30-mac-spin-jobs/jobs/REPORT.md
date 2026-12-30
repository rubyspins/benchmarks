# Jobs Benchmark Report: `2026-12-30-mac-spin-jobs`

- **Host:** macOS 15.8.1 (arm64, 10 CPUs, 64.0 GiB)
- **Recorded:** 2026-12-30T06:19:05Z
- **Ruby:** ruby 4.1.0 (2026-12-25 revision 149c31e378) +YJIT +PRISM [arm64-darwin24] (YJIT=true)
- **Spinel:** spinel 2026.11.29+18646 (d0ddee02a) [apple clang 17.0.0 (cc)]
- **Rust / Go:** rustc 1.100.1 (20ddd0171 2026-11-25) (Homebrew) / go version go1.27.1 darwin/arm64
- **Services:** Redis=Redis server v=8.12.2 sha=00000000:1 malloc=libc bits=64 build=655009078d4f6ff5; Postgres=postgres (PostgreSQL) 16.16 (Homebrew); SQLite=3.43.2 2023-10-10 13:08:14 1b37c146ee9ebb7acd0160c0ab1fd11017a419fa8a3187386ed8cb32b709aapl (64-bit)

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Enqueue throughput

| System | Style | Count | Enqueues/s (median, range) | RSS estimate (MiB) | Accepted IDs |
| --- | --- | ---: | ---: | ---: | --- |
| spin-jobs-pg-cruby | bulk | 10,000 | 72,824 (72,363–72,838) | 97.0 (96.4–97.3) | ok |
| spin-jobs-pg-cruby | single | 2,000 | 13,284 (13,240–13,436) | 94.5 (94.0–95.1) | ok |
| spin-jobs-pg-native | bulk | 10,000 | 87,758 (87,452–89,629) | 58.4 (58.2–59.2) | ok |
| spin-jobs-pg-native | single | 2,000 | 12,933 (12,571–13,019) | 73.5 (73.3–73.6) | ok |
| spin-jobs-sqlite-cruby | bulk | 10,000 | 298,811 (294,924–302,097) | 34.2 (33.5–35.2) | ok |
| spin-jobs-sqlite-cruby | single | 2,000 | 30,687 (30,546–30,953) | 31.7 (31.5–33.9) | ok |
| spin-jobs-sqlite-native | bulk | 10,000 | 398,057 (395,601–402,722) | 11.7 (11.4–11.8) | ok |
| spin-jobs-sqlite-native | single | 2,000 | 27,664 (27,466–28,137) | 10.3 (9.9–10.5) | ok |

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| spin-jobs-pg-cruby | 5,000 | 826 (819–827) | 942 (918–945) | 115.9 (108.8–122.2) | 3.0 (2.9–3.0) | 6047.4 (6040.2–6101.0) | 0 / 0 |
| spin-jobs-pg-native | 5,000 | 807 (807–808) | 971 (969–972) | 86.8 (86.2–87.4) | 1.6 (1.5–1.6) | 6191.8 (6186.6–6193.4) | 0 / 0 |
| spin-jobs-sqlite-cruby | 5,000 | 18,015 (17,479–18,046) | 10,231 (10,048–10,251) | 33.8 (33.7–34.2) | 1.7 (1.4–1.7) | 275.9 (275.7–284.3) | 0 / 0 |
| spin-jobs-sqlite-native | 5,000 | 10,092 (9,893–10,436) | 12,498 (12,262–12,677) | 11.5 (11.4–12.5) | 1.0 (0.9–1.0) | 494.5 (478.1–504.5) | 0 / 0 |

## Mixed workload (end-to-end latency & idle wake-up)

| System | Target / Producer (j/s) | Wake-up (ms) | p50 (ms) | p95 (ms) | p99 (ms) | RSS estimate (MiB) | Missing / Dup |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| spin-jobs-pg-cruby | 40.0 / 40.2 | 6.0 (5.0–6.0) | 4.0 (4.0–4.0) | 23.0 (23.0–23.0) | 24.0 (24.0–26.0) | 154.2 (152.4–154.5) | 0 / 0 |
| spin-jobs-pg-native | 40.0 / 40.2 | 6.0 (5.0–6.0) | 4.0 (4.0–4.0) | 23.0 (23.0–23.0) | 24.0 (24.0–24.0) | 108.8 (108.7–109.0) | 0 / 0 |
| spin-jobs-sqlite-cruby | 40.0 / 40.2 | 27.0 (27.0–35.0) | 18.0 (16.0–19.0) | 39.0 (38.0–43.0) | 48.0 (48.0–50.0) | 67.3 (67.2–68.2) | 0 / 0 |
| spin-jobs-sqlite-native | 40.0 / 40.2 | 31.0 (29.0–44.0) | 18.0 (17.0–19.0) | 41.0 (40.0–45.0) | 48.0 (47.0–49.0) | 21.6 (21.6–21.7) | 0 / 0 |

## Fault & crash recovery

| System | Accepted | Unique Completed | Failed | Missing | Duplicates (Suppressed) | Stale Ack Rejected | Recovery (ms) | Notes |
| --- | ---: | ---: | ---: | ---: | --- | --- | ---: | --- |
| spin-jobs-pg-cruby | 11 | 10 | 1 | 0 | 1 (1) | true | 504.9 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |
| spin-jobs-pg-native | 11 | 10 | 1 | 0 | 1 (1) | true | 500.2 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |
| spin-jobs-sqlite-cruby | 11 | 10 | 1 | 0 | 1 (1) | true | 513.8 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |
| spin-jobs-sqlite-native | 11 | 10 | 1 | 0 | 1 (1) | true | 497.9 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |

## Range overlap check (drain throughput)

Observed drain ranges did not overlap. This does not establish statistical significance.
