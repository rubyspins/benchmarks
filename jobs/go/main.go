package main

import (
	"bufio"
	"context"
	"crypto/sha256"
	"database/sql"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"github.com/hibiken/asynq"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/riverqueue/river"
	"github.com/riverqueue/river/riverdriver/riverpgxv5"
	"github.com/riverqueue/river/riverdriver/riversqlite"
	"github.com/riverqueue/river/rivermigrate"
	_ "modernc.org/sqlite"
)

type BenchArgs struct {
	Key      string `json:"key"`
	TaskKind string `json:"kind,omitempty"`
	EnqMs    int64  `json:"enq_ms,omitempty"`
}

func (BenchArgs) Kind() string { return "bench" }

func writeKV(path string, pairs [][2]string) {
	f, err := os.Create(path)
	if err != nil {
		panic(err)
	}
	defer f.Close()
	for _, p := range pairs {
		fmt.Fprintf(f, "%s=%s\n", p[0], p[1])
	}
}

func cpuDigest(input string, rounds int) string {
	cur := input
	for i := 0; i < rounds; i++ {
		sum := sha256.Sum256([]byte(cur))
		cur = hex.EncodeToString(sum[:])
	}
	return cur
}

func httpGet(port int, path string) {
	resp, err := http.Get(fmt.Sprintf("http://127.0.0.1:%d%s", port, path))
	if err != nil {
		return
	}
	_, _ = io.Copy(io.Discard, resp.Body)
	resp.Body.Close()
}

type riverWorker struct {
	river.WorkerDefaults[BenchArgs]
	mu        sync.Mutex
	compW     *bufio.Writer
	latW      *bufio.Writer
	httpPort  int
	completed atomic.Int64
	handlerUs atomic.Int64
	target    int64
	doneCh    chan struct{}
	once      sync.Once
}

func (w *riverWorker) Work(ctx context.Context, job *river.Job[BenchArgs]) error {
	t0 := time.Now()
	args := job.Args
	if args.TaskKind == "notify" {
		httpGet(w.httpPort, "/notify?ms=2")
	} else if args.TaskKind == "preview" {
		httpGet(w.httpPort, "/preview?ms=15")
		_ = cpuDigest(args.Key, 50)
	}
	w.mu.Lock()
	_, _ = w.compW.WriteString(args.Key + "\n")
	if w.latW != nil && args.EnqMs > 0 {
		lat := time.Now().UnixMilli() - args.EnqMs
		if lat < 0 {
			lat = 0
		}
		_, _ = fmt.Fprintf(w.latW, "%s\t%d\n", args.Key, lat)
	}
	w.mu.Unlock()
	w.handlerUs.Add(time.Since(t0).Microseconds())
	if w.completed.Add(1) >= w.target {
		w.once.Do(func() { close(w.doneCh) })
	}
	return nil
}

func runRiverPostgres(mode, dbURL, outDir string, rest []string) {
	ctx := context.Background()
	pool, err := pgxpool.New(ctx, dbURL)
	if err != nil {
		panic(err)
	}
	defer pool.Close()

	drv := riverpgxv5.New(pool)
	migrator, err := rivermigrate.New(drv, nil)
	if err != nil {
		panic(err)
	}
	if _, err := migrator.Migrate(ctx, rivermigrate.DirectionUp, nil); err != nil {
		panic(err)
	}

	switch mode {
	case "enqueue":
		count, _ := strconv.Atoi(rest[0])
		style := rest[1]
		client, err := river.NewClient(drv, &river.Config{})
		if err != nil {
			panic(err)
		}
		accF, _ := os.Create(filepath.Join(outDir, "accepted.txt"))
		accW := bufio.NewWriter(accF)
		t0 := time.Now()
		if style == "single" {
			for i := 0; i < count; i++ {
				k := fmt.Sprintf("job-%d", i)
				if _, err := client.Insert(ctx, BenchArgs{Key: k}, nil); err != nil {
					panic(err)
				}
				_, _ = accW.WriteString(k + "\n")
			}
		} else {
			batch := 500
			for i := 0; i < count; i += batch {
				stop := i + batch
				if stop > count {
					stop = count
				}
				params := make([]river.InsertManyParams, 0, stop-i)
				for j := i; j < stop; j++ {
					k := fmt.Sprintf("job-%d", j)
					params = append(params, river.InsertManyParams{Args: BenchArgs{Key: k}})
					_, _ = accW.WriteString(k + "\n")
				}
				if _, err := client.InsertMany(ctx, params); err != nil {
					panic(err)
				}
			}
		}
		elapsedUs := time.Since(t0).Microseconds()
		accW.Flush()
		accF.Close()
		writeKV(filepath.Join(outDir, "run.kv"), [][2]string{
			{"mode", "enqueue"},
			{"style", style},
			{"count", strconv.Itoa(count)},
			{"elapsed_ms", fmt.Sprintf("%.3f", float64(elapsedUs)/1000.0)},
			{"rate_per_sec", fmt.Sprintf("%.2f", float64(count)*1e6/float64(max64(elapsedUs, 1)))},
		})

	case "drain":
		count, _ := strconv.Atoi(rest[0])
		workers := river.NewWorkers()
		compF, _ := os.Create(filepath.Join(outDir, "completions.txt"))
		compW := bufio.NewWriter(compF)
		w := &riverWorker{compW: compW, target: int64(count), doneCh: make(chan struct{})}
		river.AddWorker(workers, w)

		client, err := river.NewClient(drv, &river.Config{
			Queues:  map[string]river.QueueConfig{river.QueueDefault: {MaxWorkers: 10}},
			Workers: workers,
		})
		if err != nil {
			panic(err)
		}

		accF, _ := os.Create(filepath.Join(outDir, "accepted.txt"))
		accW := bufio.NewWriter(accF)
		tEnq0 := time.Now()
		batch := 500
		for i := 0; i < count; i += batch {
			stop := i + batch
			if stop > count {
				stop = count
			}
			params := make([]river.InsertManyParams, 0, stop-i)
			for j := i; j < stop; j++ {
				k := fmt.Sprintf("job-%d", j)
				params = append(params, river.InsertManyParams{Args: BenchArgs{Key: k}})
				_, _ = accW.WriteString(k + "\n")
			}
			if _, err := client.InsertMany(ctx, params); err != nil {
				panic(err)
			}
		}
		enqUs := time.Since(tEnq0).Microseconds()
		accW.Flush()
		accF.Close()

		t0 := time.Now()
		if err := client.Start(ctx); err != nil {
			panic(err)
		}
		<-w.doneCh
		elapsedUs := time.Since(t0).Microseconds()
		_ = client.Stop(ctx)
		compW.Flush()
		compF.Close()
		_ = os.WriteFile(filepath.Join(outDir, "failed.txt"), nil, 0o644)
		_ = os.WriteFile(filepath.Join(outDir, "outstanding.txt"), nil, 0o644)
		storageUs := max64(elapsedUs-w.handlerUs.Load(), 0)
		writeKV(filepath.Join(outDir, "run.kv"), [][2]string{
			{"mode", "drain"},
			{"count", strconv.Itoa(count)},
			{"completed", strconv.FormatInt(w.completed.Load(), 10)},
			{"enqueue_ms", fmt.Sprintf("%.3f", float64(enqUs)/1000.0)},
			{"elapsed_ms", fmt.Sprintf("%.3f", float64(elapsedUs)/1000.0)},
			{"rate_per_sec", fmt.Sprintf("%.2f", float64(w.completed.Load())*1e6/float64(max64(elapsedUs, 1)))},
			{"handler_ms", fmt.Sprintf("%.3f", float64(w.handlerUs.Load())/1000.0)},
			{"storage_wait_ms", fmt.Sprintf("%.3f", float64(storageUs)/1000.0)},
		})

	case "produce_mixed":
		count, _ := strconv.Atoi(rest[0])
		rate, _ := strconv.ParseFloat(rest[1], 64)
		client, _ := river.NewClient(drv, &river.Config{})
		accF, _ := os.Create(filepath.Join(outDir, "accepted.txt"))
		accW := bufio.NewWriter(accF)
		_, _ = client.Insert(ctx, BenchArgs{Key: "wake-0", TaskKind: "notify", EnqMs: time.Now().UnixMilli()}, nil)
		_, _ = accW.WriteString("wake-0\n")
		accW.Flush()
		time.Sleep(150 * time.Millisecond)

		interval := time.Duration(float64(time.Second) / rate)
		t0 := time.Now()
		for i := 0; i < count; i++ {
			target := t0.Add(time.Duration(i) * interval)
			if rem := time.Until(target); rem > time.Millisecond {
				time.Sleep(rem)
			}
			kind := "notify"
			if i%5 == 0 {
				kind = "preview"
			}
			k := fmt.Sprintf("mix-%d", i)
			_, err := client.Insert(ctx, BenchArgs{Key: k, TaskKind: kind, EnqMs: time.Now().UnixMilli()}, nil)
			if err != nil {
				panic(err)
			}
			_, _ = accW.WriteString(k + "\n")
		}
		elapsed := time.Since(t0).Seconds()
		accW.Flush()
		accF.Close()
		writeKV(filepath.Join(outDir, "producer.kv"), [][2]string{
			{"count", strconv.Itoa(count + 1)},
			{"offered_rate", fmt.Sprintf("%.2f", rate)},
			{"achieved_rate", fmt.Sprintf("%.2f", float64(count)/maxF(elapsed, 0.001))},
			{"producer_ms", fmt.Sprintf("%.3f", elapsed*1000.0)},
		})

	case "work_mixed":
		expected, _ := strconv.Atoi(rest[0])
		httpPort, _ := strconv.Atoi(rest[1])
		workerID := "w0"
		if len(rest) >= 4 {
			workerID = rest[3]
		}
		workers := river.NewWorkers()
		compF, _ := os.Create(filepath.Join(outDir, fmt.Sprintf("completions-%s.txt", workerID)))
		latF, _ := os.Create(filepath.Join(outDir, fmt.Sprintf("latencies-%s.txt", workerID)))
		compW := bufio.NewWriter(compF)
		latW := bufio.NewWriter(latF)
		w := &riverWorker{compW: compW, latW: latW, httpPort: httpPort, target: int64(expected), doneCh: make(chan struct{})}
		river.AddWorker(workers, w)

		client, err := river.NewClient(drv, &river.Config{
			Queues:  map[string]river.QueueConfig{river.QueueDefault: {MaxWorkers: 10}},
			Workers: workers,
		})
		if err != nil {
			panic(err)
		}
		t0 := time.Now()
		if err := client.Start(ctx); err != nil {
			panic(err)
		}
		<-w.doneCh
		elapsedUs := time.Since(t0).Microseconds()
		_ = client.Stop(ctx)
		compW.Flush()
		latW.Flush()
		compF.Close()
		latF.Close()
		_ = os.WriteFile(filepath.Join(outDir, "failed.txt"), nil, 0o644)
		_ = os.WriteFile(filepath.Join(outDir, "outstanding.txt"), nil, 0o644)
		writeKV(filepath.Join(outDir, fmt.Sprintf("worker-%s.kv", workerID)), [][2]string{
			{"completed", strconv.FormatInt(w.completed.Load(), 10)},
			{"elapsed_ms", fmt.Sprintf("%.3f", float64(elapsedUs)/1000.0)},
			{"handler_ms", fmt.Sprintf("%.3f", float64(w.handlerUs.Load())/1000.0)},
		})
	default:
		// Transactional rollback / basic fault check
		_ = pgx.Tx(nil)
		panic("unsupported mode for river-postgres: " + mode)
	}
}

func runRiverSqlite(mode, dbPath, outDir string, rest []string) {
	ctx := context.Background()
	db, err := sql.Open("sqlite", dbPath+"?_pragma=journal_mode(WAL)&_pragma=busy_timeout(5000)&_pragma=synchronous(NORMAL)")
	if err != nil {
		panic(err)
	}
	db.SetMaxOpenConns(1)
	defer db.Close()

	drv := riversqlite.New(db)
	migrator, err := rivermigrate.New(drv, nil)
	if err != nil {
		panic(err)
	}
	if _, err := migrator.Migrate(ctx, rivermigrate.DirectionUp, nil); err != nil {
		panic(err)
	}

	switch mode {
	case "enqueue":
		count, _ := strconv.Atoi(rest[0])
		style := rest[1]
		client, err := river.NewClient(drv, &river.Config{})
		if err != nil {
			panic(err)
		}
		accF, _ := os.Create(filepath.Join(outDir, "accepted.txt"))
		accW := bufio.NewWriter(accF)
		t0 := time.Now()
		if style == "single" {
			for i := 0; i < count; i++ {
				k := fmt.Sprintf("job-%d", i)
				if _, err := client.Insert(ctx, BenchArgs{Key: k}, nil); err != nil {
					panic(err)
				}
				_, _ = accW.WriteString(k + "\n")
			}
		} else {
			batch := 500
			for i := 0; i < count; i += batch {
				stop := i + batch
				if stop > count {
					stop = count
				}
				params := make([]river.InsertManyParams, 0, stop-i)
				for j := i; j < stop; j++ {
					k := fmt.Sprintf("job-%d", j)
					params = append(params, river.InsertManyParams{Args: BenchArgs{Key: k}})
					_, _ = accW.WriteString(k + "\n")
				}
				if _, err := client.InsertMany(ctx, params); err != nil {
					panic(err)
				}
			}
		}
		elapsedUs := time.Since(t0).Microseconds()
		accW.Flush()
		accF.Close()
		writeKV(filepath.Join(outDir, "run.kv"), [][2]string{
			{"mode", "enqueue"},
			{"style", style},
			{"count", strconv.Itoa(count)},
			{"elapsed_ms", fmt.Sprintf("%.3f", float64(elapsedUs)/1000.0)},
			{"rate_per_sec", fmt.Sprintf("%.2f", float64(count)*1e6/float64(max64(elapsedUs, 1)))},
		})

	case "drain":
		count, _ := strconv.Atoi(rest[0])
		workers := river.NewWorkers()
		compF, _ := os.Create(filepath.Join(outDir, "completions.txt"))
		compW := bufio.NewWriter(compF)
		w := &riverWorker{compW: compW, target: int64(count), doneCh: make(chan struct{})}
		river.AddWorker(workers, w)

		client, err := river.NewClient(drv, &river.Config{
			Queues:  map[string]river.QueueConfig{river.QueueDefault: {MaxWorkers: 10}},
			Workers: workers,
		})
		if err != nil {
			panic(err)
		}

		accF, _ := os.Create(filepath.Join(outDir, "accepted.txt"))
		accW := bufio.NewWriter(accF)
		tEnq0 := time.Now()
		batch := 500
		for i := 0; i < count; i += batch {
			stop := i + batch
			if stop > count {
				stop = count
			}
			params := make([]river.InsertManyParams, 0, stop-i)
			for j := i; j < stop; j++ {
				k := fmt.Sprintf("job-%d", j)
				params = append(params, river.InsertManyParams{Args: BenchArgs{Key: k}})
				_, _ = accW.WriteString(k + "\n")
			}
			if _, err := client.InsertMany(ctx, params); err != nil {
				panic(err)
			}
		}
		enqUs := time.Since(tEnq0).Microseconds()
		accW.Flush()
		accF.Close()

		t0 := time.Now()
		if err := client.Start(ctx); err != nil {
			panic(err)
		}
		<-w.doneCh
		elapsedUs := time.Since(t0).Microseconds()
		_ = client.Stop(ctx)
		compW.Flush()
		compF.Close()
		_ = os.WriteFile(filepath.Join(outDir, "failed.txt"), nil, 0o644)
		_ = os.WriteFile(filepath.Join(outDir, "outstanding.txt"), nil, 0o644)
		storageUs := max64(elapsedUs-w.handlerUs.Load(), 0)
		writeKV(filepath.Join(outDir, "run.kv"), [][2]string{
			{"mode", "drain"},
			{"count", strconv.Itoa(count)},
			{"completed", strconv.FormatInt(w.completed.Load(), 10)},
			{"enqueue_ms", fmt.Sprintf("%.3f", float64(enqUs)/1000.0)},
			{"elapsed_ms", fmt.Sprintf("%.3f", float64(elapsedUs)/1000.0)},
			{"rate_per_sec", fmt.Sprintf("%.2f", float64(w.completed.Load())*1e6/float64(max64(elapsedUs, 1)))},
			{"handler_ms", fmt.Sprintf("%.3f", float64(w.handlerUs.Load())/1000.0)},
			{"storage_wait_ms", fmt.Sprintf("%.3f", float64(storageUs)/1000.0)},
		})
	default:
		panic("unsupported mode for river-sqlite: " + mode)
	}
}

func redisAddrFromURL(url string) string {
	s := strings.TrimPrefix(url, "redis://")
	if idx := strings.Index(s, "/"); idx >= 0 {
		s = s[:idx]
	}
	return s
}

func runAsynq(mode, redisURL, outDir string, rest []string) {
	addr := redisAddrFromURL(redisURL)
	opt := asynq.RedisClientOpt{Addr: addr}
	client := asynq.NewClient(opt)
	defer client.Close()

	switch mode {
	case "enqueue":
		count, _ := strconv.Atoi(rest[0])
		style := rest[1]
		accF, _ := os.Create(filepath.Join(outDir, "accepted.txt"))
		accW := bufio.NewWriter(accF)
		t0 := time.Now()
		for i := 0; i < count; i++ {
			k := fmt.Sprintf("job-%d", i)
			b, _ := json.Marshal(BenchArgs{Key: k})
			if _, err := client.Enqueue(asynq.NewTask("bench", b)); err != nil {
				panic(err)
			}
			_, _ = accW.WriteString(k + "\n")
		}
		elapsedUs := time.Since(t0).Microseconds()
		accW.Flush()
		accF.Close()
		writeKV(filepath.Join(outDir, "run.kv"), [][2]string{
			{"mode", "enqueue"},
			{"style", style},
			{"count", strconv.Itoa(count)},
			{"elapsed_ms", fmt.Sprintf("%.3f", float64(elapsedUs)/1000.0)},
			{"rate_per_sec", fmt.Sprintf("%.2f", float64(count)*1e6/float64(max64(elapsedUs, 1)))},
		})

	case "drain":
		count, _ := strconv.Atoi(rest[0])
		accF, _ := os.Create(filepath.Join(outDir, "accepted.txt"))
		accW := bufio.NewWriter(accF)
		tEnq0 := time.Now()
		for i := 0; i < count; i++ {
			k := fmt.Sprintf("job-%d", i)
			b, _ := json.Marshal(BenchArgs{Key: k})
			if _, err := client.Enqueue(asynq.NewTask("bench", b)); err != nil {
				panic(err)
			}
			_, _ = accW.WriteString(k + "\n")
		}
		enqUs := time.Since(tEnq0).Microseconds()
		accW.Flush()
		accF.Close()

		compF, _ := os.Create(filepath.Join(outDir, "completions.txt"))
		compW := bufio.NewWriter(compF)
		var mu sync.Mutex
		var completed atomic.Int64
		var handlerUs atomic.Int64
		doneCh := make(chan struct{})
		var once sync.Once

		srv := asynq.NewServer(opt, asynq.Config{
			Concurrency: 10,
			LogLevel:    asynq.ErrorLevel,
		})
		mux := asynq.NewServeMux()
		mux.HandleFunc("bench", func(ctx context.Context, t *asynq.Task) error {
			th0 := time.Now()
			var args BenchArgs
			_ = json.Unmarshal(t.Payload(), &args)
			mu.Lock()
			_, _ = compW.WriteString(args.Key + "\n")
			mu.Unlock()
			handlerUs.Add(time.Since(th0).Microseconds())
			if completed.Add(1) >= int64(count) {
				once.Do(func() { close(doneCh) })
			}
			return nil
		})

		t0 := time.Now()
		if err := srv.Start(mux); err != nil {
			panic(err)
		}
		<-doneCh
		elapsedUs := time.Since(t0).Microseconds()
		srv.Shutdown()
		compW.Flush()
		compF.Close()
		_ = os.WriteFile(filepath.Join(outDir, "failed.txt"), nil, 0o644)
		_ = os.WriteFile(filepath.Join(outDir, "outstanding.txt"), nil, 0o644)
		storageUs := max64(elapsedUs-handlerUs.Load(), 0)
		writeKV(filepath.Join(outDir, "run.kv"), [][2]string{
			{"mode", "drain"},
			{"count", strconv.Itoa(count)},
			{"completed", strconv.FormatInt(completed.Load(), 10)},
			{"enqueue_ms", fmt.Sprintf("%.3f", float64(enqUs)/1000.0)},
			{"elapsed_ms", fmt.Sprintf("%.3f", float64(elapsedUs)/1000.0)},
			{"rate_per_sec", fmt.Sprintf("%.2f", float64(completed.Load())*1e6/float64(max64(elapsedUs, 1)))},
			{"handler_ms", fmt.Sprintf("%.3f", float64(handlerUs.Load())/1000.0)},
			{"storage_wait_ms", fmt.Sprintf("%.3f", float64(storageUs)/1000.0)},
		})

	case "produce_mixed":
		count, _ := strconv.Atoi(rest[0])
		rate, _ := strconv.ParseFloat(rest[1], 64)
		accF, _ := os.Create(filepath.Join(outDir, "accepted.txt"))
		accW := bufio.NewWriter(accF)
		b0, _ := json.Marshal(BenchArgs{Key: "wake-0", TaskKind: "notify", EnqMs: time.Now().UnixMilli()})
		_, _ = client.Enqueue(asynq.NewTask("bench", b0))
		_, _ = accW.WriteString("wake-0\n")
		accW.Flush()
		time.Sleep(150 * time.Millisecond)

		interval := time.Duration(float64(time.Second) / rate)
		t0 := time.Now()
		for i := 0; i < count; i++ {
			target := t0.Add(time.Duration(i) * interval)
			if rem := time.Until(target); rem > time.Millisecond {
				time.Sleep(rem)
			}
			kind := "notify"
			if i%5 == 0 {
				kind = "preview"
			}
			k := fmt.Sprintf("mix-%d", i)
			b, _ := json.Marshal(BenchArgs{Key: k, TaskKind: kind, EnqMs: time.Now().UnixMilli()})
			if _, err := client.Enqueue(asynq.NewTask("bench", b)); err != nil {
				panic(err)
			}
			_, _ = accW.WriteString(k + "\n")
		}
		elapsed := time.Since(t0).Seconds()
		accW.Flush()
		accF.Close()
		writeKV(filepath.Join(outDir, "producer.kv"), [][2]string{
			{"count", strconv.Itoa(count + 1)},
			{"offered_rate", fmt.Sprintf("%.2f", rate)},
			{"achieved_rate", fmt.Sprintf("%.2f", float64(count)/maxF(elapsed, 0.001))},
			{"producer_ms", fmt.Sprintf("%.3f", elapsed*1000.0)},
		})

	case "work_mixed":
		expected, _ := strconv.Atoi(rest[0])
		httpPort, _ := strconv.Atoi(rest[1])
		workerID := "w0"
		if len(rest) >= 4 {
			workerID = rest[3]
		}
		compF, _ := os.Create(filepath.Join(outDir, fmt.Sprintf("completions-%s.txt", workerID)))
		latF, _ := os.Create(filepath.Join(outDir, fmt.Sprintf("latencies-%s.txt", workerID)))
		compW := bufio.NewWriter(compF)
		latW := bufio.NewWriter(latF)
		var mu sync.Mutex
		var completed atomic.Int64
		var handlerUs atomic.Int64
		doneCh := make(chan struct{})
		var once sync.Once

		srv := asynq.NewServer(opt, asynq.Config{
			Concurrency: 10,
			LogLevel:    asynq.ErrorLevel,
		})
		mux := asynq.NewServeMux()
		mux.HandleFunc("bench", func(ctx context.Context, t *asynq.Task) error {
			th0 := time.Now()
			var args BenchArgs
			_ = json.Unmarshal(t.Payload(), &args)
			if args.TaskKind == "notify" {
				httpGet(httpPort, "/notify?ms=2")
			} else if args.TaskKind == "preview" {
				httpGet(httpPort, "/preview?ms=15")
				_ = cpuDigest(args.Key, 50)
			}
			lat := time.Now().UnixMilli() - args.EnqMs
			if lat < 0 {
				lat = 0
			}
			mu.Lock()
			_, _ = compW.WriteString(args.Key + "\n")
			_, _ = fmt.Fprintf(latW, "%s\t%d\n", args.Key, lat)
			mu.Unlock()
			handlerUs.Add(time.Since(th0).Microseconds())
			if completed.Add(1) >= int64(expected) {
				once.Do(func() { close(doneCh) })
			}
			return nil
		})
		t0 := time.Now()
		if err := srv.Start(mux); err != nil {
			panic(err)
		}
		<-doneCh
		elapsedUs := time.Since(t0).Microseconds()
		srv.Shutdown()
		compW.Flush()
		latW.Flush()
		compF.Close()
		latF.Close()
		_ = os.WriteFile(filepath.Join(outDir, "failed.txt"), nil, 0o644)
		_ = os.WriteFile(filepath.Join(outDir, "outstanding.txt"), nil, 0o644)
		writeKV(filepath.Join(outDir, fmt.Sprintf("worker-%s.kv", workerID)), [][2]string{
			{"completed", strconv.FormatInt(completed.Load(), 10)},
			{"elapsed_ms", fmt.Sprintf("%.3f", float64(elapsedUs)/1000.0)},
			{"handler_ms", fmt.Sprintf("%.3f", float64(handlerUs.Load())/1000.0)},
		})
	default:
		panic("unsupported mode for asynq-redis: " + mode)
	}
}

func max64(a, b int64) int64 {
	if a > b {
		return a
	}
	return b
}

func maxF(a, b float64) float64 {
	if a > b {
		return a
	}
	return b
}

func main() {
	if len(os.Args) < 5 {
		fmt.Fprintln(os.Stderr, "usage: go_jobs_runner <river-postgres|river-sqlite|asynq-redis> <mode> <spec> <out_dir> [args...]")
		os.Exit(1)
	}
	sys := os.Args[1]
	mode := os.Args[2]
	spec := os.Args[3]
	outDir := os.Args[4]
	rest := os.Args[5:]

	switch sys {
	case "river-postgres":
		runRiverPostgres(mode, spec, outDir, rest)
	case "river-sqlite":
		runRiverSqlite(mode, spec, outDir, rest)
	case "asynq-redis":
		runAsynq(mode, spec, outDir, rest)
	default:
		fmt.Fprintf(os.Stderr, "unknown system: %s\n", sys)
		os.Exit(1)
	}
}
