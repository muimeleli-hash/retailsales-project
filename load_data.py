#!/usr/bin/env python3
"""
Retail Sales Data Loading Utility
Simplifies medallion architecture data pipeline execution
"""

import argparse
import csv
import sys
from pathlib import Path
from datetime import datetime

try:
    import mysql.connector
    from mysql.connector import Error
except ImportError:
    print("Error: mysql-connector-python not installed")
    print("Install with: pip install mysql-connector-python")
    sys.exit(1)

# Database configuration
DB_CONFIG = {
    'host': 'localhost',
    'user': 'root',
    'password': 'your_password',
    'port': 3306
}

class RetailSalesLoader:
    def __init__(self, config):
        self.config = config
        self.conn = None
        self.cursor = None
        self.csv_file = Path('1778602684784_retail_sales (1).csv')
        
    def connect(self):
        """Connect to MySQL database"""
        try:
            self.conn = mysql.connector.connect(**self.config)
            self.cursor = self.conn.cursor()
            print("✓ Connected to database")
            return True
        except Error as e:
            print(f"✗ Connection failed: {e}")
            return False
    
    def disconnect(self):
        """Close database connection"""
        if self.cursor:
            self.cursor.close()
        if self.conn:
            self.conn.close()
    
    def execute_sql_file(self, filepath):
        """Execute SQL commands from a file"""
        try:
            with open(filepath, 'r') as f:
                sql_content = f.read()
            
            # Split by semicolon and execute each statement
            statements = sql_content.split(';')
            for statement in statements:
                statement = statement.strip()
                if statement:
                    try:
                        self.cursor.execute(statement)
                    except mysql.connector.Error as e:
                        if 'already exists' in str(e) or 'already have' in str(e):
                            print(f"  ⚠ {e}")
                        else:
                            raise
            
            self.conn.commit()
            print(f"✓ Executed: {Path(filepath).name}")
            return True
        except Exception as e:
            print(f"✗ Error executing {filepath}: {e}")
            self.conn.rollback()
            return False
    
    def setup_databases(self):
        """Create databases and tables"""
        print("\n=== SETUP PHASE ===")
        
        if not self.execute_sql_file('sql/01_create_database.sql'):
            return False
        
        if not self.execute_sql_file('sql/02_create_tables.sql'):
            return False
        
        print("✓ Setup complete")
        return True
    
    def load_csv_to_bronze(self):
        """Load CSV file into bronze table"""
        print("\n=== LOADING CSV TO BRONZE ===")
        
        if not self.csv_file.exists():
            print(f"✗ CSV file not found: {self.csv_file}")
            return False
        
        try:
            # Read CSV and insert into bronze
            with open(self.csv_file, 'r', encoding='utf-8') as f:
                reader = csv.DictReader(f)
                rows = list(reader)
            
            if not rows:
                print("✗ CSV file is empty")
                return False
            
            print(f"  Reading {len(rows)} rows from CSV...")
            
            # Use bulk insert
            columns = list(rows[0].keys())
            placeholders = ','.join(['%s'] * len(columns))
            insert_sql = f"INSERT INTO stg_database.retail_sales_bronze ({','.join(columns)}) VALUES ({placeholders})"
            
            values_list = []
            for row in rows:
                values = tuple(row.get(col, None) for col in columns)
                values_list.append(values)
            
            self.cursor.executemany(insert_sql, values_list)
            self.conn.commit()
            
            count = self.cursor.rowcount
            print(f"✓ Loaded {count} rows to bronze layer")
            return True
        except Exception as e:
            print(f"✗ Error loading CSV: {e}")
            self.conn.rollback()
            return False
    
    def execute_medallion_pipeline(self):
        """Execute silver and gold transformations"""
        print("\n=== MEDALLION TRANSFORMATION ===")
        
        if not self.execute_sql_file('sql/03_load_stg_data.sql'):
            return False
        
        print("✓ Medallion pipeline complete (bronze → silver → gold)")
        return True
    
    def build_analytics_marts(self):
        """Build analytical marts and views"""
        print("\n=== BUILDING ANALYTICS ===")
        
        if not self.execute_sql_file('sql/04_load_dwh_data.sql'):
            return False
        
        print("✓ Analytics marts and views created")
        return True
    
    def get_summary(self):
        """Print data summary statistics"""
        print("\n=== DATA SUMMARY ===")
        
        queries = {
            'fact_sales': 'SELECT COUNT(*) FROM dwh_database.fact_sales',
            'dim_customer': 'SELECT COUNT(*) FROM dwh_database.dim_customer',
            'dim_store': 'SELECT COUNT(*) FROM dwh_database.dim_store',
            'dim_product': 'SELECT COUNT(*) FROM dwh_database.dim_product',
            'dim_promotion': 'SELECT COUNT(*) FROM dwh_database.dim_promotion',
            'dim_salesperson': 'SELECT COUNT(*) FROM dwh_database.dim_salesperson',
            'total_revenue': 'SELECT SUM(net_sales) FROM dwh_database.fact_sales',
            'total_profit': 'SELECT SUM(gross_profit) FROM dwh_database.fact_sales',
        }
        
        for name, query in queries.items():
            try:
                self.cursor.execute(query)
                result = self.cursor.fetchone()[0]
                if isinstance(result, (int, float)):
                    print(f"  {name:20} {result:>15,.2f}" if isinstance(result, float) else f"  {name:20} {result:>15,}")
            except:
                print(f"  {name:20} {'ERROR':>15}")

def main():
    parser = argparse.ArgumentParser(description='Retail Sales Data Loading Utility')
    parser.add_argument('--setup', action='store_true', help='Setup databases and tables')
    parser.add_argument('--load', action='store_true', help='Load CSV and execute medallion pipeline')
    parser.add_argument('--full', action='store_true', help='Setup + load (complete pipeline)')
    parser.add_argument('--summary', action='store_true', help='Show data summary')
    parser.add_argument('--host', default=DB_CONFIG['host'], help=f"Database host (default: {DB_CONFIG['host']})")
    parser.add_argument('--user', default=DB_CONFIG['user'], help=f"Database user (default: {DB_CONFIG['user']})")
    parser.add_argument('--password', default=DB_CONFIG['password'], help="Database password")
    parser.add_argument('--port', type=int, default=DB_CONFIG['port'], help=f"Database port (default: {DB_CONFIG['port']})")
    
    args = parser.parse_args()
    
    if not any([args.setup, args.load, args.full, args.summary]):
        parser.print_help()
        sys.exit(0)
    
    # Update config
    config = DB_CONFIG.copy()
    config['host'] = args.host
    config['user'] = args.user
    config['password'] = args.password
    config['port'] = args.port
    
    # Initialize loader
    loader = RetailSalesLoader(config)
    
    # Connect
    if not loader.connect():
        sys.exit(1)
    
    try:
        start_time = datetime.now()
        
        # Execute requested operations
        if args.setup or args.full:
            if not loader.setup_databases():
                sys.exit(1)
        
        if args.load or args.full:
            if not loader.load_csv_to_bronze():
                sys.exit(1)
            if not loader.execute_medallion_pipeline():
                sys.exit(1)
            if not loader.build_analytics_marts():
                sys.exit(1)
        
        if args.summary or args.full:
            loader.get_summary()
        
        # Show completion time
        elapsed = (datetime.now() - start_time).total_seconds()
        print(f"\n✓ Completed in {elapsed:.1f}s")
        
    finally:
        loader.disconnect()

if __name__ == '__main__':
    main()
