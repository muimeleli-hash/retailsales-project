USE stg_database;

CREATE TABLE IF NOT EXISTS retail_sales_stg (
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
  unit_cost DECIMAL(12,2),
  unit_price DECIMAL(12,2),
  discount_amount DECIMAL(12,2),
  tax_amount DECIMAL(12,2),
  shipping_cost DECIMAL(12,2),
  gross_sales DECIMAL(14,2),
  net_sales DECIMAL(14,2),
  cogs DECIMAL(14,2),
  gross_profit DECIMAL(14,2)
);

USE dwh_database;

CREATE TABLE IF NOT EXISTS dim_customer (
  customer_id VARCHAR(50) PRIMARY KEY,
  customer_segment VARCHAR(50),
  loyalty_tier VARCHAR(50)
);

CREATE TABLE IF NOT EXISTS dim_store (
  store_id VARCHAR(30) PRIMARY KEY,
  store_name VARCHAR(150),
  store_type VARCHAR(50),
  channel VARCHAR(50),
  city VARCHAR(100),
  country VARCHAR(100),
  continent VARCHAR(50)
);

CREATE TABLE IF NOT EXISTS dim_salesperson (
  salesperson_id VARCHAR(50) PRIMARY KEY,
  salesperson_department VARCHAR(100)
);

CREATE TABLE IF NOT EXISTS dim_product (
  product_id VARCHAR(50) PRIMARY KEY,
  sku VARCHAR(50),
  product_name VARCHAR(200),
  category VARCHAR(100),
  subcategory VARCHAR(100),
  brand VARCHAR(100)
);

CREATE TABLE IF NOT EXISTS dim_promotion (
  promotion_id VARCHAR(50) PRIMARY KEY,
  promotion_name VARCHAR(150)
);

CREATE TABLE IF NOT EXISTS fact_sales (
  order_id VARCHAR(50) PRIMARY KEY,
  purchase_date DATE,
  ship_date DATE,
  returned VARCHAR(10),
  return_date DATE,
  store_id VARCHAR(30),
  customer_id VARCHAR(50),
  salesperson_id VARCHAR(50),
  product_id VARCHAR(50),
  promotion_id VARCHAR(50),
  quantity INT,
  unit_cost DECIMAL(12,2),
  unit_price DECIMAL(12,2),
  discount_amount DECIMAL(12,2),
  tax_amount DECIMAL(12,2),
  shipping_cost DECIMAL(12,2),
  gross_sales DECIMAL(14,2),
  net_sales DECIMAL(14,2),
  cogs DECIMAL(14,2),
  gross_profit DECIMAL(14,2)
);
