--- Week 1 Day 4: Subqueries, CTEs and recursive CTEs


/*
1. Products priced above the average product price (scalar subquery). Return product_id, category, unit_price, highest first, top 8.
*/
SELECT product_id, category, unit_price
FROM products
WHERE unit_price > (SELECT AVG(unit_price) FROM products)
ORDER BY unit_price DESC, product_id
LIMIT 8;


/*
2. Using a CTE, find customers whose total delivered revenue is above the average delivered revenue per customer (average taken over customers who have at least one delivered order). Return the count of such customers.
*/
WITH cust_rev AS (
  SELECT o.customer_id,
         SUM(oi.quantity * p.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0)) AS revenue
  FROM orders o
  JOIN order_items oi ON oi.order_id = o.order_id
  JOIN products p     ON p.product_id = oi.product_id
  WHERE o.status = 'delivered'
  GROUP BY o.customer_id
)
SELECT COUNT(*) AS above_average_customers
FROM cust_rev
WHERE revenue > (SELECT AVG(revenue) FROM cust_rev);



/*
3. Orders that contain more item lines than the average number of item lines per order. Return the count of such orders and the average you compared against (2 decimals).
*/
WITH lines AS (
  SELECT order_id, COUNT(*) AS n_lines
  FROM order_items
  GROUP BY order_id
)
SELECT COUNT(*) AS orders_above_avg,
       ROUND((SELECT AVG(n_lines) FROM lines), 2) AS avg_lines
FROM lines
WHERE n_lines > (SELECT AVG(n_lines) FROM lines);



/*
4. Customers who placed at least one order in 2024 AND at least one in 2025. Solve with EXISTS. Return the count.
*/
SELECT COUNT(*) AS customers_both_years
FROM customers c
WHERE EXISTS (SELECT 1 FROM orders o
              WHERE o.customer_id = c.customer_id
                AND o.order_date >= '2024-01-01' AND o.order_date < '2025-01-01')
  AND EXISTS (SELECT 1 FROM orders o
              WHERE o.customer_id = c.customer_id
                AND o.order_date >= '2025-01-01' AND o.order_date < '2026-01-01');



/*
5. Customers whose first order ever (earliest date; tie broken by lowest order_id) was placed via the app channel. Use a correlated subquery. Return the count.
*/
SELECT COUNT(*) AS first_order_via_app
FROM orders o
WHERE o.channel = 'app'
  AND o.order_id = (
    SELECT o2.order_id
    FROM orders o2
    WHERE o2.customer_id = o.customer_id
    ORDER BY o2.order_date, o2.order_id
    LIMIT 1
  );



/*
6. RFM base table. As of 2025-12-31, for every customer with at least one delivered order return recency_days (days since last delivered order), frequency (delivered orders) and monetary (delivered revenue, 2 decimals). Return the 5 customers with the highest monetary value.
*/

WITH d AS (
  SELECT o.customer_id,
         MAX(o.order_date) AS last_order,
         COUNT(DISTINCT o.order_id) AS frequency,
         SUM(oi.quantity * p.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0)) AS monetary
  FROM orders o
  JOIN order_items oi ON oi.order_id = o.order_id
  JOIN products p     ON p.product_id = oi.product_id
  WHERE o.status = 'delivered'
  GROUP BY o.customer_id
)
SELECT customer_id,
       CAST(julianday('2025-12-31') - julianday(last_order) AS INTEGER) AS recency_days,
       frequency,
       ROUND(monetary, 2) AS monetary
FROM d
ORDER BY monetary DESC
LIMIT 5;
