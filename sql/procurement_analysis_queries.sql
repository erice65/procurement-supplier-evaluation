--Table Null Value Cleaning
SET search_path TO procurement_data;

SELECT COUNT(*) 
FROM transactions 
WHERE order_status = 'Delivered' AND delivery_date IS NULL; --Number of transactions with null delivery dates

--range of non-null defective unit entries 
SET search_path TO procurement_data;

SELECT MIN(defective_units), MAX(defective_units), COUNT(*) 
FROM transactions 
WHERE defective_units IS NOT NULL;

--Null defective unit count
SET search_path TO procurement_data;

SELECT COUNT(*) 
FROM transactions 
WHERE defective_units = 0;

--Total Spend By Supplier
SET search_path TO procurement_data;

SELECT supplier, TO_CHAR(SUM(negotiated_price * quantity), '$999,999,999.00') AS total_spend
FROM transactions
WHERE order_status IN ('Delivered', 'Partially Delivered')
GROUP BY supplier
ORDER BY total_spend DESC;

--Total Spend By Category
SET search_path TO procurement_data;

SELECT item_category, TO_CHAR(SUM(negotiated_price * quantity), '$999,999,999.00') AS spend_per_category
FROM transactions
WHERE order_status IN ('Delivered', 'Partially Delivered')
GROUP BY item_category
ORDER BY spend_per_category DESC;

--Time to Delivery Scope (MIN, MAX, AVG, # deliveries)
SET search_path TO procurement_data;

SELECT MIN(delivery_date - order_date) AS min_days,
       MAX(delivery_date - order_date) AS max_days,
       AVG(delivery_date - order_date) AS avg_days,
       COUNT(*) AS n
FROM transactions
WHERE order_status IN ('Delivered', 'Partially Delivered')
  AND delivery_date IS NOT NULL;

-- Delivery Date Errors (one delivery with -5 days to delivery)
SET search_path TO procurement_data;

SELECT po_id, supplier, order_date, delivery_date, 
       delivery_date - order_date AS days_to_deliver
FROM transactions
WHERE order_status IN ('Delivered', 'Partially Delivered')
  AND delivery_date IS NOT NULL
  AND delivery_date < order_date
ORDER BY days_to_deliver ASC;

--On-time Delivery Rate by Supplier
SET search_path TO procurement_data;
-- 10-day threshold used as proxy for SLA in absence of an explicit standard in the dataset

SELECT supplier, -- 1. Total delivered orders 
COUNT(po_id) AS total_deliveries, -- 2. Count only the on-time ones 
COUNT(CASE WHEN delivery_date <= order_date + 10 THEN 1 END) AS ot_deliveries, -- 3. Calculate the percentage rate 
ROUND( 100.0 * COUNT(CASE WHEN delivery_date <= order_date + 10 THEN 1 END) / COUNT(po_id), 2 ) || '%' AS ot_delivery_rate,
ROUND(AVG(quantity), 2) as avg_unit_volume
FROM transactions 
WHERE order_status IN ('Delivered', 'Partially Delivered')-- include only delivered/partial orders
  AND delivery_date IS NOT NULL
  AND delivery_date >= order_date --exclude date error
GROUP BY supplier
ORDER BY ot_delivery_rate DESC;

--On-time Delivery Rate by Category
SET search_path TO procurement_data;

SELECT item_category, -- 1. Total delivered orders per category
COUNT(po_id) AS total_deliveries, -- 2. Count only the on-time ones 
COUNT(CASE WHEN delivery_date <= order_date + 10 THEN 1 END) AS ot_deliveries, -- 3. Calculate the percentage rate 
ROUND( 100.0 * COUNT(CASE WHEN delivery_date <= order_date + 10 THEN 1 END) / COUNT(po_id), 2 ) || '%' AS ot_delivery_rate,
ROUND(AVG(quantity), 2) as avg_unit_volume
FROM transactions 
WHERE order_status IN ('Delivered', 'Partially Delivered')--include only delivered/partial orders
  AND delivery_date IS NOT NULL
  AND delivery_date >= order_date --exclude date error
GROUP BY item_category
ORDER BY ot_delivery_rate DESC;

--On-time Delivery Rate per Item Category per Supplier
SET search_path TO procurement_data;

SELECT item_category, supplier, -- 1. Total delivered orders 
COUNT(po_id) AS total_deliveries, -- 2. Count only the on-time ones 
COUNT(CASE WHEN delivery_date <= order_date + 10 THEN 1 END) AS ot_deliveries, -- 3. Calculate the percentage rate 
ROUND( 100.0 * COUNT(CASE WHEN delivery_date <= order_date + 10 THEN 1 END) / COUNT(po_id), 2 ) || '%' AS ot_delivery_rate,
ROUND(AVG(quantity), 2) as avg_unit_volume
FROM transactions
WHERE order_status IN ('Delivered', 'Partially Delivered')
  AND delivery_date IS NOT NULL 
  AND delivery_date >= order_date --exclude date error
GROUP BY supplier, item_category
ORDER BY item_category, ot_delivery_rate DESC;

--Average Time To Delivery and Order Quantity Per Item Category By Suppliers
SET search_path TO procurement_data;

SELECT supplier, item_category, 
       ROUND(AVG(delivery_date - order_date), 2) AS days_to_deliver, 
       ROUND(AVG(quantity), 2) as avg_unit_volume
FROM transactions
WHERE order_status IN ('Delivered', 'Partially Delivered')
  AND delivery_date IS NOT NULL
  AND delivery_date >= order_date
GROUP BY supplier, item_category
ORDER BY supplier, days_to_deliver DESC;


--Price Variance By Item Category (Negotiated vs Actual)
-- Unfiltered by order_status: price negotiation is established at time of order,
-- independent of whether the order was later fulfilled or cancelled
SET search_path TO procurement_data;

SELECT item_category, AVG((unit_price - negotiated_price)) AS avg_price_var, SUM(quantity) AS unit_volume
FROM transactions
GROUP BY item_category
ORDER BY item_category DESC;

--Price Variance By Supplier (Negotiated vs Actual)
SET search_path TO procurement_data;

SELECT supplier, AVG((unit_price - negotiated_price)) AS avg_price_var, SUM(quantity) AS unit_volume
FROM transactions
GROUP BY supplier
ORDER BY avg_price_var DESC;

--Price Variance By Supplier and Category (Negotiated vs Actual)
SET search_path TO procurement_data;

SELECT supplier, item_category, AVG((unit_price - negotiated_price)) AS avg_price_var, SUM(quantity) AS unit_volume
FROM transactions
GROUP BY supplier, item_category
ORDER BY item_category, avg_price_var DESC;

--Defect Rate Per Item Category by Supplier
SET search_path TO procurement_data;

SELECT supplier, item_category, AVG(defective_units::numeric / quantity) AS defect_rate
FROM transactions
---Cancelled orders are not excluded due to the possibility of defective units in cancelled orders and the lack of a received units column,
--it is inferred that such orders are cancelled upon a pre-shipment inspection
WHERE defective_units IS NOT NULL
GROUP BY supplier, item_category
ORDER BY supplier, defect_rate DESC;

--Compliance Rate By Supplier
-- Also unfiltered by order_status — same reasoning as price variance above
SET search_path TO procurement_data;

SELECT supplier, AVG(CASE WHEN compliance THEN 1.0 ELSE 0.0 END) AS compliance_rate
FROM transactions
GROUP BY supplier
ORDER BY compliance_rate DESC;

--Supplier Rank By TQCC Score Based On Time, Quality, Compliance, and Completion (EXPORT)
SET search_path TO procurement_data;

WITH time_metrics AS (
  SELECT supplier,
    ROUND(100.0 * COUNT(CASE WHEN delivery_date <= order_date + 10 THEN 1 END) / COUNT(po_id), 2) AS time_score
  FROM transactions
  WHERE order_status IN ('Delivered', 'Partially Delivered')
    AND delivery_date IS NOT NULL
    AND delivery_date >= order_date
  GROUP BY supplier
),
quality_metrics AS (
  SELECT supplier,
    ROUND(100.0 * (1 - AVG(defective_units::numeric / quantity)), 2) AS quality_score
  FROM transactions
  WHERE defective_units IS NOT NULL
  GROUP BY supplier
),
compliance_metrics AS (
  SELECT supplier,
    ROUND(100.0 * AVG(CASE WHEN compliance THEN 1.0 ELSE 0.0 END), 2) AS compliance_score
  FROM transactions
  GROUP BY supplier
),
completion_metrics AS (
  SELECT supplier,
    ROUND(100.0 * COUNT(*) FILTER (WHERE order_status = 'Delivered') / COUNT(*), 2) AS completion_score
  FROM transactions
  GROUP BY supplier
),
spend_metrics AS (
  SELECT supplier, SUM(negotiated_price * quantity) AS total_spend
  FROM transactions
  WHERE order_status IN ('Delivered', 'Partially Delivered')
  GROUP BY supplier
)
-- TQCC composite score: all four dimensions equally weighted (25% each) as a baseline
-- (see write-up limitations: weighting is a starting assumption, not a validated model).
-- Quality inverted (1 - defect_rate) so all four dimensions score higher = better.
-- Spend intentionally excluded from the score itself — it measures business volume,
-- not performance — but retained in the output for side-by-side context.
SELECT 
  s.supplier,
  s.total_spend,
  t.time_score,
  q.quality_score,
  c.compliance_score,
  cm.completion_score,
  ROUND(((0.25 * t.time_score) + (0.25 * q.quality_score) + (0.25 * c.compliance_score) + (0.25 * cm.completion_score)), 2) AS tqcc_score,
  RANK() OVER (ORDER BY ((0.25 * t.time_score) + (0.25 * q.quality_score) + (0.25 * c.compliance_score) + (0.25 * cm.completion_score)) DESC) AS vendor_rank
FROM spend_metrics s
JOIN time_metrics t ON s.supplier = t.supplier
JOIN quality_metrics q ON s.supplier = q.supplier
JOIN compliance_metrics c ON s.supplier = c.supplier
JOIN completion_metrics cm ON s.supplier = cm.supplier
ORDER BY vendor_rank;
