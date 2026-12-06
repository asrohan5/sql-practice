--- DAY 1: Understnading the data and building a clean layer

/*
1. Profile the raw table in one row: total rows, distinct invoices, distinct customers (ignoring NULL), the number of rows with no CustomerID, and that number as a percentage of all rows (1 decimal).
*/

SELECT COUNT(*) AS total_rows,
    COUNT(DISTINCT InvoiceNo) AS distinct_invoices,
    COUNT(DISTINCT customerID) AS disctinct_customers,
    SUM(CASE WHEN CustomerID is NULL THEN 1 ELSE 0 END) AS rows_without_customer,
    ROUND(100.0 * SUM(CASE WHEN CustomerID IS NULL THEN 1 ELSE 0 END)/COUNT(*), 1) AS pct_without_customer
FROM transactions;


/*
2. In one row, count the NULLs in Description and in CustomerID, and count rows where UnitPrice is zero or negative and rows where Quantity is zero or negative.
*/
SELECT
    SUM(CASE WHEN Description IS NULL THEN 1 ELSE 0 END) AS null_description,
    SUM(CASE WHEN CustomerID IS NULL THEN 1 ELSE 0 END) AS null_customer,
    SUM(CASE WHEN UnitPrice <=0 THEN 1 ELSE 0 END) AS price_zero_or_negative
    SUM(CASE WHEN Quantity <=0 THEN 1 ELSE 0 END) AS quantity_zero_or_negative
FROM transactions;


/*
3. How many rows are surplus copies of another row that is identical in every column? (If a row appears 3 times, that is 2 surplus copies.) Then also report how many distinct row patterns are duplicated at all.
*/
SELECT (SELECT COUNT(*) FROM transactions) - (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM transactions)) AS surplus_copies,
    (SELECT COUNT(*) FROM (SELECT 1 FROM transactions GROUP BY InvoiceNo, StockCode, Description, Quantity, InvoiceDate, UnitPrice, CustomerID, Country HAVING COUNT(*) > 1)) AS duplicated_patterns
FROM transactions;

/*
4. Cancellations are invoices whose number starts with the letter C. Report in one row: the number of distinct invoices, how many of them are cancellations, the cancellation share of invoices (2 decimals), and the total value of the cancelled lines as a positive number (2 decimals).
*/
SELECT COUNT(DISTINCT InvoiceNo) AS invoices,
    COUNT(DISTINCT CASE WHEN InvoiceNo LIKE 'C%' THEN InvoiceNo END) AS cancelled_invoices,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN InvoiceNo LIKE 'C%' THEN InvoiceNo END) / COUNT(DISTINCT InvoiceNo), 2) AS cancelled_pct,
    ROUND(-SUM(CASE WHEN InvoiceNo LIKE 'C%' THEN Quantity * UnitPrice END), 2) AS cancelled_value
FROM transactions;

/*
5. Some StockCode values are not products (postage, manual entries, bank charges, discounts). A genuine product code starts with five digits. List every StockCode that does NOT start with five digits, with its row count and total line value (Quantity * UnitPrice, 2 decimals), highest row count first.
*/

SELECT StockCode,
    COUNT(*) AS n_rows,
    ROUND(SUM(Quantity * UnitPrice), 2) AS total_value
FROM transactions
WHERE StockCode NOT GLOB '[0-9][0-9][0-9][0-9][0-9]*'
GROUP BY StockCode
ORDER BY n_rows DESC, StockCode;


/*
6.InvoiceDate is text in the form M/D/YYYY H:MM, so sorting it as text is wrong. Create a view named tx on top of transactions that keeps all original columns and adds: invoice_date (ISO text YYYY-MM-DD), line_amount (Quantity * UnitPrice) and is_cancel (1 if InvoiceNo starts with C, otherwise 0). Then show the first day, last day and number of distinct trading days.
*/

CREATE VIEW txx AS
WITH p1 AS (
    SELECT t.*, 
        substr(InvoiceDate, 1, instr(InvoiceDate, ' ') -1) AS d
    FROM transactions t
),
p2 AS (
    SELECT *, substr(d, 1, instr(d, '/') -1) AS m,
        substr(d, instr(d, '/') +1) AS rest
    FROM p1
),
p3 AS (
    SELECT *, substr(rest, 1, instr(rest, '/') -1) AS dd,
        substr(rest, instr(rest, '/') + 1) AS yy
    FROM p2
)
SELECT InvoiceNo, StockCode, Description, Quantity, UnitPrice, CustomerID, Country,
    printf('%04d-%02d-%02d', CAST(yy AS INTEGER), CAST(m AS INTEGER), CAST(dd AS INTEGER)) AS invoice_date,
    Quantity * UnitPrice AS line_amount,
    CASE WHEN InvoiceNo LIKE 'C%' THEN 1 ELSE 0 END AS is_cancel
FROM p3;



/*
7. Cleaning waterfall. In one row show how many rows survive after each rule is applied cumulatively: raw rows; rows with a CustomerID; of those, rows with a product StockCode (five leading digits); of those, rows with UnitPrice above zero; and finally the number of distinct rows after removing exact duplicates.
*/
SELECT (SELECT COUNT(*) FROM txx) AS raw_rows,
    (SELECT COUNT(*) FROM txx WHERE CustomerID IS NOT NULL) AS has_customer,
    (SELECT COUNT(*) FROM txx WHERE CustomerID IS NOT NULL AND StockCode GLOB '[0-9][0-9][0-9][0-9][0-9]*') AS product_lines,
    (SELECT COUNT(*) FROM txx WHERE CustomerID IS NOT NULL AND StockCode GLOB '[0-9][0-9][0-9][0-9][0-9]*' AND UnitPrice > 0) AS positive_price,
    (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM txx WHERE CustomerID IS NOT NULL AND StockCode GLOB '[0-9][0-9][0-9][0-9][0-9]*' AND UnitPrice > 0)) AS after_dedup;


/*
8. Create a view tx_clean containing the modelling base: only rows with a CustomerID, a product StockCode (five leading digits) and UnitPrice above zero, with exact duplicate rows removed. Then, from tx_clean, report in one row: sales value (non-cancelled lines with positive quantity), cancelled value as a positive number, net value, and cancelled value as a percentage of sales value (2 decimals).
*/

CREATE VIEW tx_clean AS
SELECT DISTINCT * 
FROM txx
WHERE CustomerID IS NOT NULL
    AND StockCode GLOB '[0-9][0-9][0-9][0-9][0-9]*'
    AND UnitPrice > 0;

SELECT (ROUND(SUM(CASE WHEN is_cancel = 0 AND Quantity > 0 THEN line_amount END), 2)) AS sales_value,
    (ROUND(-SUM(CASE WHEN is_cancel = 1 THEN line_amount END), 2)) AS cancelled_value,
    (ROUND(SUM(CASE WHEN is_cancel = 0 AND Quantity > 0 THEN line_amount END) + -SUM(CASE WHEN is_cancel = 1 THEN line_amount END), 2)) AS net_value,
    (ROUND(100.0 * -SUM(CASE WHEN is_cancel = 1 THEN line_amount END) / SUM(CASE WHEN is_cancel = 0 AND Quantity > 0 THEN line_amount END), 2)) AS cancelled_pct_of_sales
FROM tx_clean;