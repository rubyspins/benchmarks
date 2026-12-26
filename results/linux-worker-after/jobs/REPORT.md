# Jobs Benchmark Report: `linux-worker-after`

- **Host:** Linux 6.8.0-155-generic (x86_64, 8 CPUs, 15.6 GiB)
- **Recorded:** 2026-12-26T11:59:40Z
- **Ruby:** ruby 4.0.10 (2026-11-19 revision a704b7cd95) +YJIT +PRISM [x86_64-linux] (YJIT=true)
- **Spinel:** spinel 2026.12.22.1 (955e161b4b) [gcc 13.3.0 (cc)]
- **Services:** Redis=Redis server v=7.0.15 sha=00000000:0 malloc=jemalloc-5.3.0 bits=64 build=9d5b9ad0902a17d6; Postgres=postgres (PostgreSQL) 16.16 (Ubuntu 16.16-0ubuntu0.24.04.1); SQLite=3.45.1 2024-01-30 16:01:20 e876e51a0ed5c5b3126f52e532044363a014bc594cfefa87ffb5b82257ccalt1 (64-bit)

SpinKick drain uses one consumer. Maximum jobs per claim = 1.
Sidekiq worker threads = 5.

CPU includes runner startup, enqueue and drain plus sampled service processes. RSS estimates sum runner and sampled service peaks. Mixed runs use sampling only. Container service costs are excluded.

## Enqueue throughput

| System | Style | Count | Enqueues/s (median, range) | RSS estimate (MiB) | Accepted IDs |
| --- | --- | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | bulk | 100,000 | 198,564 (169,944–199,524) | 68.8 (68.8–69.0) | ok |
| spin-kick-cruby | bulk | 100,000 | 125,636 (110,283–142,592) | 54.3 (54.3–54.5) | ok |
| spin-kick-native | bulk | 100,000 | 166,008 (165,823–171,871) | 48.2 (48.1–48.3) | ok |

## Backlog drain (speed, efficiency, profile)

| System | Jobs | Unique/s (median, range) | Jobs / CPU-s | RSS estimate (MiB) | Handler ms | Non-handler ms | Missing / Dup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| sidekiq-oss-redis | 20,000 | 14,534 (13,504–17,165) | 7,627 (7,168–8,405) | 61.6 (61.4–61.8) | 62.8 (48.6–66.4) | 1313.3 (1116.6–1414.7) | 0 / 0 |
| spin-kick-cruby | 20,000 | 11,850 (11,620–13,323) | 10,149 (9,911–11,056) | 36.4 (36.3–36.5) | 14.0 (11.5–18.2) | 1669.6 (1489.7–1707.2) | 0 / 0 |
| spin-kick-native | 20,000 | 14,497 (14,390–16,575) | 13,014 (12,988–14,466) | 30.2 (30.2–30.3) | 3.6 (2.7–3.8) | 1376.1 (1204.0–1386.0) | 0 / 0 |

## Range overlap check (drain throughput)

- **Inconclusive (ranges overlap):** `sidekiq-oss-redis` (13,504–17,165) vs `spin-kick-native` (14,390–16,575)
