# Jobs Benchmark Report: `linux-worker-one`

- **Host:** Linux 6.8.0-155-generic (x86_64, 8 CPUs, 15.6 GiB)
- **Recorded:** 2026-12-26T12:03:55Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [x86_64-linux] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [gcc 13.3.0 (cc)]
- **Services:** Redis=Redis server v=7.0.15 sha=00000000:0 malloc=jemalloc-5.3.0 bits=64 build=9d5b9ad0902a17d6; Postgres=postgres (PostgreSQL) 16.16 (Ubuntu 16.16-0ubuntu0.24.04.1); SQLite=3.45.1 2024-01-30 16:01:20 e876e51a0ed5c5b3126f52e532044363a014bc594cfefa87ffb5b82257ccalt1 (64-bit)

SpinKick drain uses one consumer. Maximum jobs per claim = 1.
Sidekiq worker threads = 1.

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | 20,000 | 14,462 (13,356–16,551) | 9,275 (8,827–10,023) | 60.9 (60.8–61.0) | 23.9 (19.2–31.0) | 1359.0 (1189.2–1466.5) | 0 / 0 |
| spin-kick-cruby | 20,000 | 12,598 (12,015–13,650) | 10,406 (10,259–11,191) | 36.5 (36.3–36.5) | 11.7 (10.5–12.1) | 1575.8 (1453.0–1654.0) | 0 / 0 |
| spin-kick-native | 20,000 | 14,573 (13,769–14,687) | 12,866 (12,471–12,977) | 30.2 (30.2–30.2) | 3.9 (2.9–4.0) | 1368.4 (1358.9–1448.7) | 0 / 0 |

## Range overlap check (drain throughput)

- **Inconclusive (ranges overlap):** `sidekiq-oss-redis` (13,356–16,551) vs `spin-kick-cruby` (12,015–13,650)
- **Inconclusive (ranges overlap):** `sidekiq-oss-redis` (13,356–16,551) vs `spin-kick-native` (13,769–14,687)
