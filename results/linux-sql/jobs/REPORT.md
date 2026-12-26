# Jobs Benchmark Report: `linux-sql`

- **Host:** Linux 6.8.0-155-generic (x86_64, 8 CPUs, 15.6 GiB)
- **Recorded:** 2026-12-26T11:20:32Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [x86_64-linux] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [gcc 13.3.0 (cc)]
- **Rust / Go:** rustc 1.101.0 (4fe83d837 2026-12-22) / go version go1.22.2 linux/amd64
- **Services:** Redis=Redis server v=7.0.15 sha=00000000:0 malloc=jemalloc-5.3.0 bits=64 build=9d5b9ad0902a17d6; Postgres=postgres (PostgreSQL) 16.16 (Ubuntu 16.16-0ubuntu0.24.04.1); SQLite=3.45.1 2024-01-30 16:01:20 e876e51a0ed5c5b3126f52e532044363a014bc594cfefa87ffb5b82257ccalt1 (64-bit)

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| apalis-postgres | 500 | 5,106 | 1,374 | 153.8 | 0.0 | 97.9 | 0 / 0 |
| apalis-sqlite | 500 | 2,596 | 1,299 | 11.0 | 0.0 | 192.5 | 0 / 0 |
| river-postgres | 500 | 101 | 2,420 | 181.8 | 0.4 | 4939.5 | 0 / 0 |
| river-sqlite | 500 | 102 | 847 | 34.2 | 0.3 | 4921.5 | 0 / 0 |
| spin-jobs-opt-pg-native | 500 | 1,396 | 1,700 | 109.9 | 0.3 | 357.9 | 0 / 0 |
| spin-jobs-opt-sqlite-native | 500 | 13,271 | – | 14.2 | 0.1 | 37.6 | 0 / 0 |
| spin-jobs-v0.3-pg-native | 500 | 1,457 | 2,305 | 113.1 | 0.4 | 342.7 | 0 / 0 |
| spin-jobs-v0.3-sqlite-native | 500 | 12,489 | – | 14.1 | 0.1 | 39.9 | 0 / 0 |
