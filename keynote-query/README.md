# The keynote query

DHH's [Kaigi on Rails keynote](https://www.youtube.com/watch?v=ayVzHr75gls) showed one ActiveRecord query and said that Rust runs it about five times faster. This runs that query with ActiveRecord, [Spinoff](https://github.com/rubyspins/spinoff), the plain `sqlite3` gem and Rust's `rusqlite`. It isn't his benchmark: his data and code aren't public, so the tables and rows here are ours.

## What is the same for all

- **Database:** SQLite, the same library file for every program, with the settings Rails gives each connection ([`pragmas.sql`](pragmas.sql)).
- **Rows** ([`seed.rb`](seed.rb), fixed seed): 10,000 customers, 1,000 products, 100,000 orders over a year, about 300,000 line items. Indexes on `orders (status, placed_at)`, `orders (customer_id)`, `line_items (order_id)` and `line_items (product_id)`.
- **Two shops.** In `local` half the customers are Danish and a third of the products are books, so ten orders are found quickly. In `world` both are one in ten, and SQLite looks through hundreds of orders.
- **Answer:** the ten newest orders. The runner stops if two programs disagree.

ActiveRecord, Spinoff and Rust build an object or struct for each order. The `sqlite3` gem returns arrays. "As on the slide" builds the query on every run; `.query`, "prepared" and `prepare_cached` keep it ready.

## Run it

Needs Ruby 4.0, Rust and SQLite from Homebrew, or `SQLITE=/its/prefix`. `SPINEL_ROOT`, a built checkout of [rubyspins/spinel](https://github.com/rubyspins/spinel) at `f2b03e82c3`, adds the native Spinoff program.

```sh
SPINEL_ROOT=~/spinel ./build.sh
./run          # 5 rounds of 5,000 queries, each after 500 to warm up; the programs take turns
```

## Results

26 December 2026, Apple M1 Max, macOS 15.8, Ruby 4.0.10 with YJIT, ActiveRecord 8.1.4.1, Spinoff 0.14.0, `rusqlite` 0.37, SQLite 3.55.0. Seconds for 5,000 queries, the median of seven rounds (`./run 7`). Other apps were open (load average 5 to 13), so treat differences below a tenth as ties. [Every round](results/2026-12-26-m1-max.json).

| | `local` | `world` |
| --- | ---: | ---: |
| ActiveRecord | 0.82 | 2.26 |
| Spinoff, as on the slide | 0.26 | 1.56 |
| Spinoff, `.query` | 0.20 | 1.39 |
| `sqlite3` gem, `execute` | 0.23 | 1.49 |
| `sqlite3` gem, prepared | 0.16 | 1.35 |
| Rust, `prepare` | 0.19 | 1.41 |
| Rust, `prepare_cached` | 0.14 | 1.38 |
| Spinoff native, as on the slide | 0.27 | 1.51 |
| Spinoff native, `.query` | 0.18 | 1.41 |

- Written as on the slide, Spinoff takes a third of ActiveRecord's time in `local`. With `.query` it is level with Rust that prepares its query on every run.
- **Rust that keeps its query prepared is the fastest here:** 0.14 s against 0.20 s for `.query`.
- In `world` SQLite does most of the work, so all but ActiveRecord are close to a tie.
- Compiling Spinoff changes little: the time goes to SQLite and to calls into it.
