# Jobs Benchmark Report: `linux-mixed`

- **Host:** Linux 6.8.0-155-generic (x86_64, 8 CPUs, 15.6 GiB)
- **Recorded:** 2026-12-26T11:20:49Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [x86_64-linux] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [gcc 13.3.0 (cc)]
- **Rust / Go:** rustc 1.101.0 (4fe83d837 2026-12-22) / go version go1.22.2 linux/amd64
- **Services:** Redis=Redis server v=7.0.15 sha=00000000:0 malloc=jemalloc-5.3.0 bits=64 build=9d5b9ad0902a17d6; Postgres=postgres (PostgreSQL) 16.16 (Ubuntu 16.16-0ubuntu0.24.04.1); SQLite=3.45.1 2024-01-30 16:01:20 e876e51a0ed5c5b3126f52e532044363a014bc594cfefa87ffb5b82257ccalt1 (64-bit)

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Mixed workload (end-to-end latency & idle wake-up)

| System | Target / Producer (j/s) | Wake-up (ms) | p50 (ms) | p95 (ms) | p99 (ms) | RSS estimate (MiB) | Missing / Dup |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | 40.0 / 40.4 | 4.0 (4.0–5.0) | 3.0 (3.0–3.0) | 16.0 (16.0–17.0) | 19.0 (19.0–19.0) | 90.3 (90.2–90.5) | 0 / 0 |
| spin-jobs-opt-pg-native | 40.0 / 40.4 | 4.0 (4.0–5.0) | 4.0 (4.0–4.0) | 24.0 (17.0–24.0) | 38.0 (37.0–38.0) | 151.2 (150.8–152.5) | 0 / 0 |
| spin-jobs-opt-sqlite-native | 40.0 / 40.4 | 7.0 (7.0–9.0) | 14.0 (14.0–14.0) | 34.0 (34.0–34.0) | 35.0 (35.0–36.0) | 26.1 (26.1–26.2) | 0 / 0 |
| spin-kick-cruby | 40.0 / 40.4 | 3.0 (3.0–3.0) | 3.0 (3.0–4.0) | 17.0 (17.0–17.0) | 19.0 (18.0–20.0) | 48.0 (48.0–48.0) | 0 / 0 |
| spin-kick-native | 40.0 / 40.4 | 3.0 (3.0–3.0) | 3.0 (3.0–3.0) | 16.0 (16.0–17.0) | 16.0 (16.0–17.0) | 22.0 (21.9–22.0) | 0 / 0 |
