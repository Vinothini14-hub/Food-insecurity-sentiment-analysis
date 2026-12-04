
import pandas as pd

df = pd.read_csv("data/raw/food_security_tweets_malaysia.csv")

repeated = df[df["ID"].duplicated(keep=False)]

print("REPEATED ID INVESTIGATION")
print("=" * 50)

print("Repeated rows:", len(repeated))
print("Unique repeated IDs:", repeated["ID"].nunique())

print("\nNumber of different texts per repeated ID:")
text_counts = repeated.groupby("ID")["Text"].nunique()
print(text_counts.value_counts().sort_index())

print("\nExample of one repeated ID:")
example_id = repeated["ID"].iloc[0]
print(repeated[repeated["ID"] == example_id].to_string(index=False))
