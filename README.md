# Retail Sales Data Engineering

A simple medallion architecture pipeline: CSV → Bronze → Silver → Gold analytics layer.

## Quick Start

1. **Setup databases and tables:**
   ```bash
   python3 load_data.py --setup
   ```

2. **Load CSV data:**
   ```bash
   python3 load_data.py --load
   ```

3. **Query results:**
   ```sql
   SELECT * FROM dwh_database.fact_sales LIMIT 10;
   SELECT * FROM dwh_database.mart_daily_sales;
   ```

## Project Structure

```
retailsales/
├── README.md                              # This file
├── 1778602684784_retail_sales (1).csv    # Source data (raw sales transactions)
├── reatail_sales_starschemas.png         # ER diagram / schema reference
└── sql/
    ├── 01_create_database.sql           # Setup: create dbs
    ├── 02_create_tables.sql             # Setup: create all tables
    ├── 03_load_stg_data.sql             # Load: medallion pipeline
    └── 04_load_dwh_data.sql             # Analytics: marts & views
```

## Architecture

**Medallion Layers:**
- **Bronze** (`stg_database.retail_sales_bronze`): Raw CSV data
- **Silver** (`dwh_database.retail_sales_silver`): Cleaned & typed
- **Gold** (`dwh_database.fact_sales` + dimensions): Analytics ready

**Output:**
- Dimensional tables: `dim_customer`, `dim_store`, `dim_product`, `dim_promotion`, `dim_salesperson`
- Fact table: `fact_sales` with all transactions
- Analytics marts: `mart_daily_sales`, `mart_product_sales`, `mart_customer_analytics`, etc.

## Data Schema

**Fact Table** (`fact_sales`):
- order_id (PK), purchase_date, ship_date, returned, return_date
- Foreign keys: store_id, customer_id, product_id, promotion_id, salesperson_id
- Metrics: quantity, unit_cost, unit_price, discount_amount, tax_amount, shipping_cost, gross_sales, net_sales, cogs, gross_profit

**Dimensions**:
- `dim_customer`: customer_id, segment, loyalty_tier
- `dim_store`: store_id, name, type, channel, city, country, continent
- `dim_product`: product_id, sku, name, category, subcategory, brand
- `dim_promotion`: promotion_id, name
- `dim_salesperson`: salesperson_id, department

## Common Queries

**Revenue by day:**
```sql
SELECT * FROM mart_daily_sales ORDER BY sales_date DESC;
```

**Top products:**
```sql
SELECT product_name, units_sold, net_revenue FROM mart_product_sales LIMIT 10;
```

**Customer value:**
```sql
SELECT customer_segment, loyalty_tier, COUNT(*) as customers, AVG(total_spent) as avg_spend
FROM mart_customer_analytics GROUP BY customer_segment, loyalty_tier;
```

**Geographic performance:**
```sql
SELECT * FROM mart_geographic_sales ORDER BY net_revenue DESC;
```

## Database Configuration

Edit these connection details in `load_data.py`:
```python
DB_CONFIG = {
    'host': 'localhost',
    'user': 'root',
    'password': 'your_password',
    'port': 3306
}
```

## Notes

- Bronze layer preserves raw data for audit
- Silver layer cleans and types the data  
- Gold layer creates star schema for analytics
- All marts auto-populate on load
- Data quality checks included
