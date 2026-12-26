# Jobs benchmarks

Reproducible local and Linux/Vultr comparison suite for `spin-jobs` (SQLite, PostgreSQL), `spin-kick` (Redis), Sidekiq OSS, Rust Apalis, Go River, Go Asynq, and Faktory with Ruby workers.

## Commands

```sh
jobs/setup                          # isolated baseline checkout, Ruby bundle, Spinel/Rust/Go builds, checker self-test
jobs/run <label> --suite smoke      # quick 2-round verification from clean state
jobs/run <label> --suite baseline   # full baseline sweep with warmup + rotated rounds
jobs/report <label>                 # regenerate Markdown tables from results/<label>/jobs/
```

Results are stored under `results/<label>/jobs/` with `manifest.json` and raw per-round JSON files.

## Verification & reconciliation

Every job carries a unique ID. `jobs/lib/reconcile.rb` reconciles accepted IDs logged outside the queue against completions, terminal failures, and outstanding jobs, reporting missing IDs, unexpected IDs, and duplicate executions separately (even when an idempotent handler suppresses a second effect).

Run the checker self-test directly:

```sh
ruby jobs/test/reconcile_test.rb
```
