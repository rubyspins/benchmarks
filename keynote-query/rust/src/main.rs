// keynote-query DATABASE RUNS prepare|cached
use chrono::{Duration, Utc};
use rusqlite::{Connection, Row};
use std::time::Instant;

const SQL: &str = include_str!("../../query.sql");
const WARMUP: usize = 500;

#[allow(dead_code)]
struct Order {
    id: i64,
    customer_id: i64,
    status: String,
    placed_at: String,
}

fn order(row: &Row) -> rusqlite::Result<Order> {
    Ok(Order { id: row.get(0)?, customer_id: row.get(1)?, status: row.get(2)?, placed_at: row.get(3)? })
}

fn orders(db: &Connection, cached: bool) -> rusqlite::Result<Vec<Order>> {
    let since = (Utc::now() - Duration::days(90)).format("%Y-%m-%d %H:%M:%S%.6f").to_string();
    if cached {
        let mut statement = db.prepare_cached(SQL)?;
        let rows = statement.query_map([since], order)?;
        rows.collect()
    } else {
        let mut statement = db.prepare(SQL)?;
        let rows = statement.query_map([since], order)?;
        rows.collect()
    }
}

fn cpu() -> f64 {
    let mut t = libc::timespec { tv_sec: 0, tv_nsec: 0 };
    unsafe { libc::clock_gettime(libc::CLOCK_PROCESS_CPUTIME_ID, &mut t) };
    t.tv_sec as f64 + t.tv_nsec as f64 / 1e9
}

fn main() -> rusqlite::Result<()> {
    let args: Vec<String> = std::env::args().collect();
    let db = Connection::open(&args[1])?;
    db.execute_batch(include_str!("../../pragmas.sql"))?;
    let runs: usize = args[2].parse().expect("runs");
    let cached = args[3] == "cached";
    let mut found = Vec::new();
    for _ in 0..WARMUP {
        found = orders(&db, cached)?;
    }
    let (wall, start) = (Instant::now(), cpu());
    for _ in 0..runs {
        found = orders(&db, cached)?;
    }
    let (cpu, wall) = (cpu() - start, wall.elapsed().as_secs_f64());
    let ids: Vec<String> = found.iter().map(|o| o.id.to_string()).collect();
    let name = if cached { "rust-cached" } else { "rust-prepare" };
    println!("{name}\t{}\t{wall:.4}\t{cpu:.4}\t{}", rusqlite::version(), ids.join(","));
    Ok(())
}
