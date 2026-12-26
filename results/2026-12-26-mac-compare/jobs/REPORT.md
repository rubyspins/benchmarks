# Jobs Benchmark Report: `2026-12-26-mac-compare`

- **Host:** macOS 15.8.1 (arm64, 10 CPUs, 64.0 GiB)
- **Recorded:** 2026-12-26T08:24:56Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [arm64-darwin24] (YJIT=false)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [apple clang 17.0.0 (cc)]
- **Rust / Go:** rustc 1.100.1 (20ddd0171 2026-11-25) (Homebrew) / go version go1.27.1 darwin/arm64
- **Services:** Redis=Redis server v=8.12.2 sha=00000000:1 malloc=libc bits=64 build=655009078d4f6ff5; Postgres=postgres (PostgreSQL) 16.16 (Homebrew); SQLite=3.43.2 2023-10-10 13:08:14 1b37c146ee9ebb7acd0160c0ab1fd11017a419fa8a3187386ed8cb32b709aapl (64-bit)

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

**Historical run.** The earlier harness included embedded Sidekiq startup in drain timing, could miss runner CPU and memory, and simulated worker crashes. Use the review runs for comparisons.

## Enqueue throughput

| System | Style | Count | Enqueues/s (median, range) | RSS estimate (MiB) | Accepted IDs |
| --- | --- | ---: | ---: | ---: | --- |
| apalis-redis | bulk | 5,000 | 16,346 (16,021–16,973) | 11.6 (11.6–12.3) | ok |
| asynq-redis | bulk | 5,000 | 22,024 (21,697–22,256) | 13.8 (13.0–14.3) | ok |
| sidekiq-oss-redis | bulk | 5,000 | 175,945 (174,307–176,056) | 10.1 (9.5–11.2) | ok |
| spin-jobs-opt-pg-native | bulk | 5,000 | 84,432 (82,645–85,762) | 27.0 (27.0–27.1) | ok |
| spin-jobs-opt-sqlite-native | bulk | 5,000 | 335,525 (255,337–340,692) | 0.6 (0.6–0.7) | ok |
| spin-kick-cruby | bulk | 5,000 | 54,275 (51,609–58,302) | 11.1 (9.8–11.2) | ok |
| spin-kick-native | bulk | 5,000 | 75,755 (69,169–77,782) | 10.5 (10.4–10.6) | ok |

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| apalis-redis | 1,000 | 25,029 (24,579–25,553) | 16,667 (16,667–16,667) | 11.6 (11.4–11.7) | 0.0 (0.0–0.0) | 39.9 (39.1–40.7) | 0 / 0 |
| asynq-redis | 1,000 | 13,896 (13,800–14,212) | 5,000 (4,762–5,000) | 31.9 (31.8–32.1) | 2.4 (2.3–2.4) | 69.5 (68.0–70.1) | 0 / 0 |
| sidekiq-oss-redis | 1,000 | 4,636 (4,590–4,729) | 3,030 (2,941–3,030) | 47.1 (47.0–47.5) | 0.7 (0.7–1.0) | 215.0 (210.8–216.9) | 0 / 0 |
| spin-jobs-opt-pg-native | 1,000 | 1,967 (1,912–1,981) | 20,000 (20,000–20,000) | 40.2 (40.0–40.6) | 0.3 (0.3–0.4) | 508.0 (504.6–522.7) | 0 / 0 |
| spin-jobs-opt-sqlite-native | 1,000 | 10,270 (10,165–10,560) | 100,000 (100,000–100,000) | 0.6 (0.6–0.6) | 0.2 (0.2–0.3) | 97.2 (94.4–98.1) | 0 / 0 |
| spin-kick-cruby | 1,000 | 26,363 (24,418–28,903) | 33,333 (25,000–33,333) | 11.4 (11.2–12.3) | 0.3 (0.3–0.3) | 37.6 (34.3–40.6) | 0 / 0 |
| spin-kick-native | 1,000 | 34,843 (33,759–36,389) | 33,333 (33,333–33,333) | 10.6 (10.6–10.8) | 0.1 (0.1–0.1) | 28.6 (27.4–29.5) | 0 / 0 |

## Mixed workload (end-to-end latency & idle wake-up)

| System | Target / Producer (j/s) | Wake-up (ms) | p50 (ms) | p95 (ms) | p99 (ms) | RSS estimate (MiB) | Missing / Dup |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| apalis-redis | unsupported | – | – | – | – | – | – |
| asynq-redis | 40.0 / 41.2 | 670.0 (515.0–1109.0) | 409.0 (404.0–608.0) | 967.0 (724.0–1414.0) | 1109.0 (768.0–1441.0) | 30.4 (30.2–30.9) | 0 / 0 |
| sidekiq-oss-redis | 40.0 / 40.9 | 5.0 (5.0–5.0) | 4.0 (4.0–5.0) | 23.0 (22.0–26.0) | 27.0 (23.0–31.0) | 43.6 (43.6–44.8) | 0 / 0 |
| spin-jobs-opt-pg-native | 40.0 / 41.0 | 6.0 (6.0–7.0) | 5.0 (5.0–5.0) | 25.0 (22.0–25.0) | 33.0 (30.0–39.0) | 39.9 (39.6–40.3) | 0 / 0 |
| spin-jobs-opt-sqlite-native | 40.0 / 41.0 | 15.0 (12.0–26.0) | 22.0 (18.0–22.0) | 47.0 (34.0–50.0) | 59.0 (48.0–59.0) | 11.4 (11.1–11.4) | 0 / 0 |
| spin-kick-cruby | 40.0 / 41.2 | 4.0 (3.0–4.0) | 5.0 (4.0–5.0) | 24.0 (22.0–26.0) | 26.0 (23.0–27.0) | 24.5 (24.0–24.9) | 0 / 0 |
| spin-kick-native | 40.0 / 41.0 | 5.0 (4.0–5.0) | 4.0 (4.0–5.0) | 24.0 (22.0–27.0) | 26.0 (24.0–28.0) | 11.5 (11.2–11.9) | 0 / 0 |

## Fault & crash recovery

| System | Accepted | Unique Completed | Failed | Missing | Duplicates (Suppressed) | Stale Ack Rejected | Recovery (ms) | Notes |
| --- | ---: | ---: | ---: | ---: | --- | --- | ---: | --- |
| apalis-redis | – | – | – | – | – | – | – | unsupported (scenario fault not implemented for apalis-redis in harness) |
| asynq-redis | – | – | – | – | – | – | – | unsupported (scenario fault not implemented for asynq-redis in harness) |
| sidekiq-oss-redis | 10 | 8 | 1 | 1 | 0 (0) | false | 0.0 | Sidekiq OSS BasicFetch loses SIGKILL'd in-flight jobs (super_fetch requires Sidekiq Pro) |
| spin-jobs-opt-pg-native | 10 | 9 | 1 | 0 | 1 (1) | true | 1.1 | at-least-once lease recovery |
| spin-jobs-opt-sqlite-native | 10 | 9 | 1 | 0 | 1 (1) | true | 0.2 | at-least-once lease recovery |
| spin-kick-cruby | 10 | 9 | 1 | 0 | 1 (1) | true | 0.4 | at-least-once Lua lease + fencing token recovery |
| spin-kick-native | 10 | 9 | 1 | 0 | 1 (1) | true | 0.4 | at-least-once Lua lease + fencing token recovery |

## Range overlap check (drain throughput)

- **Inconclusive (ranges overlap):** `apalis-redis` (24,579–25,553) vs `spin-kick-cruby` (24,418–28,903)
