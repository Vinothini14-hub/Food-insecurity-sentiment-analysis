
import pandas as pd
import sqlite3

# Read original CSV IDs as text
csv_df = pd.read_csv(
    "data/raw/food_security_tweets_malaysia.csv",
    dtype={"ID": "string"}
)

# Connect to SQLite
connection = sqlite3.connect("data/database/food_insecurity.db")

print("TWEET ID DATA INTEGRITY CHECK")
print("=" * 50)

print("\nOriginal CSV ID examples:")
print(csv_df["ID"].head(5).to_list())

print("\nSQLite ID examples:")
cursor = connection.cursor()
cursor.execute("""
    SELECT ID, typeof(ID)
    FROM raw_tweets
    LIMIT 5
""")

for row in cursor.fetchall():
    print(row)

print("\nSQLite ID storage type:")
cursor.execute("""
    SELECT typeof(ID), COUNT(*)
    FROM raw_tweets
    GROUP BY typeof(ID)
""")

for row in cursor.fetchall():
    print(row)

connection.close()

print("\nID integrity check completed!")

