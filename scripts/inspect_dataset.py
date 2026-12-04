
import pandas as pd
import os

# Dataset folder
data_folder = "data/raw"

# CSV filenames
files = [
    "food_security_tweets_malaysia.csv",
    "food_security_processed_data.csv"
]

# Inspect both datasets
for file in files:

    file_path = os.path.join(data_folder, file)

    print("\n" + "=" * 60)
    print("DATASET:", file)
    print("=" * 60)

    # Read CSV
    df = pd.read_csv(file_path)

    # Number of rows and columns
    print("\nDATASET DIMENSIONS")
    print("Rows:", df.shape[0])
    print("Columns:", df.shape[1])

    # Column names
    print("\nCOLUMN NAMES")
    print(df.columns.tolist())

    # Data types
    print("\nDATA TYPES")
    print(df.dtypes)

    # First five records
    print("\nFIRST FIVE RECORDS")
    print(df.head())

    # Dataset information
    print("\nDATASET INFORMATION")
    df.info()
