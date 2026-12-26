# Jobs Benchmark Report: `linux-crash`

- **Host:** Linux 6.8.0-155-generic (x86_64, 8 CPUs, 15.6 GiB)
- **Recorded:** 2026-12-26T11:17:39Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [x86_64-linux] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [gcc 13.3.0 (cc)]
- **Rust / Go:** rustc 1.101.0 (4fe83d837 2026-12-22) / go version go1.22.2 linux/amd64
- **Services:** Redis=Redis server v=7.0.15 sha=00000000:0 malloc=jemalloc-5.3.0 bits=64 build=9d5b9ad0902a17d6; Postgres=postgres (PostgreSQL) 16.16 (Ubuntu 16.16-0ubuntu0.24.04.1); SQLite=3.45.1 2024-01-30 16:01:20 e876e51a0ed5c5b3126f52e532044363a014bc594cfefa87ffb5b82257ccalt1 (64-bit)

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Fault & crash recovery

| System | Accepted | Unique Completed | Failed | Missing | Duplicates (Suppressed) | Stale Ack Rejected | Recovery (ms) | Notes |
| --- | ---: | ---: | ---: | ---: | --- | --- | ---: | --- |
| sidekiq-oss-redis | 2 | 0 | 0 | 2 | 0 (0) |  | – | SIGKILL inside Sidekiq OSS handlers before and after an effect |
| spin-jobs-opt-pg-native | 11 | 10 | 1 | 0 | 1 (1) | true | 496.4 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |
| spin-jobs-opt-sqlite-native | 11 | 10 | 1 | 0 | 1 (1) | true | 501.3 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |
| spin-kick-cruby | 11 | 10 | 1 | 0 | 1 (1) | true | 515.8 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |
| spin-kick-native | 11 | 10 | 1 | 0 | 1 (1) | true | 504.2 | SIGKILL, max recovery including 500 ms lease, plus retry and fencing probes |
