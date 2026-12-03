-- Bronze layer: raw ingestion from the source CSV into the staging database
USE stg_database;

CREATE TABLE IF NOT EXISTS retail_sales_bronze (
  order_id VARCHAR(50),
  purchase_date VARCHAR(20),
  ship_date VARCHAR(20),
  returned VARCHAR(10),
  return_date VARCHAR(20),
  continent VARCHAR(50),
  country VARCHAR(100),
  city VARCHAR(100),
  store_id VARCHAR(30),
  store_name VARCHAR(150),
  store_type VARCHAR(50),
  channel VARCHAR(50),
  priority VARCHAR(50),
  payment_method VARCHAR(50),
  promotion_id VARCHAR(50),
  promotion_name VARCHAR(150),
  customer_id VARCHAR(50),
  customer_segment VARCHAR(50),
  loyalty_tier VARCHAR(50),
  salesperson_id VARCHAR(50),
  salesperson_department VARCHAR(100),
  product_id VARCHAR(50),
  sku VARCHAR(50),
  product_name VARCHAR(200),
  category VARCHAR(100),
  subcategory VARCHAR(100),
  brand VARCHAR(100),
  quantity VARCHAR(20),
  unit_cost VARCHAR(50),
  unit_price VARCHAR(50),
  discount_amount VARCHAR(50),
  tax_amount VARCHAR(50),
  shipping_cost VARCHAR(50),
  gross_sales VARCHAR(50),
  net_sales VARCHAR(50),
  cogs VARCHAR(50),
  gross_profit VARCHAR(50),
  ingest_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  source_file VARCHAR(255)
);

-- Load raw CSV into bronze layer. Replace the path with your actual file location and use the appropriate loader for your environment.
-- Example for PostgreSQL:
-- COPY retail_sales_bronze FROM '/absolute/path/to/1778602684784_retail_sales (1).csv' CSV HEADER;
-- Example for Snowflake:
-- COPY INTO retail_sales_bronze FROM '@%/path/to/1778602684784_retail_sales (1).csv' FILE_FORMAT = (TYPE = 'CSV' SKIP_HEADER = 1 FIELD_OPTIONALLY_ENCLOSED_BY = '"');

-- Silver layer: cleaned and typed data in the DWH database

USE dwh_database;

CREATE TABLE IF NOT EXISTS retail_sales_silver (
  order_id VARCHAR(50),
  purchase_date DATE,
  ship_date DATE,
  returned VARCHAR(10),
  return_date DATE,
  continent VARCHAR(50),
  country VARCHAR(100),
  city VARCHAR(100),
  store_id VARCHAR(30),
  store_name VARCHAR(150),
  store_type VARCHAR(50),
  channel VARCHAR(50),
  priority VARCHAR(50),
  payment_method VARCHAR(50),
  promotion_id VARCHAR(50),
  promotion_name VARCHAR(150),
  customer_id VARCHAR(50),
  customer_segment VARCHAR(50),
  loyalty_tier VARCHAR(50),
  salesperson_id VARCHAR(50),
  salesperson_department VARCHAR(100),
  product_id VARCHAR(50),
  sku VARCHAR(50),
  product_name VARCHAR(200),
  category VARCHAR(100),
  subcategory VARCHAR(100),
  brand VARCHAR(100),
  quantity INT,
  unit_cost DECIMAL(14,2),
  unit_price DECIMAL(14,2),
  discount_amount DECIMAL(14,2),
  tax_amount DECIMAL(14,2),
  shipping_cost DECIMAL(14,2),
  gross_sales DECIMAL(14,2),
  net_sales DECIMAL(14,2),
  cogs DECIMAL(14,2),
  gross_profit DECIMAL(14,2)
);

-- Clean and move bronze data into silver
TRUNCATE TABLE retail_sales_silver;

INSERT INTO retail_sales_silver (
  order_id,
  purchase_date,
  ship_date,
  returned,
  return_date,
  continent,
  country,
  city,
  store_id,
  store_name,
  store_type,
  channel,
  priority,
  payment_method,
  promotion_id,
  promotion_name,
  customer_id,
  customer_segment,
  loyalty_tier,
  salesperson_id,
  salesperson_department,
  product_id,
  sku,
  product_name,
  category,
  subcategory,
  brand,
  quantity,
  unit_cost,
  unit_price,
  discount_amount,
  tax_amount,
  shipping_cost,
  gross_sales,
  net_sales,
  cogs,
  gross_profit
)
SELECT
  order_id,
  CAST(NULLIF(purchase_date, '') AS DATE),
  CAST(NULLIF(ship_date, '') AS DATE),
  returned,
  CAST(NULLIF(return_date, '') AS DATE),
  continent,
  country,
  city,
  store_id,
  store_name,
  store_type,
  channel,
  priority,
  payment_method,
  promotion_id,
  promotion_name,
  customer_id,
  customer_segment,
  loyalty_tier,
  salesperson_id,
  salesperson_department,
  product_id,
  sku,
  product_name,
  category,
  subcategory,
  brand,
  CAST(NULLIF(quantity, '') AS INT),
  CAST(NULLIF(unit_cost, '') AS DECIMAL(14,2)),
  CAST(NULLIF(unit_price, '') AS DECIMAL(14,2)),
  CAST(NULLIF(discount_amount, '') AS DECIMAL(14,2)),
  CAST(NULLIF(tax_amount, '') AS DECIMAL(14,2)),
  CAST(NULLIF(shipping_cost, '') AS DECIMAL(14,2)),
  CAST(NULLIF(gross_sales, '') AS DECIMAL(14,2)),
  CAST(NULLIF(net_sales, '') AS DECIMAL(14,2)),
  CAST(NULLIF(cogs, '') AS DECIMAL(14,2)),
  CAST(NULLIF(gross_profit, '') AS DECIMAL(14,2))
FROM stg_database.retail_sales_bronze
WHERE order_id IS NOT NULL;

-- Gold layer: populate dimension and fact tables from the silver stage
DELETE FROM dim_customer;
DELETE FROM dim_store;
DELETE FROM dim_salesperson;
DELETE FROM dim_product;
DELETE FROM dim_promotion;
DELETE FROM fact_sales;

INSERT INTO dim_customer (customer_id, customer_segment, loyalty_tier)
SELECT DISTINCT customer_id, customer_segment, loyalty_tier
FROM retail_sales_silver
WHERE customer_id IS NOT NULL;

INSERT INTO dim_store (store_id, store_name, store_type, channel, city, country, continent)
SELECT DISTINCT store_id, store_name, store_type, channel, city, country, continent
FROM retail_sales_silver
WHERE store_id IS NOT NULL;

INSERT INTO dim_salesperson (salesperson_id, salesperson_department)
SELECT DISTINCT salesperson_id, salesperson_department
FROM retail_sales_silver
WHERE salesperson_id IS NOT NULL;

INSERT INTO dim_product (product_id, sku, product_name, category, subcategory, brand)
SELECT DISTINCT product_id, sku, product_name, category, subcategory, brand
FROM retail_sales_silver
WHERE product_id IS NOT NULL;

INSERT INTO dim_promotion (promotion_id, promotion_name)
SELECT DISTINCT promotion_id, promotion_name
FROM retail_sales_silver
WHERE promotion_id IS NOT NULL;

INSERT INTO fact_sales (
  order_id,
  purchase_date,
  ship_date,
  returned,
  return_date,
  store_id,
  customer_id,
  salesperson_id,
  product_id,
  promotion_id,
  quantity,
  unit_cost,
  unit_price,
  discount_amount,
  tax_amount,
  shipping_cost,
  gross_sales,
  net_sales,
  cogs,
  gross_profit
)
SELECT
  order_id,
  purchase_date,
  ship_date,
  returned,
  return_date,
  store_id,
  customer_id,
  salesperson_id,
  product_id,
  promotion_id,
  quantity,
  unit_cost,
  unit_price,
  discount_amount,
  tax_amount,
  shipping_cost,
  gross_sales,
  net_sales,
  cogs,
  gross_profit
FROM retail_sales_silver;
