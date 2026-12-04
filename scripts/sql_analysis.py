
import sqlite3

connection = sqlite3.connect("data/database/food_insecurity.db")
cursor = connection.cursor()

print("SQL DATA ANALYSIS")
print("=" * 55)

# 1. Total records
print("\n1. TOTAL DATASET RECORDS")

for table in ["raw_tweets", "processed_tweets"]:
    cursor.execute(f"SELECT COUNT(*) FROM {table}")
    print(table, ":", cursor.fetchone()[0])

# 2. Sentiment distribution
print("\n2. SENTIMENT DISTRIBUTION")

cursor.execute("""
    SELECT sentiment_label, COUNT(*)
    FROM processed_tweets
    GROUP BY sentiment_label
    ORDER BY COUNT(*) DESC
""")

for row in cursor.fetchall():
    print(row)

# 3. Risk level distribution
print("\n3. RISK LEVEL DISTRIBUTION")

cursor.execute("""
    SELECT risk_level, COUNT(*)
    FROM processed_tweets
    GROUP BY risk_level
    ORDER BY COUNT(*) DESC
""")

for row in cursor.fetchall():
    print(row)

# 4. Topic distribution
print("\n4. TOPIC DISTRIBUTION")

cursor.execute("""
    SELECT assigned_topic, COUNT(*)
    FROM processed_tweets
    GROUP BY assigned_topic
    ORDER BY COUNT(*) DESC
""")

for row in cursor.fetchall():
    print(row)

connection.close()

print("\nSQL analysis completed!")

