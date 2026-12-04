
import sqlite3

connection = sqlite3.connect("data/database/food_insecurity.db")
cursor = connection.cursor()

query = """
SELECT
    SUBSTR(Datetime, 1, 7) AS month,
    COUNT(*) AS total_records
FROM processed_tweets
GROUP BY month
ORDER BY month;
"""

print("MONTHLY FOOD INSECURITY DATA ANALYSIS")
print("=" * 50)

cursor.execute(query)

for row in cursor.fetchall():
    print(row[0], ":", row[1])

connection.close()

print("\nMonthly analysis completed!")
