--- Week 1 Day 5: Window functions part one: ranking, top-N per group and running totals


/*
1. Rank customers by delivered revenue (2 decimals). Show rank_no_gaps = DENSE_RANK, rank_with_gaps = RANK and row_num = ROW_NUMBER side by side for the top 10 by revenue, and state when the three differ.
*/
WITH cr AS (
  SELECT o.customer_id,
         ROUND(SUM(oi.quantity * p.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0)), 2) AS revenue
  FROM orders o
  JOIN order_items oi ON oi.order_id = o.order_id
  JOIN products p     ON p.product_id = oi.product_id
  WHERE o.status = 'delivered'
  GROUP BY o.customer_id
)
SELECT customer_id, revenue,
       DENSE_RANK() OVER (ORDER BY revenue DESC) AS rank_no_gaps,
       RANK()       OVER (ORDER BY revenue DESC) AS rank_with_gaps,
       ROW_NUMBER() OVER (ORDER BY revenue DESC, customer_id) AS row_num
FROM cr
ORDER BY revenue DESC, customer_id
LIMIT 10;



/*
2. Top 3 products by delivered revenue inside each category. Return category, product_id, revenue (2 decimals) and the rank within the category.
*/
WITH pr AS (
  SELECT p.category, p.product_id,
         ROUND(SUM(oi.quantity * p.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0)), 2) AS revenue
  FROM orders o
  JOIN order_items oi ON oi.order_id = o.order_id
  JOIN products p     ON p.product_id = oi.product_id
  WHERE o.status = 'delivered'
  GROUP BY p.category, p.product_id
),
ranked AS (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY category ORDER BY revenue DESC, product_id) AS rn
  FROM pr
)
SELECT category, product_id, revenue, rn AS rank_in_category
FROM ranked
WHERE rn <= 3
ORDER BY category, rn;



/*
3. For each customer, the most recent delivered order: customer_id, order_id, order_date. Return the count of rows and show the 5 with the latest dates (ties by customer_id).
*/
WITH ranked AS (
  SELECT customer_id, order_id, order_date,
         ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_date DESC, order_id DESC) AS rn
  FROM orders
  WHERE status = 'delivered'
)
SELECT customer_id, order_id, order_date
FROM ranked
WHERE rn = 1
ORDER BY order_date DESC, customer_id
LIMIT 5;



/*
4. Running total of delivered revenue by month for 2025. Return year_month, monthly revenue and cumulative revenue (both 2 decimals).
*/
WITH m AS (
  SELECT strftime('%Y-%m', o.order_date) AS year_month,
         SUM(oi.quantity * p.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0)) AS revenue
  FROM orders o
  JOIN order_items oi ON oi.order_id = o.order_id
  JOIN products p     ON p.product_id = oi.product_id
  WHERE o.status = 'delivered'
    AND o.order_date >= '2025-01-01' AND o.order_date < '2026-01-01'
  GROUP BY year_month
)
SELECT year_month,
       ROUND(revenue, 2) AS revenue,
       ROUND(SUM(revenue) OVER (ORDER BY year_month), 2) AS cumulative_revenue
FROM m
ORDER BY year_month;



/*
5. Each category's share of total delivered revenue, as a percentage with 1 decimal, using SUM() OVER ().
*/
WITH c AS (
  SELECT p.category,
         SUM(oi.quantity * p.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0)) AS revenue
  FROM orders o
  JOIN order_items oi ON oi.order_id = o.order_id
  JOIN products p     ON p.product_id = oi.product_id
  WHERE o.status = 'delivered'
  GROUP BY p.category
)
SELECT category,
       ROUND(revenue, 2) AS revenue,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 1) AS share_pct
FROM c
ORDER BY share_pct DESC;



/*
6. The second most expensive product price in each category, handling ties correctly (two products with the same top price count as rank 1 together). Return category, product_id, unit_price.
*/
WITH r AS (
  SELECT category, product_id, unit_price,
         DENSE_RANK() OVER (PARTITION BY category ORDER BY unit_price DESC) AS dr
  FROM products
)
SELECT category, product_id, unit_price
FROM r
WHERE dr = 2
ORDER BY category, product_id;















*/