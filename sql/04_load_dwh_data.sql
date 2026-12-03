-- ============================================================================
-- DWH Advanced Analytics & Data Marts Layer
-- Purpose: Build analytical tables, aggregates, and data quality views
-- Execution Order: Run after 03_load_stg_data.sql completes successfully
-- ============================================================================

USE dwh_database;

-- ============================================================================
-- SECTION 1: Data Quality Validation
-- ============================================================================

CREATE TABLE IF NOT EXISTS dq_validation_log (
  validation_id INT AUTO_INCREMENT PRIMARY KEY,
  validation_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  table_name VARCHAR(100),
  check_name VARCHAR(100),
  expected_value VARCHAR(255),
  actual_value VARCHAR(255),
  status VARCHAR(20),
  record_count INT,
  notes VARCHAR(500)
);

-- Validate fact_sales data quality
INSERT INTO dq_validation_log (table_name, check_name, status, record_count, notes)
SELECT 
  'fact_sales',
  'NULL_order_ids_check',
  IF(COUNT(*) = 0, 'PASS', 'FAIL'),
  COUNT(*),
  CONCAT('Found ', COUNT(*), ' NULL order IDs (should be 0)')
FROM fact_sales
WHERE order_id IS NULL;

INSERT INTO dq_validation_log (table_name, check_name, status, record_count, notes)
SELECT 
  'fact_sales',
  'negative_sales_check',
  IF(COUNT(*) = 0, 'PASS', 'FAIL'),
  COUNT(*),
  CONCAT('Found ', COUNT(*), ' rows with negative net_sales')
FROM fact_sales
WHERE net_sales < 0;

INSERT INTO dq_validation_log (table_name, check_name, status, record_count, notes)
SELECT 
  'fact_sales',
  'duplicate_order_check',
  IF(MAX(order_count) = 1, 'PASS', 'FAIL'),
  MAX(order_count),
  CONCAT('Max occurrences of order_id: ', MAX(order_count))
FROM (
  SELECT COUNT(*) as order_count
  FROM fact_sales
  GROUP BY order_id
) dup_check;

-- ============================================================================
-- SECTION 2: Analytics Mart - Daily Sales Summary
-- ============================================================================

CREATE TABLE IF NOT EXISTS mart_daily_sales (
  sales_date DATE,
  total_orders INT,
  total_quantity INT,
  total_gross_sales DECIMAL(16,2),
  total_net_sales DECIMAL(16,2),
  total_cogs DECIMAL(16,2),
  total_profit DECIMAL(16,2),
  avg_order_value DECIMAL(14,2),
  profit_margin DECIMAL(5,2),
  load_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

TRUNCATE TABLE mart_daily_sales;

INSERT INTO mart_daily_sales (
  sales_date,
  total_orders,
  total_quantity,
  total_gross_sales,
  total_net_sales,
  total_cogs,
  total_profit,
  avg_order_value,
  profit_margin
)
SELECT
  fs.purchase_date as sales_date,
  COUNT(DISTINCT fs.order_id) as total_orders,
  SUM(fs.quantity) as total_quantity,
  SUM(fs.gross_sales) as total_gross_sales,
  SUM(fs.net_sales) as total_net_sales,
  SUM(fs.cogs) as total_cogs,
  SUM(fs.gross_profit) as total_profit,
  ROUND(SUM(fs.net_sales) / COUNT(DISTINCT fs.order_id), 2) as avg_order_value,
  ROUND(100 * SUM(fs.gross_profit) / SUM(fs.net_sales), 2) as profit_margin
FROM fact_sales fs
GROUP BY fs.purchase_date
ORDER BY fs.purchase_date DESC;

-- ============================================================================
-- SECTION 3: Analytics Mart - Geographic Performance
-- ============================================================================

CREATE TABLE IF NOT EXISTS mart_geographic_sales (
  continent VARCHAR(50),
  country VARCHAR(100),
  city VARCHAR(100),
  store_id VARCHAR(30),
  store_name VARCHAR(150),
  orders INT,
  units_sold INT,
  gross_revenue DECIMAL(16,2),
  net_revenue DECIMAL(16,2),
  profit DECIMAL(16,2),
  avg_profit_margin DECIMAL(5,2),
  load_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

TRUNCATE TABLE mart_geographic_sales;

INSERT INTO mart_geographic_sales (
  continent,
  country,
  city,
  store_id,
  store_name,
  orders,
  units_sold,
  gross_revenue,
  net_revenue,
  profit,
  avg_profit_margin
)
SELECT
  ds.continent,
  ds.country,
  ds.city,
  ds.store_id,
  ds.store_name,
  COUNT(DISTINCT fs.order_id) as orders,
  SUM(fs.quantity) as units_sold,
  SUM(fs.gross_sales) as gross_revenue,
  SUM(fs.net_sales) as net_revenue,
  SUM(fs.gross_profit) as profit,
  ROUND(100 * AVG(fs.gross_profit / fs.net_sales), 2) as avg_profit_margin
FROM fact_sales fs
JOIN dim_store ds ON fs.store_id = ds.store_id
GROUP BY ds.continent, ds.country, ds.city, ds.store_id, ds.store_name
ORDER BY net_revenue DESC;

-- ============================================================================
-- SECTION 4: Analytics Mart - Product Performance
-- ============================================================================

CREATE TABLE IF NOT EXISTS mart_product_sales (
  product_id VARCHAR(50),
  sku VARCHAR(50),
  product_name VARCHAR(200),
  category VARCHAR(100),
  subcategory VARCHAR(100),
  brand VARCHAR(100),
  units_sold INT,
  orders INT,
  gross_revenue DECIMAL(16,2),
  net_revenue DECIMAL(16,2),
  total_cost DECIMAL(16,2),
  total_profit DECIMAL(16,2),
  profit_margin DECIMAL(5,2),
  avg_discount DECIMAL(14,2),
  load_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

TRUNCATE TABLE mart_product_sales;

INSERT INTO mart_product_sales (
  product_id,
  sku,
  product_name,
  category,
  subcategory,
  brand,
  units_sold,
  orders,
  gross_revenue,
  net_revenue,
  total_cost,
  total_profit,
  profit_margin,
  avg_discount
)
SELECT
  dp.product_id,
  dp.sku,
  dp.product_name,
  dp.category,
  dp.subcategory,
  dp.brand,
  SUM(fs.quantity) as units_sold,
  COUNT(DISTINCT fs.order_id) as orders,
  SUM(fs.gross_sales) as gross_revenue,
  SUM(fs.net_sales) as net_revenue,
  SUM(fs.cogs) as total_cost,
  SUM(fs.gross_profit) as total_profit,
  ROUND(100 * SUM(fs.gross_profit) / SUM(fs.net_sales), 2) as profit_margin,
  ROUND(AVG(fs.discount_amount), 2) as avg_discount
FROM fact_sales fs
JOIN dim_product dp ON fs.product_id = dp.product_id
GROUP BY dp.product_id, dp.sku, dp.product_name, dp.category, dp.subcategory, dp.brand
ORDER BY net_revenue DESC;

-- ============================================================================
-- SECTION 5: Analytics Mart - Customer Segmentation
-- ============================================================================

CREATE TABLE IF NOT EXISTS mart_customer_analytics (
  customer_id VARCHAR(50),
  customer_segment VARCHAR(50),
  loyalty_tier VARCHAR(50),
  total_orders INT,
  total_spent DECIMAL(16,2),
  total_profit DECIMAL(16,2),
  avg_order_value DECIMAL(14,2),
  units_purchased INT,
  returned_orders INT,
  return_rate DECIMAL(5,2),
  last_purchase_date DATE,
  load_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

TRUNCATE TABLE mart_customer_analytics;

INSERT INTO mart_customer_analytics (
  customer_id,
  customer_segment,
  loyalty_tier,
  total_orders,
  total_spent,
  total_profit,
  avg_order_value,
  units_purchased,
  returned_orders,
  return_rate,
  last_purchase_date
)
SELECT
  dc.customer_id,
  dc.customer_segment,
  dc.loyalty_tier,
  COUNT(DISTINCT fs.order_id) as total_orders,
  SUM(fs.net_sales) as total_spent,
  SUM(fs.gross_profit) as total_profit,
  ROUND(SUM(fs.net_sales) / COUNT(DISTINCT fs.order_id), 2) as avg_order_value,
  SUM(fs.quantity) as units_purchased,
  SUM(CASE WHEN fs.returned = 'Yes' THEN 1 ELSE 0 END) as returned_orders,
  ROUND(100 * SUM(CASE WHEN fs.returned = 'Yes' THEN 1 ELSE 0 END) / COUNT(DISTINCT fs.order_id), 2) as return_rate,
  MAX(fs.purchase_date) as last_purchase_date
FROM fact_sales fs
JOIN dim_customer dc ON fs.customer_id = dc.customer_id
GROUP BY dc.customer_id, dc.customer_segment, dc.loyalty_tier
ORDER BY total_spent DESC;

-- ============================================================================
-- SECTION 6: Analytics Mart - Promotion Effectiveness
-- ============================================================================

CREATE TABLE IF NOT EXISTS mart_promotion_analysis (
  promotion_id VARCHAR(50),
  promotion_name VARCHAR(150),
  orders_with_promo INT,
  units_sold INT,
  gross_revenue DECIMAL(16,2),
  net_revenue DECIMAL(16,2),
  total_discount_given DECIMAL(16,2),
  total_profit DECIMAL(16,2),
  avg_discount_per_order DECIMAL(14,2),
  roi_metric DECIMAL(14,2),
  load_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

TRUNCATE TABLE mart_promotion_analysis;

INSERT INTO mart_promotion_analysis (
  promotion_id,
  promotion_name,
  orders_with_promo,
  units_sold,
  gross_revenue,
  net_revenue,
  total_discount_given,
  total_profit,
  avg_discount_per_order,
  roi_metric
)
SELECT
  dp.promotion_id,
  dp.promotion_name,
  COUNT(DISTINCT fs.order_id) as orders_with_promo,
  SUM(fs.quantity) as units_sold,
  SUM(fs.gross_sales) as gross_revenue,
  SUM(fs.net_sales) as net_revenue,
  SUM(fs.discount_amount) as total_discount_given,
  SUM(fs.gross_profit) as total_profit,
  ROUND(AVG(fs.discount_amount), 2) as avg_discount_per_order,
  ROUND((SUM(fs.gross_profit) / SUM(fs.discount_amount)), 2) as roi_metric
FROM fact_sales fs
JOIN dim_promotion dp ON fs.promotion_id = dp.promotion_id
GROUP BY dp.promotion_id, dp.promotion_name
ORDER BY net_revenue DESC;

-- ============================================================================
-- SECTION 7: Analytics Mart - Salesperson Performance
-- ============================================================================

CREATE TABLE IF NOT EXISTS mart_salesperson_kpi (
  salesperson_id VARCHAR(50),
  salesperson_department VARCHAR(100),
  total_orders INT,
  total_revenue DECIMAL(16,2),
  total_profit DECIMAL(16,2),
  avg_profit_per_order DECIMAL(14,2),
  units_sold INT,
  top_category VARCHAR(100),
  top_customer_segment VARCHAR(50),
  load_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

TRUNCATE TABLE mart_salesperson_kpi;

INSERT INTO mart_salesperson_kpi (
  salesperson_id,
  salesperson_department,
  total_orders,
  total_revenue,
  total_profit,
  avg_profit_per_order,
  units_sold,
  top_category,
  top_customer_segment
)
SELECT
  ds.salesperson_id,
  ds.salesperson_department,
  COUNT(DISTINCT fs.order_id) as total_orders,
  SUM(fs.net_sales) as total_revenue,
  SUM(fs.gross_profit) as total_profit,
  ROUND(SUM(fs.gross_profit) / COUNT(DISTINCT fs.order_id), 2) as avg_profit_per_order,
  SUM(fs.quantity) as units_sold,
  (SELECT dp.category
   FROM fact_sales fs2
   JOIN dim_product dp ON fs2.product_id = dp.product_id
   WHERE fs2.salesperson_id = ds.salesperson_id
   GROUP BY dp.category
   ORDER BY SUM(fs2.net_sales) DESC
   LIMIT 1) as top_category,
  (SELECT dc.customer_segment
   FROM fact_sales fs3
   JOIN dim_customer dc ON fs3.customer_id = dc.customer_id
   WHERE fs3.salesperson_id = ds.salesperson_id
   GROUP BY dc.customer_segment
   ORDER BY COUNT(*) DESC
   LIMIT 1) as top_customer_segment
FROM fact_sales fs
JOIN dim_salesperson ds ON fs.salesperson_id = ds.salesperson_id
GROUP BY ds.salesperson_id, ds.salesperson_department
ORDER BY total_revenue DESC;

-- ============================================================================
-- SECTION 8: Channel Performance Comparison
-- ============================================================================

CREATE TABLE IF NOT EXISTS mart_channel_comparison (
  channel VARCHAR(50),
  total_orders INT,
  total_revenue DECIMAL(16,2),
  total_profit DECIMAL(16,2),
  avg_order_value DECIMAL(14,2),
  profit_margin DECIMAL(5,2),
  units_sold INT,
  avg_units_per_order DECIMAL(6,2),
  returned_count INT,
  return_rate DECIMAL(5,2),
  load_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

TRUNCATE TABLE mart_channel_comparison;

INSERT INTO mart_channel_comparison (
  channel,
  total_orders,
  total_revenue,
  total_profit,
  avg_order_value,
  profit_margin,
  units_sold,
  avg_units_per_order,
  returned_count,
  return_rate
)
SELECT
  ds.channel,
  COUNT(DISTINCT fs.order_id) as total_orders,
  SUM(fs.net_sales) as total_revenue,
  SUM(fs.gross_profit) as total_profit,
  ROUND(SUM(fs.net_sales) / COUNT(DISTINCT fs.order_id), 2) as avg_order_value,
  ROUND(100 * SUM(fs.gross_profit) / SUM(fs.net_sales), 2) as profit_margin,
  SUM(fs.quantity) as units_sold,
  ROUND(SUM(fs.quantity) / COUNT(DISTINCT fs.order_id), 2) as avg_units_per_order,
  SUM(CASE WHEN fs.returned = 'Yes' THEN 1 ELSE 0 END) as returned_count,
  ROUND(100 * SUM(CASE WHEN fs.returned = 'Yes' THEN 1 ELSE 0 END) / COUNT(DISTINCT fs.order_id), 2) as return_rate
FROM fact_sales fs
JOIN dim_store ds ON fs.store_id = ds.store_id
GROUP BY ds.channel
ORDER BY total_revenue DESC;

-- ============================================================================
-- SECTION 9: Create Reporting Views
-- ============================================================================

-- Executive Dashboard Summary View
CREATE OR REPLACE VIEW v_executive_dashboard AS
SELECT
  (SELECT COUNT(DISTINCT order_id) FROM fact_sales) as total_orders,
  (SELECT SUM(net_sales) FROM fact_sales) as total_revenue,
  (SELECT SUM(gross_profit) FROM fact_sales) as total_profit,
  (SELECT ROUND(100 * SUM(gross_profit) / SUM(net_sales), 2) FROM fact_sales) as profit_margin_pct,
  (SELECT SUM(quantity) FROM fact_sales) as total_units,
  (SELECT COUNT(DISTINCT customer_id) FROM fact_sales) as unique_customers,
  (SELECT COUNT(DISTINCT store_id) FROM fact_sales) as active_stores,
  (SELECT MAX(purchase_date) FROM fact_sales) as latest_transaction_date;

-- Top Products View
CREATE OR REPLACE VIEW v_top_products AS
SELECT
  dp.product_name,
  dp.category,
  dp.brand,
  SUM(fs.quantity) as units_sold,
  SUM(fs.net_sales) as revenue,
  SUM(fs.gross_profit) as profit,
  ROUND(100 * SUM(fs.gross_profit) / SUM(fs.net_sales), 2) as profit_margin_pct
FROM fact_sales fs
JOIN dim_product dp ON fs.product_id = dp.product_id
GROUP BY dp.product_id, dp.product_name, dp.category, dp.brand
ORDER BY revenue DESC;

-- Regional Performance View
CREATE OR REPLACE VIEW v_regional_performance AS
SELECT
  ds.continent,
  ds.country,
  COUNT(DISTINCT fs.order_id) as orders,
  COUNT(DISTINCT fs.customer_id) as customers,
  SUM(fs.net_sales) as revenue,
  SUM(fs.gross_profit) as profit,
  ROUND(AVG(fs.net_sales), 2) as avg_order_value
FROM fact_sales fs
JOIN dim_store ds ON fs.store_id = ds.store_id
GROUP BY ds.continent, ds.country
ORDER BY revenue DESC;

-- ============================================================================
-- SECTION 10: Summary Statistics & Metadata
-- ============================================================================

CREATE TABLE IF NOT EXISTS dwh_load_summary (
  load_id INT AUTO_INCREMENT PRIMARY KEY,
  load_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  fact_sales_rows INT,
  dim_customer_rows INT,
  dim_store_rows INT,
  dim_product_rows INT,
  dim_promotion_rows INT,
  dim_salesperson_rows INT,
  silver_table_rows INT,
  data_quality_status VARCHAR(20),
  load_duration_seconds INT,
  notes VARCHAR(500)
);

INSERT INTO dwh_load_summary (
  fact_sales_rows,
  dim_customer_rows,
  dim_store_rows,
  dim_product_rows,
  dim_promotion_rows,
  dim_salesperson_rows,
  silver_table_rows,
  data_quality_status,
  notes
)
SELECT
  (SELECT COUNT(*) FROM fact_sales),
  (SELECT COUNT(*) FROM dim_customer),
  (SELECT COUNT(*) FROM dim_store),
  (SELECT COUNT(*) FROM dim_product),
  (SELECT COUNT(*) FROM dim_promotion),
  (SELECT COUNT(*) FROM dim_salesperson),
  (SELECT COUNT(*) FROM retail_sales_silver),
  'SUCCESS',
  CONCAT(
    'Dimensions loaded: ',
    (SELECT COUNT(*) FROM dim_customer), ' customers, ',
    (SELECT COUNT(*) FROM dim_product), ' products, ',
    (SELECT COUNT(*) FROM dim_store), ' stores'
  );

-- ============================================================================
-- COMPLETION MESSAGE
-- ============================================================================

SELECT 'DWH Load Complete!' as status,
       NOW() as completion_time,
       (SELECT COUNT(*) FROM fact_sales) as fact_sales_total,
       (SELECT COUNT(*) FROM mart_daily_sales) as daily_summary_rows,
       'All analytics marts and views created' as summary;
