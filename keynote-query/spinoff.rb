# ruby spinoff.rb DATABASE RUNS slide|query, or the same file compiled with Spinel.
require "bundler/setup" unless RUBY_ENGINE == "spinel"
require "spinoff"
require "spinoff/model"
require "spin_span"
require_relative "lib_clock"

# The settings Rails gives every SQLite connection.
DB = Spinoff.sqlite(ARGV.fetch(0), foreign_keys: true, journal_mode: "wal", synchronous: "normal",
  mmap_size: 134_217_728, cache_size: 2000)

class Customer < Spinoff::Model
  table :customers
  def self.db = DB
  column :id, :integer, null: false
  column :country, :string, null: false
end

class Product < Spinoff::Model
  table :products
  def self.db = DB
  column :id, :integer, null: false
  column :category, :string, null: false
end

class LineItem < Spinoff::Model
  table :line_items
  def self.db = DB
  column :id, :integer, null: false
  column :order_id, :integer, null: false
  column :product_id, :integer, null: false
  belongs_to :order
  belongs_to :product
end

class Order < Spinoff::Model
  table :orders
  def self.db = DB
  column :id, :integer, null: false
  column :customer_id, :integer, null: false
  column :status, :string, null: false
  column :placed_at, :datetime, null: false
  belongs_to :customer
  has_many :line_items
end

class Report
  include SpinSpan

  RECENT = Order.from
    .joins(:customer, line_items: :product)
    .where(status: "paid", placed_at: Spinoff::ARG..)
    .where(customers: { country: "DK" })
    .where(products: { category: "Books" })
    .distinct
    .order(placed_at: :desc)
    .limit(10)
    .query

  def slide
    Order
      .joins(:customer, line_items: :product)
      .where(status: "paid", placed_at: about(90).days.ago..)
      .where(customers: { country: "DK" })
      .where(products: { category: "Books" })
      .distinct
      .order(placed_at: :desc)
      .limit(10)
      .all
  end

  def query = RECENT.all(DB, about(90).days.ago)
end

report = Report.new
runs = ARGV.fetch(1).to_i
sqlite = DB.fetch_all("SELECT sqlite_version() AS version")[0]["version"].to_s
where = RUBY_ENGINE == "spinel" ? "native" : "ruby"
if ARGV.fetch(2) == "query"
  Clock.measure("spinoff-query-#{where}", sqlite, runs) { report.query.map { |order| order.id } }
else
  Clock.measure("spinoff-slide-#{where}", sqlite, runs) { report.slide.map { |order| order.id } }
end
