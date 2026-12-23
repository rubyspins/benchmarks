# Ruby Spins benchmarks

Private until we choose what to publish. Campfire is our one benchmark for comparing frameworks, made as thorough as we can. The $12 server is for our own tuning. Every app is a submodule pinned to the commit we measured.

| Workload | What it measures |
| --- | --- |
| [`campfire/`](campfire) | One chat app in ten versions, with [Basecamp's harness](https://github.com/basecamp/once-campfire-verification) |
| [`server12/`](server12) | [The $12 server challenge](https://github.com/arjaythedev/twelve-dollar-server-challenge): how many users 1 vCPU and 2 GB can serve |

No results yet.

## Campfire

Needs Linux with 8 CPUs, Docker, Ruby, the SQLite CLI and FFmpeg. Don't run it as root.

```sh
git clone --recursive git@github.com:rubyspins/benchmarks.git && cd benchmarks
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

CRuby runs on Puma: Road's own server uses `select` on CRuby, whose cost grows with every open connection.

## Boxes

`bin/vps up campfire`, then `bin/vps down` as soon as the results are copied. Stopped boxes still bill.
