SELECT DISTINCT orders.* FROM orders
INNER JOIN customers ON customers.id = orders.customer_id
INNER JOIN line_items ON line_items.order_id = orders.id
INNER JOIN products ON products.id = line_items.product_id
WHERE orders.status = 'paid' AND orders.placed_at >= ?1
  AND customers.country = 'DK' AND products.category = 'Books'
ORDER BY orders.placed_at DESC LIMIT 10
