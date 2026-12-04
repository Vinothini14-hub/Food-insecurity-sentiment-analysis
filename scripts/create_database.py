
import pandas as pd
import sqlite3
import os

# Dataset paths
raw_file = "data/raw/food_security_tweets_malaysia.csv"
processed_file = "data/raw/food_security_processed_data.csv"

# Database path
database_folder = "data/database"
os.makedirs(database_folder, exist_ok=True)

database_path = os.path.join(database_folder, "food_insecurity.db")

# Connect to SQLite database
connection = sqlite3.connect(database_path)

print("DATABASE CREATION")
print("=" * 50)

# Load raw dataset
raw_df = pd.read_csv(raw_file, dtype={"ID": "string"})

raw_df.to_sql(
    "raw_tweets",
    connection,
    if_exists="replace",
    index=False
)

print("Raw dataset imported successfully!")
print("Raw records:", len(raw_df))

# Load processed dataset
processed_df = pd.read_csv(processed_file)

processed_df.to_sql(
    "processed_tweets",
    connection,
    if_exists="replace",
    index=False
)

print("\nProcessed dataset imported successfully!")
print("Processed records:", len(processed_df))

# Verify database tables
print("\nDATABASE TABLES")
tables = pd.read_sql_query(
    "SELECT name FROM sqlite_master WHERE type='table'",
    connection
)

print(tables)

# Verify record counts
print("\nRECORD COUNTS")

for table in ["raw_tweets", "processed_tweets"]:
    result = pd.read_sql_query(
        f"SELECT COUNT(*) AS total_records FROM {table}",
        connection
    )
    print(table, ":", result.iloc[0, 0])

connection.close()

print("\nDatabase creation completed!")
