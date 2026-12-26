# Jobs Benchmark Report: `linux-bulk-before`

- **Host:** Linux 6.8.0-155-generic (x86_64, 8 CPUs, 15.6 GiB)
- **Recorded:** 2026-12-26T12:23:28Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [x86_64-linux] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [gcc 13.3.0 (cc)]
- **Services:** Redis=Redis server v=8.12.2 sha=00000000:1 malloc=jemalloc-5.3.0 bits=64 build=4075812f0896f161; Postgres=postgres (PostgreSQL) 16.16 (Ubuntu 16.16-0ubuntu0.24.04.1); SQLite=3.45.1 2024-01-30 16:01:20 e876e51a0ed5c5b3126f52e532044363a014bc594cfefa87ffb5b82257ccalt1 (64-bit)

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Enqueue throughput

| System | Style | Count | Enqueues/s (median, range) | RSS estimate (MiB) | Accepted IDs |
| --- | --- | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | bulk | 100,000 | 210,309 (186,935–213,171) | 69.2 (69.1–70.7) | ok |
| spin-kick-cruby | bulk | 100,000 | 145,073 (140,787–150,065) | 47.9 (47.8–48.5) | ok |
| spin-kick-native | bulk | 100,000 | 190,527 (177,894–200,975) | 42.3 (42.2–42.4) | ok |
