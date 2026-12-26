# Jobs Benchmark Report: `linux-drain-before-2`

- **Host:** Linux 6.8.0-155-generic (x86_64, 8 CPUs, 15.6 GiB)
- **Recorded:** 2026-12-26T16:00:59Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [x86_64-linux] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [gcc 13.3.0 (cc)]
- **Services:** Redis=Redis server v=8.12.2 sha=00000000:1 malloc=jemalloc-5.3.0 bits=64 build=4075812f0896f161; Postgres=postgres (PostgreSQL) 16.16 (Ubuntu 16.16-0ubuntu0.24.04.1); SQLite=3.45.1 2024-01-30 16:01:20 e876e51a0ed5c5b3126f52e532044363a014bc594cfefa87ffb5b82257ccalt1 (64-bit)

SpinKick drain uses one consumer. Maximum jobs per claim = 1.
Sidekiq worker threads = 5.

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | 500,000 | 17,251 | 10,865 | 208.3 | 1382.8 | 27601.3 | 0 / 0 |
| spin-kick-native | 500,000 | 14,835 | 13,003 | 169.7 | 71.8 | 33633.4 | 0 / 0 |
