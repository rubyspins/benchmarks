# Ruby Spins benchmarks

How fast is Ruby with [Road](https://github.com/rubyspins/spin-road) and [Spinoff](https://github.com/rubyspins/spinoff), next to other Ruby stacks, Rust and C? The apps are submodules, so the code sits beside its numbers.

| Workload | What it measures |
| --- | --- |
| [`campfire/`](campfire) | One chat app in ten versions, with [Basecamp's harness](https://github.com/basecamp/once-campfire-verification) |
| [`server12/`](server12) | [The $12 server challenge](https://github.com/arjaythedev/twelve-dollar-server-challenge): how many users 1 vCPU and 2 GB can serve |

## Results

22 December 2026, just before Road 0.12, on a Vultr server with 8 vCPUs (AMD EPYC): four for the app, four for the load, 16 connections. Requests per second, the median of three rounds for each of two passes. Every response was checked.

| App | Room | Messages | Sidebar | Search | Post | Avatar | CSS | /up |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Rails | 2,072 / 1,862 | 1,779 / 1,846 | 2,050 / 2,086 | 1,939 / 1,763 | 182 / 175 | 20,626 / 20,715 | 21,526 / 21,681 | 2,770 / 2,469 |
| Sinatra (Falcon) | 9,690 / 9,634 | 11,039 / 10,124 | 9,864 / 10,082 | 9,814 / 9,961 | 948 / 917 | 26,737 / 27,496 | 37,290 / 36,840 | 16,440 / 15,367 |
| Rage | 9,157 / 8,828 | 12,353 / 12,985 | 13,294 / 13,131 | 13,263 / 13,698 | 1,001 / 1,067 | 66,317 / 64,178 | 75,821 / 77,964 | 25,372 / 26,084 |
| Roda (Falcon) | 10,581 / 10,745 | 11,919 / 11,725 | 11,556 / 11,837 | 11,378 / 11,583 | 817 / 850 | 30,517 / 28,123 | 39,966 / 38,453 | 17,690 / 17,601 |
| Roda (Puma) | 4,504 / 5,097 | 5,390 / 5,886 | 6,256 / 6,507 | 6,490 / 6,453 | 541 / 560 | 3,480 / 3,343 | 12,733 / 12,579 | 26,005 / 27,056 |
| Ractors (Falcon) | 3,783 / 4,091 | 4,982 / 5,293 | 7,462 / 7,212 | 6,116 / 5,452 | 1,285 / 1,345 | 43,202 / 40,023 | 53,490 / 49,978 | 27,503 / 28,016 |
| **Road, CRuby** | 31,005 / 29,875 | 34,232 / 33,353 | 38,240 / 38,322 | 28,160 / 25,571 | 2,423 / 2,037 | 65,751 / 59,854 | 98,656 / 87,546 | 94,879 / 92,428 |
| **Road, native** | 30,938 / 28,924 | 33,797 / 31,025 | 36,789 / 36,094 | 37,045 / 32,561 | 2,801 / 2,632 | 68,457 / 61,220 | 104,766 / 97,579 | 104,276 / 97,209 |
| Rust | 18,952 / 20,031 | 17,778 / 18,321 | 21,246 / 21,282 | 21,206 / 21,484 | 2,239 / 2,428 | 65,115 / 65,241 | 66,862 / 64,566 | 33,473 / 34,126 |
| C | 29,392 / 26,337 | 28,707 / 29,516 | 31,656 / 31,035 | 31,322 / 29,995 | 2,058 / 1,981 | 17,065 / 17,250 | 36,425 / 39,083 | 54,899 / 53,981 |

Memory of all processes together, in MB:

| App | PSS |
|---|---:|
| Rails | 831 / 838 |
| Sinatra (Falcon) | 368 / 366 |
| Rage | 427 / 433 |
| Roda (Falcon) | 362 / 369 |
| Roda (Puma) | 542 / 552 |
| Ractors (Falcon) | 328 / 348 |
| **Road, CRuby** | 226 / 226 |
| **Road, native** | 133 / 133 |
| Rust | 112 / 113 |
| C | 49 / 49 |

`bin/report 2026-12-22-vultr-final` prints the rest: latency, reads while someone posts, pages at new addresses, and live messages.

**Read them with care**

- We tuned Road's port for this app. The others are as their authors wrote them, except that `campfire/build` gives four Ruby ports the newer order of search results that the harness expects.
- The fast apps answer the first four routes from finished pages in memory. "Pages at new addresses" shows them without.
- At live messages Road was behind every app but Roda on Puma in this run, and C did not keep 100 people connected.
- Other customers took up to 3.7% of the CPU time in some rounds, so small differences mean nothing. We call it a win only when the ranges of both passes don't overlap.

## Campfire

Needs Linux with 8 CPUs, Docker, Ruby, the SQLite CLI and FFmpeg. Don't run it as root.

```sh
git clone --recursive https://github.com/rubyspins/benchmarks.git && cd benchmarks
campfire/setup                   # patch the harness, build the load generator and the seed
campfire/build                   # all images, or: campfire/build road rust
campfire/run 2026-12-21-vultr    # into results/
```

| Profile | What it stands for |
| --- | --- |
| Basecamp's reads and posts | The same pages again and again: how fast an app hands out a page it has ready |
| Mixed | The same, while someone posts ten times a second in another room |
| New addresses (`--unique_urls`) | Pages nobody has ready: how fast an app builds and compresses one |
| Cable | 100, 500 and 1,000 people connected to a room that gets messages. Basecamp's harness signs them all in as one session; `CABLE_PEOPLE=1` makes each a separate person |

`campfire/harness.patch` registers the Ruby ports, reads the Puma Roda port's own schema, and records memory, CPU steal and Cable. The load, response checks and write audits are Basecamp's.

## $12 server

```sh
server12/check cruby             # the challenge's 42 checks
(cd server12/road && bundle exec road build server.rb -o build/feed) && server12/check native
```

Our entry was tuned after its first run, with ideas from other entries. Scores are in `results/2026-12-23-vultr-server12`. Compare them only with each other: the challenge's own leaderboard uses a different machine.

## Boxes

`bin/vps up campfire`, then `bin/vps down` as soon as the results are copied. Stopped boxes still bill.

## Licence

[MIT](LICENSE) for what is in this repository. Each submodule has its own licence, or none: check before you reuse it.
