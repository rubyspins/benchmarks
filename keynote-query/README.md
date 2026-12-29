# The keynote query

DHH's [Kaigi on Rails keynote](https://www.youtube.com/watch?v=ayVzHr75gls) showed one ActiveRecord query and said that Rust runs it about five times faster. This runs that query with ActiveRecord, [Spinoff](https://github.com/rubyspins/spinoff), the plain `sqlite3` gem and Rust's `rusqlite`. It isn't his benchmark: his data and code aren't public, so the tables and rows here are ours.

## What is the same for all

- **Database:** SQLite, the same library file for every program, with the settings Rails gives each connection ([`pragmas.sql`](pragmas.sql)).
- **Rows** ([`seed.rb`](seed.rb), fixed seed): 10,000 customers, 1,000 products, 100,000 orders over a year, about 300,000 line items. Indexes on `orders (status, placed_at)`, `orders (customer_id)`, `line_items (order_id)` and `line_items (product_id)`.
- **Two shops.** In `local` half the customers are Danish and a third of the products are books, so ten orders are found quickly. In `world` both are one in ten, and SQLite looks through hundreds of orders.
- **Answer:** the ten newest orders. The runner stops if two programs disagree.

ActiveRecord, Spinoff and Rust build an object or struct for each order. The `sqlite3` gem returns arrays. "As on the slide" builds the query on every run; `.query`, "prepared" and `prepare_cached` keep it ready.

## Run it

Needs Ruby 4.0 or newer, Rust and SQLite from Homebrew, or `SQLITE=/its/prefix`. `SPINEL_ROOT`, a built checkout of [rubyspins/spinel](https://github.com/rubyspins/spinel) at `f2b03e82c3`, adds the native Spinoff program.

```sh
SPINEL_ROOT=~/spinel ./build.sh
./run          # 5 rounds of 5,000 queries, each after 500 to warm up; the programs take turns
```

`RUBIES` compares several in the same rounds. Give it to `build.sh` too:

```sh
export RUBIES="ruby --yjit,/opt/ruby-4.1/bin/ruby --yjit,/opt/ruby-4.1/bin/ruby --zjit"
```

It stops if a JIT is off. When `Gemfile.lock` names another Bundler than the Ruby has, `bundler/setup` restarts Ruby and drops flags from the command line, so `run` passes them in `RUBYOPT`.

## Results

29 December 2026, Apple M1 Max, macOS 15.8, Ruby 4.0.10 and 4.1.0, ActiveRecord 8.1.4.1, Spinoff 0.14.0, `rusqlite` 0.37, SQLite 3.55.0. Seconds for 5,000 queries, the median of seven rounds (`./run 7`), at a load average of about 4. Treat differences below a tenth as ties. [Every round](results/2026-12-29-m1-max.json).

| `local` | 4.0 YJIT | 4.1 YJIT | 4.1 ZJIT |
| --- | ---: | ---: | ---: |
| ActiveRecord | 0.74 | 0.63 | 0.59 |
| Spinoff, as on the slide | 0.25 | 0.23 | 0.23 |
| Spinoff, `.query` | 0.19 | 0.19 | 0.19 |
| `sqlite3` gem, `execute` | 0.21 | 0.22 | 0.21 |
| `sqlite3` gem, prepared | 0.15 | 0.16 | 0.16 |
| Rust, `prepare` / `prepare_cached` | 0.19 / 0.13 | | |

| `world` | 4.0 YJIT | 4.1 YJIT | 4.1 ZJIT |
| --- | ---: | ---: | ---: |
| ActiveRecord | 1.82 | 1.69 | 1.66 |
| Spinoff, as on the slide | 1.31 | 1.29 | 1.29 |
| Spinoff, `.query` | 1.24 | 1.24 | 1.24 |
| `sqlite3` gem, `execute` | 1.27 | 1.27 | 1.27 |
| `sqlite3` gem, prepared | 1.21 | 1.21 | 1.22 |
| Rust, `prepare` / `prepare_cached` | 1.24 / 1.18 | | |

- **Ruby 4.1 helps ActiveRecord most:** 15% less time with YJIT and 20% with ZJIT in `local`. Spinoff and the plain gem stay about where they were.
- Written as on the slide, Spinoff takes a third of ActiveRecord's time on Ruby 4.0 and 38% on 4.1 with ZJIT. With `.query` it is level with Rust that prepares its query on every run.
- **Rust that keeps its query prepared is the fastest here:** 0.13 s against 0.19 s for `.query`.
- In `world` SQLite does most of the work, so all but ActiveRecord are close to a tie.
- Compiling Spinoff with Spinel changed little in [the run of 26 December](results/2026-12-26-m1-max.json), on Ruby 4.0 and a busier Mac: 0.27 s as on the slide and 0.18 s with `.query`, against 0.26 s and 0.20 s on Ruby.
