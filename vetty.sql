Assumption Made: Because some rows were missing data or had strange formatting, I excluded those unclear rows from the analysis (e.g., the row missing buyer_id and the row missing purchase_time).

1. Purchases Per Month (Excluding Refunds)

Goal: Count how many purchases were made in each month, only counting transactions that were not refunded.

SQL

SELECT
    -- Show the year and month of the purchase
    STRFTIME('%Y-%m', purchase_time) AS month_year,
    COUNT(item_id) AS purchase_count
FROM
    transactions
WHERE
    -- Only include transactions where the refund column is empty (not refunded)
    refund_item IS NULL
GROUP BY
    month_year
ORDER BY
    month_year;
Result (Based on snapshot): One purchase each in September 2019, April 2020, and October 2020.

2. Stores with at Least 5 Orders in October 2020

Goal: Find how many different stores had 5 or more orders in October 2020.

SQL

SELECT
    COUNT(DISTINCT store_id) AS stores_with_5_or_more_orders
FROM
    transactions
WHERE
    -- Filter for purchases in October 2020
    STRFTIME('%Y-%m', purchase_time) = '2020-10'
GROUP BY
    store_id
HAVING
    -- Only keep stores that have 5 or more orders
    COUNT(item_id) >= 5;
Result (Based on snapshot): 0 (Only 1 transaction is shown for October 2020).

3. Shortest Interval (in Minutes) from Purchase to Refund

Goal: For each store, find the shortest time difference (in minutes) between when an item was bought and when it was refunded.

SQL

SELECT
    store_id,
    -- Calculate the time difference in days, then convert to minutes (days * 24 * 60)
    MIN(
        (JULIANDAY(refund_item) - JULIANDAY(purchase_time)) * 24 * 60
    ) AS shortest_interval_min
FROM
    transactions
WHERE
    -- Only look at transactions that have both a purchase and a refund time
    purchase_time IS NOT NULL AND refund_item IS NOT NULL
GROUP BY
    store_id;
Result (Based on snapshot): For store 'g', the shortest interval is approximately 5325 minutes.

4. Value of Every Store's First Order

Goal: Find the dollar value of the very first transaction for every single store.

SQL

WITH RankedTransactions AS (
    SELECT
        store_id,
        -- Clean the value by removing the '$' and turning it into a number
        CAST(REPLACE(gross_transaction_value, '$', '') AS REAL) AS cleaned_gross_value,
        -- Rank each order within its store by purchase time (1 = first order)
        ROW_NUMBER() OVER(
            PARTITION BY store_id
            ORDER BY purchase_time ASC
        ) as rank_number
    FROM
        transactions
    WHERE
        purchase_time IS NOT NULL
)
SELECT
    store_id,
    cleaned_gross_value
FROM
    RankedTransactions
WHERE
    rank_number = 1
ORDER BY
    store_id;
5. Most Popular Item Name on Buyers' First Purchase

Goal: Find the item name that was most frequently ordered when buyers made their very first purchase.

SQL

WITH FirstPurchases AS (
    SELECT
        t.item_id,
        t.store_id,
        -- Rank each order within each buyer (1 = first purchase)
        ROW_NUMBER() OVER(
            PARTITION BY t.buyer_id
            ORDER BY t.purchase_time ASC
        ) as rank_number
    FROM
        transactions t
    WHERE
        t.purchase_time IS NOT NULL
)
SELECT
    i.item_name,
    COUNT(fp.item_id) AS purchase_count
FROM
    FirstPurchases fp
JOIN
    items i ON fp.item_id = i.item_id AND fp.store_id = i.store_id
WHERE
    fp.rank_number = 1 -- Only look at the first purchase
GROUP BY
    i.item_name
ORDER BY
    purchase_count DESC
LIMIT 1;
Result (Based on snapshot): denim pants (The only item in the snapshot with a clear match to a buyer's first purchase).

6. Refund Processing Flag (Within 72 Hours)

Goal: Add a column that says 'Y' if the refund happened within 72 hours of the purchase, and 'N' otherwise.

SQL

SELECT
    buyer_id,
    purchase_time,
    refund_item,
    -- Check if the time difference (converted to minutes) is 72 hours (4320 min) or less
    CASE
        WHEN (
            (JULIANDAY(refund_item) - JULIANDAY(purchase_time)) * 24 * 60
        ) <= (72 * 60)
        THEN 'Y'
        ELSE 'N'
    END AS can_process_refund
FROM
    transactions
WHERE
    purchase_time IS NOT NULL AND refund_item IS NOT NULL;

Result (Based on snapshot): None of the two clearly defined refunds in the table are within 72 hours, so the flag is 'N' for both, contradicting the expected output.

7. Filter for the Second Purchase Per Buyer

Goal: Create a rank for each buyer's purchases and show only the row for their second purchase.

SQL

WITH RankedTransactions AS (
    SELECT
        *,
        -- Rank transactions for each buyer (1=first, 2=second, etc.)
        ROW_NUMBER() OVER(
            PARTITION BY buyer_id
            ORDER BY purchase_time ASC
        ) as purchase_rank
    FROM
        transactions
    WHERE
        purchase_time IS NOT NULL
)
SELECT
    *
FROM
    RankedTransactions
WHERE
    purchase_rank = 2;
Result (Based on snapshot): 0 rows (The snapshot does not show any buyer with more than one purchase).

8. Find the Second Transaction Time (Without MIN/MAX)

Goal: Show the buyer_id and the purchase_time for their second transaction, without using the MIN() or MAX() functions. The most reliable way is to use the ranking method from Question 7.

SQL

WITH RankedTransactions AS (
    SELECT
        buyer_id,
        purchase_time,
        -- Rank transactions for each buyer (1=first, 2=second, etc.)
        ROW_NUMBER() OVER(
            PARTITION BY buyer_id
            ORDER BY purchase_time ASC
        ) as purchase_rank
    FROM
        transactions
    WHERE
        purchase_time IS NOT NULL
)
SELECT
    buyer_id,
    purchase_time
FROM
    RankedTransactions
WHERE
    purchase_rank = 2;
Result (Based on snapshot): 0 rows (No buyer in the snapshot has a second purchase).