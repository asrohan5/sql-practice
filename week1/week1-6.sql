--- Week 1 Day 6: Window functions part two: LAG, moving averages, NTILE, cohorts and streaks


/*
1. Month-over-month growth in delivered revenue for 2025. Return year_month, revenue, previous month revenue and mom_growth_pct (1 decimal; NULL for the first month).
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
       ROUND(LAG(revenue) OVER (ORDER BY year_month), 2) AS prev_revenue,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY year_month))
             / LAG(revenue) OVER (ORDER BY year_month), 1) AS mom_growth_pct
FROM m
ORDER BY year_month;



/*
2. Average gap in days between consecutive delivered orders per customer, for customers with at least 4 delivered orders. Show the 5 customers with the LARGEST average gap (1 decimal; ties by customer_id). Then separately state how many customers qualify.
*/
WITH g AS (
  SELECT customer_id,
         julianday(order_date) - julianday(LAG(order_date) OVER (PARTITION BY customer_id ORDER BY order_date, order_id)) AS gap_days
  FROM orders
  WHERE status = 'delivered'
),
agg AS (
  SELECT customer_id, COUNT(*) + 1 AS n_orders, AVG(gap_days) AS avg_gap
  FROM g
  WHERE gap_days IS NOT NULL
  GROUP BY customer_id
  HAVING COUNT(*) + 1 >= 4
)
SELECT customer_id, n_orders, ROUND(avg_gap, 1) AS avg_gap_days
FROM agg
ORDER BY avg_gap DESC, customer_id
LIMIT 5;



/*
3. 3-month moving average of monthly delivered revenue for the whole data period. Return year_month, revenue and ma3 (both 2 decimals) for the last 6 months in the data.
*/

WITH m AS (
  SELECT strftime('%Y-%m', o.order_date) AS year_month,
         SUM(oi.quantity * p.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0)) AS revenue
  FROM orders o
  JOIN order_items oi ON oi.order_id = o.order_id
  JOIN products p     ON p.product_id = oi.product_id
  WHERE o.status = 'delivered'
  GROUP BY year_month
),
w AS (
  SELECT year_month, revenue,
         AVG(revenue) OVER (ORDER BY year_month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS ma3
  FROM m
)
SELECT year_month, ROUND(revenue, 2) AS revenue, ROUND(ma3, 2) AS ma3
FROM w
ORDER BY year_month DESC
LIMIT 6;



/*
4. Split customers with delivered revenue into 4 equal-sized quartiles (NTILE) and show the customer count and average revenue (2 decimals) per quartile, where quartile 1 is the highest-revenue group.
*/
WITH cr AS (
  SELECT o.customer_id,
         SUM(oi.quantity * p.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0)) AS revenue
  FROM orders o
  JOIN order_items oi ON oi.order_id = o.order_id
  JOIN products p     ON p.product_id = oi.product_id
  WHERE o.status = 'delivered'
  GROUP BY o.customer_id
),
q AS (
  SELECT customer_id, revenue, NTILE(4) OVER (ORDER BY revenue DESC) AS quartile
  FROM cr
)
SELECT quartile, COUNT(*) AS n_customers, ROUND(AVG(revenue), 2) AS avg_revenue
FROM q
GROUP BY quartile
ORDER BY quartile;



/*
5. Cohort retention. Define a customer's cohort as the month of their first delivered order. For cohorts 2025-01 to 2025-06, show cohort_month, cohort_size and the number of cohort customers who ordered (delivered) again exactly 1, 2 and 3 months after their cohort month (columns m1, m2, m3).
*/
WITH d AS (
  SELECT DISTINCT customer_id, strftime('%Y-%m', order_date) AS ym
  FROM orders
  WHERE status = 'delivered'
),
first_m AS (
  SELECT customer_id, MIN(ym) AS cohort
  FROM d
  GROUP BY customer_id
),
act AS (
  SELECT f.cohort, f.customer_id,
         (CAST(substr(d.ym, 1, 4) AS INTEGER) * 12 + CAST(substr(d.ym, 6, 2) AS INTEGER))
       - (CAST(substr(f.cohort, 1, 4) AS INTEGER) * 12 + CAST(substr(f.cohort, 6, 2) AS INTEGER)) AS month_idx
  FROM first_m f
  JOIN d ON d.customer_id = f.customer_id
)
SELECT cohort AS cohort_month,
       COUNT(DISTINCT CASE WHEN month_idx = 0 THEN customer_id END) AS cohort_size,
       COUNT(DISTINCT CASE WHEN month_idx = 1 THEN customer_id END) AS m1,
       COUNT(DISTINCT CASE WHEN month_idx = 2 THEN customer_id END) AS m2,
       COUNT(DISTINCT CASE WHEN month_idx = 3 THEN customer_id END) AS m3
FROM act
WHERE cohort BETWEEN '2025-01' AND '2025-06'
GROUP BY cohort
ORDER BY cohort;



/*
6. Churn-risk list. As of 2025-12-31, find customers with at least 3 delivered orders whose most recent delivered order was more than 90 days ago. Return the count, and the 5 with the largest number of delivered orders (ties by customer_id).
*/

WITH s AS (
  SELECT customer_id, COUNT(*) AS n_orders, MAX(order_date) AS last_order
  FROM orders
  WHERE status = 'delivered'
  GROUP BY customer_id
)
SELECT customer_id, n_orders, last_order,
       CAST(julianday('2025-12-31') - julianday(last_order) AS INTEGER) AS days_since_last
FROM s
WHERE n_orders >= 3
  AND julianday('2025-12-31') - julianday(last_order) > 90
ORDER BY n_orders DESC, customer_id
LIMIT 5;
