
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

print("DATABASE CREATION")
print("=" * 50)

# Load raw dataset (handle UTF-8 BOM)
raw_df = pd.read_csv(
    raw_file,
    dtype={"ID": "string"},
    encoding="utf-8-sig"
)

# Add unique raw row identifier
raw_df.insert(0, "raw_row_id", range(1, len(raw_df) + 1))

# Load processed dataset
processed_df = pd.read_csv(
    processed_file,
    encoding="utf-8-sig"
)

# Add unique processed record identifier
processed_df.insert(0, "record_id", range(1, len(processed_df) + 1))

# Connect to SQLite database
connection = sqlite3.connect(database_path)

# Import raw dataset
raw_df.to_sql(
    "raw_tweets",
    connection,
    if_exists="replace",
    index=False
)

print("\nRaw dataset imported successfully!")
print("Raw records:", len(raw_df))

# Import processed dataset
processed_df.to_sql(
    "processed_tweets",
    connection,
    if_exists="replace",
    index=False
)

print("\nProcessed dataset imported successfully!")
print("Processed records:", len(processed_df))

# Verify identifiers
print("\nIDENTIFIER VERIFICATION")

for table, column in [
    ("raw_tweets", "raw_row_id"),
    ("processed_tweets", "record_id")
]:
    total = connection.execute(
        f"SELECT COUNT(*) FROM {table}"
    ).fetchone()[0]

    unique = connection.execute(
        f"SELECT COUNT(DISTINCT {column}) FROM {table}"
    ).fetchone()[0]

    print(f"\n{table}")
    print("Total records:", total)
    print("Unique identifiers:", unique)

# Verify database tables
print("\nDATABASE TABLES")

tables = pd.read_sql_query(
    "SELECT name FROM sqlite_master WHERE type='table'",
    connection
)

print(tables)

connection.close()

print("\nDatabase creation completed!")

