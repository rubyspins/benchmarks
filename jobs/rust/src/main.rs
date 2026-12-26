use apalis::prelude::*;
use apalis_postgres::{PgPool, PostgresStorage};
use apalis_redis::RedisStorage;
use apalis_sqlite::{SqlitePool, SqliteStorage};
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::fs::File;
use std::io::{BufWriter, Read, Write};
use std::net::TcpStream;
use std::path::Path;
use std::sync::atomic::{AtomicI64, Ordering};
use std::sync::{Arc, Mutex};
use std::time::{Instant, SystemTime, UNIX_EPOCH};
use tokio::sync::Notify;

#[derive(Debug, Clone, Serialize, Deserialize)]
struct BenchJob {
    key: String,
    kind: String,
    enq_ms: i64,
}

fn real_ms() -> i64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_millis() as i64
}

fn write_kv(path: &Path, pairs: &[(&str, String)]) {
    let mut f = File::create(path).unwrap();
    for (k, v) in pairs {
        writeln!(f, "{}={}", k, v).unwrap();
    }
}

fn cpu_digest(input: &str, rounds: usize) -> String {
    let mut cur = input.to_string();
    for _ in 0..rounds {
        let mut h = Sha256::new();
        h.update(cur.as_bytes());
        cur = hex::encode(h.finalize());
    }
    cur
}

fn http_get(port: u16, path: &str) {
    if let Ok(mut stream) = TcpStream::connect(("127.0.0.1", port)) {
        let req = format!(
            "GET {} HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n",
            path
        );
        let _ = stream.write_all(req.as_bytes());
        let mut buf = Vec::new();
        let _ = stream.read_to_end(&mut buf);
    }
}

struct SharedState {
    comp: Mutex<BufWriter<File>>,
    lat: Option<Mutex<BufWriter<File>>>,
    http_port: u16,
    completed: AtomicI64,
    handler_us: AtomicI64,
    target: i64,
    done: Notify,
}

async fn handle_job(job: BenchJob, state: Data<Arc<SharedState>>) -> Result<(), BoxDynError> {
    let t0 = Instant::now();
    if job.kind == "notify" {
        let port = state.http_port;
        tokio::task::spawn_blocking(move || http_get(port, "/notify?ms=2"))
            .await
            .ok();
    } else if job.kind == "preview" {
        let port = state.http_port;
        let k = job.key.clone();
        tokio::task::spawn_blocking(move || {
            http_get(port, "/preview?ms=15");
            let _ = cpu_digest(&k, 50);
        })
        .await
        .ok();
    }
    {
        let mut w = state.comp.lock().unwrap();
        writeln!(w, "{}", job.key).unwrap();
    }
    if let Some(ref lat_mu) = state.lat {
        if job.enq_ms > 0 {
            let lat = (real_ms() - job.enq_ms).max(0);
            let mut lw = lat_mu.lock().unwrap();
            writeln!(lw, "{}\t{}", job.key, lat).unwrap();
        }
    }
    state
        .handler_us
        .fetch_add(t0.elapsed().as_micros() as i64, Ordering::Relaxed);
    let prev = state.completed.fetch_add(1, Ordering::SeqCst);
    if prev + 1 >= state.target {
        state.done.notify_one();
    }
    Ok(())
}

macro_rules! run_backend_modes {
    ($storage:expr, $mode:expr, $out_dir:expr, $args:expr, $worker_name:expr, $concurrency:expr) => {{
        let mut storage = $storage;
        match $mode {
            "enqueue" => {
                let count: usize = $args[5].parse().unwrap();
                let style = $args[6].as_str();
                let mut acc =
                    BufWriter::new(File::create($out_dir.join("accepted.txt")).unwrap());
                let t0 = Instant::now();
                for i in 0..count {
                    let k = format!("job-{}", i);
                    storage
                        .push(BenchJob {
                            key: k.clone(),
                            kind: String::new(),
                            enq_ms: 0,
                        })
                        .await
                        .unwrap();
                    writeln!(acc, "{}", k).unwrap();
                }
                let elapsed_us = t0.elapsed().as_micros().max(1) as f64;
                acc.flush().unwrap();
                write_kv(
                    &$out_dir.join("run.kv"),
                    &[
                        ("mode", "enqueue".into()),
                        ("style", style.into()),
                        ("count", count.to_string()),
                        ("elapsed_ms", format!("{:.3}", elapsed_us / 1000.0)),
                        (
                            "rate_per_sec",
                            format!("{:.2}", (count as f64) * 1e6 / elapsed_us),
                        ),
                    ],
                );
            }
            "drain" => {
                let count: usize = $args[5].parse().unwrap();
                let mut acc =
                    BufWriter::new(File::create($out_dir.join("accepted.txt")).unwrap());
                let t_enq0 = Instant::now();
                for i in 0..count {
                    let k = format!("job-{}", i);
                    storage
                        .push(BenchJob {
                            key: k.clone(),
                            kind: String::new(),
                            enq_ms: 0,
                        })
                        .await
                        .unwrap();
                    writeln!(acc, "{}", k).unwrap();
                }
                let enq_us = t_enq0.elapsed().as_micros();
                acc.flush().unwrap();

                let state = Arc::new(SharedState {
                    comp: Mutex::new(BufWriter::new(
                        File::create($out_dir.join("completions.txt")).unwrap(),
                    )),
                    lat: None,
                    http_port: 0,
                    completed: AtomicI64::new(0),
                    handler_us: AtomicI64::new(0),
                    target: count as i64,
                    done: Notify::new(),
                });

                let worker = WorkerBuilder::new($worker_name)
                    .backend(storage)
                    .concurrency($concurrency)
                    .data(state.clone())
                    .build(handle_job);

                let t0 = Instant::now();
                let mut handle = tokio::spawn(async move { worker.run().await });
                tokio::select! {
                    _ = state.done.notified() => {}
                    result = &mut handle => panic!("worker exited before draining: {:?}", result),
                    _ = tokio::time::sleep(std::time::Duration::from_secs(300)) => panic!("drain timed out"),
                }
                let elapsed_us = t0.elapsed().as_micros().max(1);
                handle.abort();
                state.comp.lock().unwrap().flush().unwrap();
                let _ = File::create($out_dir.join("failed.txt"));
                let _ = File::create($out_dir.join("outstanding.txt"));
                let h_us = state.handler_us.load(Ordering::Relaxed) as u128;
                let s_us = elapsed_us.saturating_sub(h_us);
                write_kv(
                    &$out_dir.join("run.kv"),
                    &[
                        ("mode", "drain".into()),
                        ("count", count.to_string()),
                        ("completed", state.completed.load(Ordering::SeqCst).to_string()),
                        ("enqueue_ms", format!("{:.3}", enq_us as f64 / 1000.0)),
                        ("elapsed_ms", format!("{:.3}", elapsed_us as f64 / 1000.0)),
                        (
                            "rate_per_sec",
                            format!(
                                "{:.2}",
                                (state.completed.load(Ordering::SeqCst) as f64) * 1e6
                                    / (elapsed_us as f64)
                            ),
                        ),
                        ("handler_ms", format!("{:.3}", h_us as f64 / 1000.0)),
                        ("storage_wait_ms", format!("{:.3}", s_us as f64 / 1000.0)),
                    ],
                );
            }
            _ => panic!("unsupported mode for {}: {}", $worker_name, $mode),
        }
    }};
}

#[tokio::main]
async fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.len() < 5 {
        eprintln!("usage: apalis-bench <sqlite|postgres|redis> <mode> <spec> <out_dir> [args...]");
        std::process::exit(1);
    }
    let backend = args[1].as_str();
    let mode = args[2].as_str();
    let spec = args[3].as_str();
    let out_dir = Path::new(&args[4]);

    match backend {
        "sqlite" => {
            let url = format!("sqlite://{}?mode=rwc", spec);
            let pool = SqlitePool::connect(&url).await.unwrap();
            SqliteStorage::setup(&pool).await.unwrap();
            let storage = SqliteStorage::<BenchJob>::new(&pool);
            run_backend_modes!(storage, mode, out_dir, args, "apalis-sqlite", 4);
        }
        "postgres" => {
            let pool = PgPool::connect(spec).await.unwrap();
            PostgresStorage::setup(&pool).await.unwrap();
            let storage = PostgresStorage::<BenchJob>::new(&pool);
            run_backend_modes!(storage, mode, out_dir, args, "apalis-pg", 10);
        }
        "redis" => {
            let conn = apalis_redis::connect(spec).await.unwrap();
            let storage = RedisStorage::<BenchJob>::new(conn);
            run_backend_modes!(storage, mode, out_dir, args, "apalis-redis", 10);
        }
        _ => panic!("unknown backend: {}", backend),
    }
}
