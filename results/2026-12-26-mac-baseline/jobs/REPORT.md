# Jobs Benchmark Report: `2026-12-26-mac-baseline`

- **Host:** macOS 15.8.1 (arm64, 10 CPUs, 64.0 GiB)
- **Recorded:** 2026-12-26T07:59:15Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [arm64-darwin24] (YJIT=false)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [apple clang 17.0.0 (cc)]
- **Rust / Go:** rustc 1.100.1 (20ddd0171 2026-11-25) (Homebrew) / go version go1.27.1 darwin/arm64
- **Services:** Redis=Redis server v=8.12.2 sha=00000000:1 malloc=libc bits=64 build=655009078d4f6ff5; Postgres=postgres (PostgreSQL) 16.16 (Homebrew); SQLite=3.43.2 2023-10-10 13:08:14 1b37c146ee9ebb7acd0160c0ab1fd11017a419fa8a3187386ed8cb32b709aapl (64-bit)

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

**Historical run.** The earlier harness included embedded Sidekiq startup in drain timing, could miss runner CPU and memory, and simulated worker crashes. Use the review runs for comparisons.

## Enqueue throughput

| System | Style | Count | Enqueues/s (median, range) | RSS estimate (MiB) | Accepted IDs |
| --- | --- | ---: | ---: | ---: | --- |
| apalis-postgres | bulk | 5,000 | 5,826 (5,549–6,191) | 34.3 (34.2–34.3) | ok |
| apalis-postgres | single | 2,000 | 2,011 (512–5,443) | 34.8 (34.6–34.9) | ok |
| apalis-redis | bulk | 5,000 | 16,652 (15,480–17,234) | 11.5 (11.4–12.1) | ok |
| apalis-redis | single | 2,000 | 5,741 (1,172–15,363) | 12.5 (11.6–16.0) | ok |
| apalis-sqlite | bulk | 5,000 | 6,488 (6,193–6,919) | 11.1 (11.0–11.1) | ok |
| apalis-sqlite | single | 2,000 | 2,483 (849–5,929) | 13.5 (12.7–15.2) | ok |
| asynq-redis | bulk | 5,000 | 21,237 (21,202–21,849) | 14.8 (11.8–18.6) | ok |
| asynq-redis | single | 2,000 | 11,974 (3,516–20,407) | 19.4 (12.9–19.8) | ok |
| faktory-ruby | bulk | – | unsupported | – | n/a |
| faktory-ruby | single | 2,000 | 540 (232–1,929) | 51.7 (50.9–52.3) | ok |
| river-postgres | bulk | 5,000 | 94,423 (89,321–95,385) | 34.9 (31.3–36.7) | ok |
| river-postgres | single | 2,000 | 768 (537–5,483) | 50.8 (50.1–51.1) | ok |
| river-sqlite | bulk | 5,000 | 29,703 (28,274–29,860) | 3.6 (3.4–4.4) | ok |
| river-sqlite | single | 2,000 | 3,283 (2,571–4,568) | 34.2 (34.1–36.8) | ok |
| sidekiq-oss-redis | bulk | 5,000 | 172,574 (159,210–179,359) | 11.6 (11.3–12.2) | ok |
| sidekiq-oss-redis | single | 2,000 | 2,323 (356–12,301) | 43.9 (43.0–44.0) | ok |
| spin-jobs-v0.3-pg-cruby | bulk | 5,000 | 60,321 (53,263–60,505) | 29.3 (29.1–31.7) | ok |
| spin-jobs-v0.3-pg-cruby | single | 2,000 | 1,994 (950–11,725) | 52.0 (30.8–52.6) | ok |
| spin-jobs-v0.3-pg-native | bulk | 5,000 | 79,148 (75,980–83,138) | 27.4 (27.0–27.7) | ok |
| spin-jobs-v0.3-pg-native | single | 2,000 | 1,333 (441–9,781) | 40.4 (27.3–40.7) | ok |
| spin-jobs-v0.3-sqlite-cruby | bulk | 5,000 | 145,012 (134,633–148,183) | 2.0 (0.4–2.0) | ok |
| spin-jobs-v0.3-sqlite-cruby | single | 2,000 | 1,879 (1,316–2,696) | 25.9 (25.3–26.4) | ok |
| spin-jobs-v0.3-sqlite-native | bulk | 5,000 | 265,647 (242,695–269,498) | 0.6 (0.6–0.7) | ok |
| spin-jobs-v0.3-sqlite-native | single | 2,000 | 1,854 (1,568–1,996) | 11.4 (11.2–11.6) | ok |

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| apalis-postgres | 1,000 | 3,915 (1,622–10,499) | 3,333 (3,125–9,091) | 34.9 (34.3–35.6) | 0.0 (0.0–0.1) | 255.4 (95.2–616.4) | 0 / 0 |
| apalis-redis | 1,000 | 13,245 (2,546–26,168) | 11,111 (3,030–16,667) | 13.4 (11.9–18.3) | 0.0 (0.0–0.0) | 75.5 (38.2–392.8) | 0 / 0 |
| apalis-sqlite | 1,000 | 1,335 (1,245–2,345) | 1,316 (1,205–3,704) | 16.3 (12.9–16.3) | 0.0 (0.0–0.0) | 749.2 (426.5–803.1) | 0 / 0 |
| asynq-redis | 1,000 | 11,446 (5,980–14,117) | 3,571 (2,941–5,000) | 32.4 (32.0–32.8) | 3.2 (2.5–3.9) | 84.2 (68.4–163.3) | 0 / 0 |
| faktory-ruby | 1,000 | 915 (319–1,117) | 2,857 (2,083–3,226) | 53.4 (51.4–59.5) | 1.1 (1.1–2.3) | 1091.4 (894.3–3133.8) | 0 / 0 |
| river-postgres | 1,000 | 99 (99–100) | 7,692 (6,250–7,692) | 53.4 (53.1–53.7) | 0.7 (0.2–0.8) | 10104.3 (10023.2–10130.0) | 0 / 0 |
| river-sqlite | 1,000 | 100 (99–100) | 1,563 (1,515–1,818) | 37.6 (37.3–37.9) | 0.3 (0.1–1.2) | 10043.7 (10006.1–10082.0) | 0 / 0 |
| sidekiq-oss-redis | 1,000 | 4,592 (4,124–4,736) | 2,778 (2,273–2,941) | 48.3 (47.8–49.0) | 0.8 (0.7–1.4) | 217.0 (210.4–241.0) | 0 / 0 |
| spin-jobs-v0.3-pg-cruby | 1,000 | 332 (210–1,941) | 2,222 (1,613–4,545) | 52.5 (52.3–53.1) | 9.0 (1.4–12.9) | 2998.9 (513.9–4747.6) | 0 / 0 |
| spin-jobs-v0.3-pg-native | 1,000 | 1,592 (237–1,856) | 11,111 (3,333–20,000) | 41.1 (40.7–41.6) | 0.6 (0.4–3.4) | 627.6 (538.5–4213.1) | 0 / 0 |
| spin-jobs-v0.3-sqlite-cruby | 1,000 | 1,513 (1,032–1,581) | 1,818 (1,515–1,852) | 24.8 (24.1–25.6) | 1.0 (0.9–3.6) | 660.0 (631.6–965.6) | 0 / 0 |
| spin-jobs-v0.3-sqlite-native | 1,000 | 1,483 (789–1,614) | 1,887 (1,389–1,923) | 11.8 (11.4–11.9) | 0.4 (0.4–1.1) | 674.0 (619.1–1266.1) | 0 / 0 |

## Mixed workload (end-to-end latency & idle wake-up)

| System | Target / Producer (j/s) | Wake-up (ms) | p50 (ms) | p95 (ms) | p99 (ms) | RSS estimate (MiB) | Missing / Dup |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| apalis-postgres | unsupported | – | – | – | – | – | – |
| apalis-redis | unsupported | – | – | – | – | – | – |
| apalis-sqlite | unsupported | – | – | – | – | – | – |
| asynq-redis | 40.0 / 40.6 | 608.0 (534.0–630.0) | 372.0 (360.0–692.0) | 705.0 (630.0–1336.0) | 757.0 (659.0–1383.0) | 31.8 (31.0–31.9) | 0 / 0 |
| faktory-ruby | unsupported | – | – | – | – | – | – |
| river-postgres | 40.0 / 40.5 | 11.0 (8.0–27.0) | 70.0 (62.0–70.0) | 122.0 (117.0–143.0) | 138.0 (131.0–379.0) | 51.8 (51.3–52.1) | 0 / 0 |
| river-sqlite | unsupported | – | – | – | – | – | – |
| sidekiq-oss-redis | 40.0 / 40.4 | 183.0 (15.0–183.0) | 9.0 (8.0–9.0) | 27.0 (25.0–29.0) | 33.0 (32.0–38.0) | 45.8 (45.4–46.1) | 0 / 0 |
| spin-jobs-v0.3-pg-cruby | 40.0 / 40.4 | 32.0 (11.0–84.0) | 30.0 (29.0–31.0) | 64.0 (55.0–67.0) | 74.0 (69.0–74.0) | 53.4 (52.2–53.9) | 0 / 0 |
| spin-jobs-v0.3-pg-native | 40.0 / 40.3 | 50.0 (47.0–90.0) | 35.0 (32.0–61.0) | 60.0 (59.0–162.0) | 90.0 (65.0–170.0) | 41.2 (41.0–41.4) | 0 / 0 |
| spin-jobs-v0.3-sqlite-cruby | 40.0 / 40.5 | 14.0 (8.0–51.0) | 32.0 (24.0–33.0) | 51.0 (48.0–56.0) | 55.0 (55.0–64.0) | 25.7 (25.4–25.9) | 0 / 0 |
| spin-jobs-v0.3-sqlite-native | 40.0 / 40.5 | 24.0 (11.0–42.0) | 25.0 (23.0–27.0) | 50.0 (42.0–51.0) | 53.0 (47.0–57.0) | 11.7 (11.7–11.8) | 0 / 0 |

## Fault & crash recovery

| System | Accepted | Unique Completed | Failed | Missing | Duplicates (Suppressed) | Stale Ack Rejected | Recovery (ms) | Notes |
| --- | ---: | ---: | ---: | ---: | --- | --- | ---: | --- |
| apalis-postgres | – | – | – | – | – | – | – | unsupported (scenario fault not implemented for apalis-postgres in harness) |
| apalis-redis | – | – | – | – | – | – | – | unsupported (scenario fault not implemented for apalis-redis in harness) |
| apalis-sqlite | – | – | – | – | – | – | – | unsupported (scenario fault not implemented for apalis-sqlite in harness) |
| asynq-redis | – | – | – | – | – | – | – | unsupported (scenario fault not implemented for asynq-redis in harness) |
| faktory-ruby | – | – | – | – | – | – | – | unsupported (scenario fault not implemented for faktory-ruby in harness) |
| river-postgres | – | – | – | – | – | – | – | unsupported (scenario fault not implemented for river-postgres in harness) |
| river-sqlite | – | – | – | – | – | – | – | unsupported (scenario fault not implemented for river-sqlite in harness) |
| sidekiq-oss-redis | 10 | 8 | 1 | 1 | 0 (0) | false | 0.0 | Sidekiq OSS BasicFetch loses SIGKILL'd in-flight jobs (super_fetch requires Sidekiq Pro) |
| spin-jobs-v0.3-pg-cruby | 10 | 9 | 1 | 0 | 1 (1) | true | 9.9 | at-least-once lease recovery |
| spin-jobs-v0.3-pg-native | 10 | 9 | 1 | 0 | 1 (1) | true | 43.7 | at-least-once lease recovery |
| spin-jobs-v0.3-sqlite-cruby | 10 | 9 | 1 | 0 | 1 (1) | true | 0.2 | at-least-once lease recovery |
| spin-jobs-v0.3-sqlite-native | 10 | 9 | 1 | 0 | 1 (1) | true | 0.2 | at-least-once lease recovery |

## Range overlap check (drain throughput)

- **Inconclusive (ranges overlap):** `apalis-postgres` (1,622–10,499) vs `apalis-redis` (2,546–26,168)
- **Inconclusive (ranges overlap):** `apalis-postgres` (1,622–10,499) vs `apalis-sqlite` (1,245–2,345)
- **Inconclusive (ranges overlap):** `apalis-postgres` (1,622–10,499) vs `asynq-redis` (5,980–14,117)
- **Inconclusive (ranges overlap):** `apalis-postgres` (1,622–10,499) vs `sidekiq-oss-redis` (4,124–4,736)
- **Inconclusive (ranges overlap):** `apalis-postgres` (1,622–10,499) vs `spin-jobs-v0.3-pg-cruby` (210–1,941)
- **Inconclusive (ranges overlap):** `apalis-postgres` (1,622–10,499) vs `spin-jobs-v0.3-pg-native` (237–1,856)
- **Inconclusive (ranges overlap):** `apalis-redis` (2,546–26,168) vs `asynq-redis` (5,980–14,117)
- **Inconclusive (ranges overlap):** `apalis-redis` (2,546–26,168) vs `sidekiq-oss-redis` (4,124–4,736)
- **Inconclusive (ranges overlap):** `apalis-sqlite` (1,245–2,345) vs `spin-jobs-v0.3-pg-cruby` (210–1,941)
- **Inconclusive (ranges overlap):** `apalis-sqlite` (1,245–2,345) vs `spin-jobs-v0.3-pg-native` (237–1,856)
- **Inconclusive (ranges overlap):** `apalis-sqlite` (1,245–2,345) vs `spin-jobs-v0.3-sqlite-cruby` (1,032–1,581)
- **Inconclusive (ranges overlap):** `apalis-sqlite` (1,245–2,345) vs `spin-jobs-v0.3-sqlite-native` (789–1,614)
- **Inconclusive (ranges overlap):** `faktory-ruby` (319–1,117) vs `spin-jobs-v0.3-pg-cruby` (210–1,941)
- **Inconclusive (ranges overlap):** `faktory-ruby` (319–1,117) vs `spin-jobs-v0.3-pg-native` (237–1,856)
- **Inconclusive (ranges overlap):** `faktory-ruby` (319–1,117) vs `spin-jobs-v0.3-sqlite-cruby` (1,032–1,581)
- **Inconclusive (ranges overlap):** `faktory-ruby` (319–1,117) vs `spin-jobs-v0.3-sqlite-native` (789–1,614)
- **Inconclusive (ranges overlap):** `river-postgres` (99–100) vs `river-sqlite` (99–100)
- **Inconclusive (ranges overlap):** `spin-jobs-v0.3-pg-cruby` (210–1,941) vs `spin-jobs-v0.3-pg-native` (237–1,856)
- **Inconclusive (ranges overlap):** `spin-jobs-v0.3-pg-cruby` (210–1,941) vs `spin-jobs-v0.3-sqlite-cruby` (1,032–1,581)
- **Inconclusive (ranges overlap):** `spin-jobs-v0.3-pg-cruby` (210–1,941) vs `spin-jobs-v0.3-sqlite-native` (789–1,614)
- **Inconclusive (ranges overlap):** `spin-jobs-v0.3-pg-native` (237–1,856) vs `spin-jobs-v0.3-sqlite-cruby` (1,032–1,581)
- **Inconclusive (ranges overlap):** `spin-jobs-v0.3-pg-native` (237–1,856) vs `spin-jobs-v0.3-sqlite-native` (789–1,614)
- **Inconclusive (ranges overlap):** `spin-jobs-v0.3-sqlite-cruby` (1,032–1,581) vs `spin-jobs-v0.3-sqlite-native` (789–1,614)
