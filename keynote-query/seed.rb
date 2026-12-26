# Writes a shop's database: ruby seed.rb PATH local|world. The same rows every time; dates count back from now.
#   local: half the customers are Danish and a third of the products are books, so ten orders are found quickly.
#   world: one customer in ten and one product in ten, so SQLite looks through hundreds of orders for them.
require "sqlite3"

CUSTOMERS = 10_000
PRODUCTS = 1_000
ORDERS = 100_000
SHOPS = {
  "local" => [%w[DK DK DK SE NO DE], %w[Books Music Games]],
  "world" => [%w[DK SE NO FI DE FR ES IT PL JP], %w[Books Music Games Garden Kitchen Sports Toys Clothes Tools Health]]
}.freeze
STATUSES = %w[paid paid paid paid paid paid paid pending cancelled refunded].freeze
YEAR = 365 * 86_400

path = ARGV.fetch(0)
countries, categories = SHOPS.fetch(ARGV.fetch(1))
%W[#{path} #{path}-wal #{path}-shm].each { |file| File.delete(file) if File.exist?(file) }
random = Random.new(20_261_226)
now = Time.now.to_i
db = SQLite3::Database.new(path)
db.execute_batch(<<~SQL)
  CREATE TABLE customers (id INTEGER PRIMARY KEY, country TEXT NOT NULL);
  CREATE TABLE products (id INTEGER PRIMARY KEY, category TEXT NOT NULL);
  CREATE TABLE orders (id INTEGER PRIMARY KEY, customer_id INTEGER NOT NULL REFERENCES customers,
    status TEXT NOT NULL, placed_at TEXT NOT NULL);
  CREATE TABLE line_items (id INTEGER PRIMARY KEY, order_id INTEGER NOT NULL REFERENCES orders,
    product_id INTEGER NOT NULL REFERENCES products);
SQL
lines = 0
db.transaction do
  customer = db.prepare("INSERT INTO customers (country) VALUES (?)")
  CUSTOMERS.times { customer.execute(countries.sample(random: random)) }
  product = db.prepare("INSERT INTO products (category) VALUES (?)")
  PRODUCTS.times { product.execute(categories.sample(random: random)) }
  order = db.prepare("INSERT INTO orders (customer_id, status, placed_at) VALUES (?, ?, ?)")
  line = db.prepare("INSERT INTO line_items (order_id, product_id) VALUES (?, ?)")
  1.upto(ORDERS) do |id|
    placed_at = Time.at(now - random.rand(YEAR), random.rand(1_000_000)).utc.strftime("%Y-%m-%d %H:%M:%S.%6N")
    order.execute(random.rand(1..CUSTOMERS), STATUSES.sample(random: random), placed_at)
    random.rand(1..5).times do
      line.execute(id, random.rand(1..PRODUCTS))
      lines += 1
    end
  end
  [customer, product, order, line].each(&:close)
end
db.execute_batch(<<~SQL)
  CREATE INDEX orders_status_placed_at ON orders (status, placed_at);
  CREATE INDEX orders_customer_id ON orders (customer_id);
  CREATE INDEX line_items_order_id ON line_items (order_id);
  CREATE INDEX line_items_product_id ON line_items (product_id);
SQL
db.close
puts "#{path}: #{CUSTOMERS} customers, #{PRODUCTS} products, #{ORDERS} orders, #{lines} line items"
