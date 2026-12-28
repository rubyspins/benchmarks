f = "/app/campfire/store/database.rb"
s = File.read(f)
s.sub!("    WRITES = Mutex.new\n", <<~R) or abort "lock"
  require "/app/writer_lock"
  WRITES = ENV["PROTO_LOCK"] ? WriterLock.new("\#{ENV.fetch("DATABASE_PATH")}-writer") : Mutex.new
  def checkpoint
    return unless ENV["PROTO_CHECKPOINT"]
    _, frames, = db.connection_values("PRAGMA wal_checkpoint(PASSIVE)")
    return if frames.to_i < 8192
    WRITES.lock
    begin
      db.connection_values("PRAGMA wal_checkpoint(RESTART)")
    ensure
      WRITES.unlock
    end
  end
R
s.sub!("write_lock: WRITES)", 'write_lock: WRITES).tap { |d| d.run("PRAGMA wal_autocheckpoint = 0") if ENV["PROTO_CHECKPOINT"] }') or abort "open"
s.gsub!(/db\.connection_values\((".*?")\)/) { "db.fetch_all(#{Regexp.last_match(1)}).first.values" }
File.write(f, s)
f = "/app/bin/campfire.rb"
s = File.read(f)
s.sub!("server.run", "server.every(0.25) { Campfire::Store.checkpoint } if ENV[\"PROTO_CHECKPOINT\"]\nserver.run") or abort "server"
File.write(f, s)
system("ruby -c /app/campfire/store/database.rb /app/bin/campfire.rb", exception: true)
