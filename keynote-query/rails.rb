# ruby rails.rb DATABASE RUNS
require "bundler/setup"
require "active_record"
require "active_support/core_ext/integer/time"
require_relative "lib_clock"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ARGV.fetch(0))

class Customer < ActiveRecord::Base; end
class Product < ActiveRecord::Base; end

class LineItem < ActiveRecord::Base
  belongs_to :order
  belongs_to :product
end

class Order < ActiveRecord::Base
  belongs_to :customer
  has_many :line_items
end

sqlite = ActiveRecord::Base.connection.select_value("SELECT sqlite_version()")
Clock.measure("rails", sqlite, ARGV.fetch(1).to_i) do
  Order
    .joins(:customer, line_items: :product)
    .where(status: "paid", placed_at: 90.days.ago..)
    .where(customers: { country: "DK" })
    .where(products: { category: "Books" })
    .distinct
    .order(placed_at: :desc)
    .limit(10)
    .map { |order| order.id }
end
