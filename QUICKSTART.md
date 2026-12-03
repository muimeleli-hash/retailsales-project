# Quick Start Guide

## 1-Minute Setup

### Prerequisites
- MySQL running locally (or update host in `load_data.py`)
- Python 3.7+

### Install dependency
```bash
pip install mysql-connector-python
```

### Configure database
Edit `load_data.py` line 23:
```python
DB_CONFIG = {
    'host': 'localhost',
    'user': 'root',
    'password': 'your_password',  # ← Update this
    'port': 3306
}
```

### Run full pipeline
```bash
python3 load_data.py --full
```

This does everything:
1. Creates `stg_database` and `dwh_database`
2. Creates all tables
3. Loads CSV into bronze layer
4. Transforms through silver layer
5. Creates fact/dimension tables (gold layer)
6. Builds analytics marts

## Verify Success
```bash
python3 load_data.py --summary
```

Shows row counts for all tables.

## Query the Data

```sql
-- Connect to database
mysql -u root -p

-- Show daily sales
USE dwh_database;
SELECT * FROM mart_daily_sales LIMIT 5;

-- Top 10 products
SELECT product_name, units_sold, net_revenue 
FROM mart_product_sales 
ORDER BY net_revenue DESC 
LIMIT 10;

-- Customer analysis
SELECT customer_segment, COUNT(*) as customers, AVG(total_spent) 
FROM mart_customer_analytics 
GROUP BY customer_segment;
```

## Troubleshooting

**Connection refused?**
- Check MySQL is running: `mysql -u root -p`
- Update host/user/password in `load_data.py`

**CSV file not found?**
- Make sure `1778602684784_retail_sales (1).csv` is in the project root

**Permission denied?**
- Use `-p` flag: `python3 load_data.py --full -password your_pass`

## Manual SQL Execution (if needed)

```bash
# Run only setup
mysql -u root -p < sql/01_create_database.sql
mysql -u root -p < sql/02_create_tables.sql

# Run transformations
mysql -u root -p < sql/03_load_stg_data.sql
mysql -u root -p < sql/04_load_dwh_data.sql
```

## Next Steps

- Review analytics marts in `dwh_database`
- Check data quality logs: `SELECT * FROM dq_validation_log;`
- Build dashboards from `mart_*` tables
- See README.md for full documentation
