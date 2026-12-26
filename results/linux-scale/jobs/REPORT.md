# Jobs Benchmark Report: `linux-scale`

- **Host:** Linux 6.8.0-155-generic (x86_64, 8 CPUs, 15.6 GiB)
- **Recorded:** 2026-12-26T11:17:46Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [x86_64-linux] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [gcc 13.3.0 (cc)]
- **Rust / Go:** rustc 1.101.0 (4fe83d837 2026-12-22) / go version go1.22.2 linux/amd64
- **Services:** Redis=Redis server v=7.0.15 sha=00000000:0 malloc=jemalloc-5.3.0 bits=64 build=9d5b9ad0902a17d6; Postgres=postgres (PostgreSQL) 16.16 (Ubuntu 16.16-0ubuntu0.24.04.1); SQLite=3.45.1 2024-01-30 16:01:20 e876e51a0ed5c5b3126f52e532044363a014bc594cfefa87ffb5b82257ccalt1 (64-bit)

SpinKick drain uses one consumer. Maximum jobs per claim = 16.
Sidekiq worker threads = 5.

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Enqueue throughput

| System | Style | Count | Enqueues/s (median, range) | RSS estimate (MiB) | Accepted IDs |
| --- | --- | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | bulk | 1,000,000 | 225,187 | 388.0 | ok |
| spin-kick-cruby | bulk | 1,000,000 | 48,675 | 463.9 | ok |
| spin-kick-native | bulk | 1,000,000 | 59,280 | 489.8 | ok |

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | 500,000 | 16,961 | 10,860 | 198.2 | 1442.9 | 28036.2 | 0 / 0 |
| spin-kick-cruby | 500,000 | 31,376 | 15,204 | 328.3 | 162.3 | 15773.6 | 0 / 0 |
| spin-kick-native | 500,000 | 39,277 | 18,155 | 323.7 | 47.9 | 12682.4 | 0 / 0 |
