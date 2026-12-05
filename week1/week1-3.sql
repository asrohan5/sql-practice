--- Week 1 Day 3 - Joins, anti-joins, self joins and fan-out


/*
1. Revenue by product category for delivered orders only. Line revenue = quantity * unit_price * (1 - discount_pct/100), treating a NULL discount as 0. Return category and revenue rounded to 2 decimals, highest first.
*/
SELECT p.category, 
ROUND(SUM(oi.quantity*p.unit_price* (1- COALESCE(oi.discount_pct,0)/100.0)), 2) AS revenue
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
WHERE o.status = 'delivered'
GROUP BY p.category
ORDER BY revenue DESC;


/*
2. Find customers who have never placed an order, using a LEFT JOIN anti-join. Return the count, then (separately) the first 5 customer_ids.
*/
SELECT COUNT(*) AS customers_never_ordered
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;


/*
Customers who have not referred anyone. Write it with NOT EXISTS. Then write the NOT IN version against referred_by and state what it returns and why.
*/
SELECT COUNT(*) AS never_referred_anyone
FROM customers c
WHERE NOT EXISTS (
    SELECT 1
    FROM customers c2
    WHERE c2.referred_by = c.customer_id
);



/*
4. Self join: top 5 referrers by the number of customers they referred. Return the referrer's customer_id, name and referral count; break ties by customer_id.
*/
SELECT r.customer_id, r.name, COUNT(*) AS n_referred
FROM customers c
JOIN customers r ON c.referred_by = r.customer_id
GROUP BY r.customer_id, r.name
ORDER BY n_referred DESC, r.customer_id 
LIMIT 5;



/*
5. List products that have never appeared on any order line (anti-join). Return product_id, product_name, category.
*/
SELECT p.product_id, p.product_name, p.category
FROM products p
LEFT JOIN order_items oi ON p.product_id = oi.product_id
WHERE oi.product_id IS NULL
ORDER BY p.product_id;


/*
6. Per customer who has at least one order: customer_id, number of orders, number of returned item lines. A naive join of customers to orders to returns inflates the order count. Produce the correct result and show the top 5 customers by returned item lines (ties by customer_id).
*/
WITH ord AS (
  SELECT customer_id, COUNT(*) AS n_orders
  FROM orders
  GROUP BY customer_id
),
ret AS (
  SELECT o.customer_id, COUNT(*) AS n_returned_lines
  FROM returns r
  JOIN orders o ON o.order_id = r.order_id
  GROUP BY o.customer_id
)
SELECT ord.customer_id, ord.n_orders, COALESCE(ret.n_returned_lines, 0) AS n_returned_lines
FROM ord
LEFT JOIN ret ON ret.customer_id = ord.customer_id
ORDER BY n_returned_lines DESC, ord.customer_id
LIMIT 5;




/*
Problem 3.7 (Hard). Return rate by category: returned item lines divided by item lines sold (all statuses), as a percentage with 2 decimals. The returns table joins to order_items on BOTH order_id and product_id.
*/
SELECT p.category,
       COUNT(*) AS lines_sold,
       COUNT(r.order_id) AS lines_returned,
       ROUND(100.0 * COUNT(r.order_id) / COUNT(*), 2) AS return_rate_pct
FROM order_items oi
JOIN products p ON p.product_id = oi.product_id
LEFT JOIN returns r ON r.order_id = oi.order_id AND r.product_id = oi.product_id
GROUP BY p.category
ORDER BY return_rate_pct DESC;
