
import pandas as pd
import os

# Dataset directory
data_folder = "data/raw"

# CSV files
files = [
    "food_security_tweets_malaysia.csv",
    "food_security_processed_data.csv"
]

for file in files:

    file_path = os.path.join(data_folder, file)

    print("\n" + "=" * 65)
    print("DATA QUALITY REPORT:", file)
    print("=" * 65)

    df = pd.read_csv(file_path)

    # 1. Dataset dimensions
    print("\n1. DATASET DIMENSIONS")
    print("Rows:", df.shape[0])
    print("Columns:", df.shape[1])

    # 2. Missing values
    print("\n2. MISSING VALUES")
    missing = df.isnull().sum()

    print(missing)
    print("Total missing values:", missing.sum())

    # 3. Duplicate records
    print("\n3. DUPLICATE RECORDS")
    duplicates = df.duplicated().sum()

    print("Total duplicate records:", duplicates)

    # 4. Data completeness
    total_cells = df.shape[0] * df.shape[1]
    missing_cells = df.isnull().sum().sum()
    completeness = ((total_cells - missing_cells) / total_cells) * 100

    print("\n4. DATA COMPLETENESS")
    print(f"Completeness: {completeness:.2f}%")

    print("\n" + "=" * 65)

