
import sqlite3

connection = sqlite3.connect("data/database/food_insecurity.db")
cursor = connection.cursor()

print("ADVANCED SQL ANALYSIS")
print("=" * 55)

# 1. Average sentiment score
print("\n1. AVERAGE SENTIMENT SCORE")

cursor.execute("""
    SELECT ROUND(AVG(sentiment_score), 4)
    FROM processed_tweets
""")

print("Average:", cursor.fetchone()[0])

# 2. Highest frequency topic
print("\n2. MOST COMMON TOPIC")

cursor.execute("""
    SELECT assigned_topic, COUNT(*) AS total
    FROM processed_tweets
    GROUP BY assigned_topic
    ORDER BY total DESC
    LIMIT 1
""")

print(cursor.fetchone())

# 3. High-risk records by topic
print("\n3. HIGH-RISK RECORDS BY TOPIC")

cursor.execute("""
    SELECT assigned_topic, COUNT(*) AS total
    FROM processed_tweets
    WHERE risk_level = 'High'
    GROUP BY assigned_topic
    ORDER BY total DESC
""")

for row in cursor.fetchall():
    print(row)

connection.close()

print("\nAdvanced SQL analysis completed!")
