--- WEEK 1 - DAY 1 - Selecting, filtering, NULLs, CASE and dates

/*
1. List customer_id, name and city for customers in Bengaluru who signed up after 30 June 2024, newest signup first.
*/
SELECT customer_id, name, city
FROM customers
WHERE city = 'Bengaluru' AND signup_date > '2024-06-30'
ORDER BY signup_date DESC, customer_id;


/*
2.  How many customers have no city recorded? Then explain, in one sentence, why WHERE city = NULL would return zero rows.
*/
SELECT COUNT(*) AS customers_without_city
FROM customers
WHERE city IS NULL;


/*
3. Show the 5 most expensive products priced from 500 to 2000 inclusive in the Electronics or Home categories.
*/
SELECT product_id, product_name, category, unit_price
FROM products
WHERE unit_price BETWEEN 500 AND 2000
    AND category IN ('Electronics', 'Home')
ORDER BY unit_price DESC, product_id
LIMIT 5;


/*
4. Label every product Budget (price under 500), Mid (500 to 1999) or Premium (2000 and above). Return product_id, category, unit_price and the label as tier.
*/
SELECT product_id, category, unit_price,
CASE
    WHEN unit_price < 500 THEN 'Budget'
    WHEN unit_price < 2000 THEN 'Mid'
    ELSE 'Premium'
END AS tier
FROM products
ORDER BY product_id;


/*
5. How many distinct cities appear in customers (ignoring NULL)? Then count how many distinct (city, segment) combinations exist among customers with a non-null city.
*/
SELECT COUNT(DISTINCT city) AS distinct_cities,
(SELECT COUNT(*) FROM (SELECT DISTINCT city, segment FROM customers WHERE city IS NOT NULL)) AS city_segment_combo
FROM customers;

/*
6. Using only date arithmetic (no hard-coded cut-off date), count delivered orders placed in the 90 days up to and including 2025-12-31
*/
SELECT COUNT(*) AS delivered_orders_last_90_days
FROM orders
WHERE status='delivered'
AND order_date >= date('2025-12-31', '-90 days')
AND order_date <= '2025-12-31';
