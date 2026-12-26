# Jobs benchmarks

Compare SpinJobs (SQLite and PostgreSQL), SpinKick (Redis), Sidekiq OSS, Rust Apalis, Go River, Go Asynq and Faktory with Ruby workers.

Run from the repository root with Ruby and Bundler, spin-off, Spinel, Python 3.9+, Rust, Go, Redis and PostgreSQL installed. Faktory needs Docker. Check out spin-kick next to benchmarks. Set SPIN_JOBS_LIB to the candidate's absolute lib directory for both setup and runs. Setup checks out v0.3.1 separately.

```sh
jobs/setup
jobs/run quick --suite smoke
jobs/run comparison --suite compare --rounds 3
SPIN_KICK_BATCH=1 jobs/run single --suite compare --systems spin-kick-native,sidekiq-oss-redis --workloads drain --drain-count 5000 --rounds 3
jobs/report single
ruby jobs/test/reconcile_test.rb
```

Use a fresh label per run. Each results directory contains the configuration, tool versions and raw rounds. Use `--suite full` for all systems. Unsupported workloads are marked explicitly. Apalis Redis is excluded from large drains after a 10,000-job stall.

## Reading the results

- Drain measures a preloaded backlog. SpinKick uses one consumer and defaults **in this benchmark** to 16 claims per batch. The production pool defaults to one. Sidekiq uses five threads by default and starts timing after worker readiness. Enqueue checks accepted IDs only.
- Drain and mixed runs require one completion per accepted ID. Fault runs kill workers before and after a side effect. The handler suppresses repeated effects. Missing completions alone cannot tell you whether an effect happened.
- CPU includes startup and preload. Service CPU and memory are sampled. Short runs and Docker costs make efficiency comparisons especially uncertain. Mixed achieved rate measures producer pacing.
- Linux used 8 vCPUs and 16 GiB, with CPUs 0–3 for workers and services and 4–7 for the harness and mixed producer. Candidates were SpinJobs 295d1d5 and SpinKick 9356f4d. Single-round scale and SQL runs are exploratory.

### Reports

| Host | Redis drain | Single claim | Scale | SQL | Mixed | Crash |
| --- | --- | --- | --- | --- | --- | --- |
| Linux | [Ruby, Rust, Go](../results/linux-redis/jobs/REPORT.md) | [Control](../results/linux-single/jobs/REPORT.md) | [500k/1M](../results/linux-scale/jobs/REPORT.md) | [SQL](../results/linux-sql/jobs/REPORT.md) | [Latency](../results/linux-mixed/jobs/REPORT.md) | [Recovery](../results/linux-crash/jobs/REPORT.md) |
| macOS | [Includes Faktory](../results/mac-review-cross/jobs/REPORT.md) | [Control](../results/mac-review-single/jobs/REPORT.md) | [500k/1M](../results/mac-review-scale/jobs/REPORT.md) | [SQL](../results/mac-review-sql/jobs/REPORT.md) | [Latency](../results/mac-review-batch/jobs/REPORT.md) | [Recovery](../results/mac-review-single/jobs/REPORT.md) |
