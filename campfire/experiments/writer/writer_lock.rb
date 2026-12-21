# Prototype: one writer at a time across processes, and checkpoints outside requests.
class WriterLock
  def initialize(path)
    @path = path
    @mutex = Mutex.new
    @pid = 0
  end

  def lock
    @mutex.lock
    if @pid != Process.pid # an flock belongs to the open file, which a fork would share
      @file = File.open(@path, File::RDWR | File::CREAT, 0o666)
      @pid = Process.pid
    end
    @file.flock(File::LOCK_EX)
  end

  def unlock
    @file.flock(File::LOCK_UN)
    @mutex.unlock
  end
end
