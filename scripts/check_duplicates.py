
import pandas as pd

file_path = "data/raw/food_security_tweets_malaysia.csv"
df = pd.read_csv(file_path)

print("DUPLICATE ID ANALYSIS")
print("=" * 50)

print("Total records:", len(df))
print("Unique tweet IDs:", df["ID"].nunique())
print("Duplicate tweet IDs:", df["ID"].duplicated().sum())

print("\nRepeated ID records:")
print(df[df["ID"].duplicated(keep=False)].head(10))
