# Ruby Spins benchmarks

How fast is Ruby with [Road](https://github.com/rubyspins/spin-road) and [Spinoff](https://github.com/rubyspins/spinoff), next to other Ruby stacks, Rust and C? The apps are submodules, so the code sits beside its numbers.

| Workload | What it measures |
| --- | --- |
| [`campfire/`](campfire) | One chat app in ten versions, with [Basecamp's harness](https://github.com/basecamp/once-campfire-verification) |
| [`server12/`](server12) | [The $12 server challenge](https://github.com/arjaythedev/twelve-dollar-server-challenge): how many users 1 vCPU and 2 GB can serve |
| [`keynote-query/`](keynote-query) | The query from DHH's Kaigi on Rails keynote, with ActiveRecord, Spinoff and Rust |
| [`jobs/`](jobs) | Background jobs: `spin-jobs`, `spin-kick`, Sidekiq, Apalis, River, Asynq and Faktory |

## Results

23 December 2026, Road 0.12.0, on a Vultr server with 8 vCPUs (AMD EPYC): four for the app, four for the load, 16 connections. Requests per second, the median of three rounds for each of two passes. Every response was checked.

| App | Room | Messages | Sidebar | Search | Post | Avatar | CSS | /up |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Rails | 2,281 / 2,162 | 2,210 / 2,062 | 2,438 / 2,285 | 2,208 / 2,086 | 221 / 219 | 23,295 / 23,666 | 24,908 / 26,289 | 3,172 / 2,975 |
| Sinatra (Falcon) | 11,451 / 11,242 | 12,117 / 12,085 | 11,625 / 11,465 | 11,588 / 11,873 | 1,113 / 1,104 | 34,990 / 34,035 | 44,531 / 44,556 | 19,264 / 19,762 |
| Rage | 10,164 / 10,134 | 14,461 / 14,878 | 16,093 / 15,896 | 15,639 / 15,985 | 1,307 / 1,341 | 87,343 / 84,679 | 101,440 / 95,744 | 32,349 / 32,150 |
| Roda (Falcon) | 12,651 / 12,542 | 13,832 / 13,936 | 13,451 / 13,765 | 13,763 / 13,557 | 1,085 / 1,060 | 35,918 / 36,363 | 46,662 / 47,175 | 21,230 / 21,150 |
| Roda (Puma) | 4,959 / 5,587 | 5,898 / 6,220 | 6,742 / 7,044 | 7,120 / 7,080 | 626 / 659 | 3,997 / 3,928 | 13,905 / 14,065 | 29,241 / 29,941 |
| Ractors (Falcon) | 4,413 / 4,331 | 5,898 / 5,915 | 8,374 / 9,574 | 6,569 / 6,582 | 1,646 / 1,598 | 52,897 / 54,760 | 64,715 / 64,605 | 32,751 / 34,268 |
| **Road, CRuby** | 38,900 / 36,762 | 42,572 / 41,987 | 49,661 / 50,351 | 33,137 / 33,819 | 2,596 / 2,637 | 83,133 / 84,454 | 122,650 / 121,446 | 121,100 / 119,087 |
| **Road, native** | 35,393 / 35,283 | 38,662 / 37,355 | 44,404 / 44,929 | 40,167 / 42,828 | 3,258 / 3,064 | 80,661 / 81,833 | 129,007 / 126,646 | 127,780 / 128,752 |
| Rust | 22,652 / 22,285 | 21,811 / 21,061 | 24,923 / 25,308 | 24,450 / 24,458 | 2,587 / 2,631 | 77,124 / 76,533 | 82,167 / 79,843 | 42,115 / 41,959 |
| C | 32,947 / 32,378 | 35,327 / 34,467 | 35,807 / 35,524 | 36,547 / 36,163 | 2,150 / 2,068 | 20,571 / 19,717 | 45,842 / 43,261 | 66,866 / 66,121 |

Messages per second that reach everyone in a room, two rounds, each listener a separate person:

| App | 100 people | 500 people |
|---|---:|---:|
| Rails | 133 / 132 | 393 connected / 426 connected |
| Sinatra (Falcon) | 194 / 183 | 40 / 38 |
| Rage | 490 / 505 | 113 / 118 |
| Roda (Falcon) | 178 / 183 | 40 / 39 |
| Ractors (Falcon) | 595 / 604 | 141 / 133 |
| **Road, CRuby** | 444 / 488 | 134 / 140 |
| **Road, native** | 667 / 625 | 150 / 140 |
| Rust | 1,388 / 1,385 | 486 / 496 |
| C | 18 connected / 28 connected | 59 connected / 48 connected |

Pages at new addresses, which nobody has ready, in requests per second. One pass, so treat close results as ties:

| App | Room | Messages | Sidebar | Search |
|---|---:|---:|---:|---:|
| Rails | 108 | 163 | 355 | 214 |
| Sinatra (Falcon) | 4,871 | 6,209 | 4,522 | 6,704 |
| Rage | 4,038 | 8,890 | 4,910 | 6,608 |
| Roda (Falcon) | 4,817 | 5,789 | 4,580 | 6,594 |
| Roda (Puma) | 504 | 747 | 958 | 862 |
| Ractors (Falcon) | 4,507 | 5,893 | 8,841 | 6,634 |
| **Road, CRuby** | 9,412 | 16,455 | 12,909 | 9,128 |
| **Road, native** | 9,954 | 16,544 | 12,851 | 12,432 |
| Rust | 9,243 | 9,586 | 9,952 | 9,708 |
| C | 772 | 910 | 6,478 | 1,981 |

Memory of all processes together, in MB:

| App | PSS |
|---|---:|
| Rails | 830 / 839 |
| Sinatra (Falcon) | 385 / 387 |
| Rage | 455 / 456 |
| Roda (Falcon) | 424 / 420 |
| Roda (Puma) | 561 / 558 |
| Ractors (Falcon) | 399 / 400 |
| **Road, CRuby** | 225 / 223 |
| **Road, native** | 133 / 134 |
| Rust | 113 / 113 |
| C | 49 / 49 |

Lines of backend code, counted by [Basecamp's rules](https://github.com/basecamp/once-campfire-verification/blob/main/docs/performance-review.md#application-source-size): code and the executable lines of templates, without blank lines, comments, tests, generated files, frontend or libraries (`bin/loc`):

| App | Code | Templates | Total |
|---|---:|---:|---:|
| Rails | 4,456 | 1,054 | 5,510 |
| Sinatra (Falcon) | 4,839 | 617 | 5,456 |
| Rage | 5,103 | 617 | 5,720 |
| Roda (Falcon) | 5,098 | 617 | 5,715 |
| Roda (Puma) | 4,557 | 960 | 5,517 |
| Ractors (Falcon) | 13,883 | 637 | 14,520 |
| **Road**, CRuby and native | 4,098 | 728 | 4,826 |
| Rust | 30,066 | 873 | 30,939 |
| C | 94,651 | 0 | 94,651 |

`bin/report 2026-12-23-vultr-0.12` prints the rest, such as latency. Live messages are in `results/2026-12-23-vultr-0.12-cable-*`.

**Read them with care**

- We tuned Road's port for this app. The others are as their authors wrote them, except that `campfire/build` gives four Ruby ports the newer order of search results that the harness expects.
- The fast apps answer the first four routes from finished pages in memory. "Pages at new addresses" shows them without.
- C did not keep 100 people connected here, and we have not found out why. Roda on Puma keeps its own database, which could not take our test accounts.
- Lines of code leave out every library, our own gems included. Rails is counted before it gained voice messages, custom emoji and imports, which no other version has. `bin/loc --check` comes within 1% of the counts Basecamp published for Rails, Rust and C.
- We call it a win only when the ranges of both passes don't overlap. Road on CRuby and Rust tie at posting, for example.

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

Our entry was tuned after its first run, with ideas from other entries. Scores are in `results/2026-12-23-vultr-server12`; they come from the app as it was then, with hand-written SQL, and the current code has not been scored. Compare them only with each other: the challenge's own leaderboard uses a different machine.

## Boxes

`bin/vps up campfire`, then `bin/vps down` as soon as the results are copied. Stopped boxes still bill.

## Licence

[MIT](LICENSE) for what is in this repository. Each submodule has its own licence, or none: check before you reuse it.
