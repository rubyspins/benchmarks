# What every Ruby program here does around its query: warm up, time the runs, print one line.
module Clock
  WARMUP = 500

  def self.now(id) = Process.clock_gettime(id)

  # Yields once per run; the block returns the orders' ids.
  def self.measure(name, sqlite, runs)
    ids = []
    WARMUP.times { ids = yield }
    wall = now(Process::CLOCK_MONOTONIC)
    cpu = now(Process::CLOCK_PROCESS_CPUTIME_ID)
    runs.times { ids = yield }
    cpu = now(Process::CLOCK_PROCESS_CPUTIME_ID) - cpu
    wall = now(Process::CLOCK_MONOTONIC) - wall
    puts [name, sqlite, wall.round(4), cpu.round(4), ids.join(",")].join("\t")
  end
end
