# The sqlite3 gem alone, with no objects: ruby raw.rb DATABASE RUNS execute|prepared
require "bundler/setup"
require "sqlite3"
require_relative "lib_clock"

SQL = File.read(File.join(__dir__, "query.sql"))

db = SQLite3::Database.new(ARGV.fetch(0))
db.execute_batch(File.read(File.join(__dir__, "pragmas.sql")))
runs = ARGV.fetch(1).to_i
sqlite = db.get_first_value("SELECT sqlite_version()")
since = -> { (Time.now - (90 * 86_400)).utc.strftime("%Y-%m-%d %H:%M:%S.%6N") }
if ARGV.fetch(2) == "prepared"
  statement = db.prepare(SQL)
  Clock.measure("raw-prepared", sqlite, runs) { statement.execute(since.call).map { |row| row[0] } }
  statement.close
else
  Clock.measure("raw-execute", sqlite, runs) { db.execute(SQL, [since.call]).map { |row| row[0] } }
end
