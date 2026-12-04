
import sqlite3

connection = sqlite3.connect("data/database/food_insecurity.db")

print("SQL DATABASE VERIFICATION")
print("=" * 50)

query = """
SELECT name
FROM sqlite_master
WHERE type = 'table';
"""

cursor = connection.cursor()
cursor.execute(query)

print("\nAvailable Tables:")
for table in cursor.fetchall():
    print(table[0])

print("\nRaw Tweets - First 5 Records:")
cursor.execute("SELECT * FROM raw_tweets LIMIT 5")
for row in cursor.fetchall():
    print(row)

print("\nProcessed Tweets - First 5 Records:")
cursor.execute("SELECT * FROM processed_tweets LIMIT 5")
for row in cursor.fetchall():
    print(row)

connection.close()

print("\nDatabase verification completed!")
