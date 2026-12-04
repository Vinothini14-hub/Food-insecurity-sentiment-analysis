
import sqlite3

connection = sqlite3.connect("data/database/food_insecurity.db")

query = """
SELECT
    sentiment_label,
    COUNT(*) AS total_records,
    ROUND(AVG(sentiment_score), 4) AS average_score,
    ROUND(MIN(sentiment_score), 4) AS minimum_score,
    ROUND(MAX(sentiment_score), 4) AS maximum_score
FROM processed_tweets
GROUP BY sentiment_label
ORDER BY average_score DESC;
"""

print("SENTIMENT SCORE ANALYSIS")
print("=" * 65)

cursor = connection.cursor()
cursor.execute(query)

print(
    f"{'Sentiment':<18}"
    f"{'Records':<12}"
    f"{'Average':<12}"
    f"{'Minimum':<12}"
    f"{'Maximum':<12}"
)

for row in cursor.fetchall():
    print(
        f"{row[0]:<18}"
        f"{row[1]:<12}"
        f"{row[2]:<12}"
        f"{row[3]:<12}"
        f"{row[4]:<12}"
    )

connection.close()

print("\nAnalysis completed!")
