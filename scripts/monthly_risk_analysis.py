import sqlite3

connection = sqlite3.connect("data/database/food_insecurity.db")
cursor = connection.cursor()

query = """
SELECT
    SUBSTR(Datetime, 1, 7) AS month,
    risk_level,
    COUNT(*) AS total_records
FROM processed_tweets
GROUP BY month, risk_level
ORDER BY month, risk_level;
"""

print("MONTHLY RISK LEVEL ANALYSIS")
print("=" * 65)

cursor.execute(query)

for row in cursor.fetchall():
    print(f"{row[0]} | {row[1]} | {row[2]}")

connection.close()

print("\nMonthly risk analysis completed!")
