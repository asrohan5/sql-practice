--- Week 1 Day 2: Aggregation, GROUP BY, HAVING and conditional aggregation

/*
1. Count orders for each combination of channel and status. Sort by channel, then by the count descending.
*/
SELECT channel, status, COUNT(*) AS n_orders
FROM orders
GROUP BY channel, status
ORDER BY channel, n_orders DESC, status;


/*
2. Monthly number of orders during 2025, as year_month (YYYY-MM) and n_orders, in calendar order.
*/
SELECT strftime('%Y-%m', order_date) AS year_month, 
COUNT(*) AS n_orders
FROM orders
WHERE order_date >= '2025-01-01' AND order_date < '2026-01-01'
GROUP BY year_month
ORDER BY year_month;


/*
3. Top 10 product_ids by total units sold across all order lines. Break ties by the smaller product_id.
*/
SELECT product_id, SUM(quantity) AS units_sold
FROM order_items
GROUP BY product_id
ORDER BY units_sold DESC, product_id
LIMIT 10;


/*
4. In one row, show the average discount_pct two ways: (a) as AVG ignores NULLs, (b) treating a missing discount as 0. Explain which one a finance team would expect.
*/
SELECT AVG(discount_pct) AS avg_ignoring_null,
AVG(COALESCE(discount_pct, 0)) AS avg_null_as_zero
FROM order_items;


/*
5. Which product categories have at least 6 products and an average unit price above 1000? Return category, product count and average price rounded to 2 decimals.
*/
SELECT category,
COUNT(*) AS n_products,
ROUND(AVG(unit_price), 2) AS avg_price
FROM products
GROUP BY category
HAVING COUNT(*) >= 6 AND AVG(unit_price) > 1000
ORDER BY avg_price DESC;


/*
6. One row per channel with columns delivered, cancelled, returned and cancel_rate_pct (cancelled as a percentage of all orders in that channel, 1 decimal). Use conditional aggregation.
*/
SELECT channel,
SUM(CASE WHEN status = 'delivered' THEN 1 ELSE 0 END) AS delivered,
SUM(CASE WHEN status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled,
SUM(CASE WHEN status = 'returned' THEN 1 ELSE 0 END) AS returned,
ROUND(100.0 * SUM(CASE WHEN status = 'cancelled' THEN 1 ELSE 0 END) / COUNT(*), 1) AS cancel_rate_pct
FROM orders