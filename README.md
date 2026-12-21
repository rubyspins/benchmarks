# Ruby Spins benchmarks

Private until we choose what to publish. Every app is a submodule pinned to the commit we measured.

| Workload | What it measures |
| --- | --- |
| [`campfire/`](campfire) | One chat app in ten versions, with [Basecamp's harness](https://github.com/basecamp/once-campfire-verification) |
| [`server12/`](server12) | [The $12 server challenge](https://github.com/arjaythedev/twelve-dollar-server-challenge): how many users 1 vCPU and 2 GB can serve |
| [`desk/`](desk) | [Workshop Desk](https://github.com/rubyspins/workshop-desk), a booking app in eight stacks |

No results yet.

## Campfire

Needs Linux with 8 CPUs, Docker, Ruby, the SQLite CLI and FFmpeg. Don't run it as root.

```sh
git clone --recursive git@github.com:rubyspins/benchmarks.git && cd benchmarks
campfire/setup                   # patch the harness, build the load generator and the seed
campfire/build                   # all images, or: campfire/build road rust
campfire/run 2026-12-21-vultr    # into results/
```

`campfire/harness.patch` registers the Ruby ports, reads the Puma Roda port's own schema, and records memory, CPU steal and Cable. The load, response checks and write audits are Basecamp's.

## $12 server

```sh
server12/check cruby             # the challenge's 42 checks
(cd server12/road && bundle exec road build server.rb -o build/feed) && server12/check native
```

CRuby runs on Puma: Road's own server uses `select` on CRuby, whose cost grows with every open connection.

## Boxes

`bin/vps up campfire`, then `bin/vps down` as soon as the results are copied. Stopped boxes still bill.
