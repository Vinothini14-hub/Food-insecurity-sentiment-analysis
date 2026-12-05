# Food Insecurity Sentiment Analysis

A Big Data Analysis project that explores food insecurity discussions through sentiment analysis, data processing, SQL database management, and data-driven insights.

## 1. Project Overview

This project analyses food insecurity-related social media data to understand public sentiment, identify recurring food insecurity topics, and examine patterns in the dataset over time.

The project uses Python, Pandas, and SQLite to process, organise, store, and analyse structured data.

## 2. Project Objectives

- Collect and organise food insecurity-related datasets.
- Inspect dataset structures and assess data quality.
- Identify missing values and duplicate records.
- Store raw and processed datasets in an SQLite database.
- Perform SQL-based analysis of sentiment, risk levels, and assigned topics.
- Examine monthly trends in the dataset.

## 3. Dataset Information

**Dataset source:** [Hugging Face – Food Insecurity Sentiment Analysis Dataset](https://huggingface.co/datasets/haoxianc/dhaouadiibtihel98_sentiment-analysis-for-food-insecurity)

Two CSV datasets are used:

| Dataset | Records | Columns |
|---|---:|---:|
| Raw dataset | 75,336 | 5 |
| Processed dataset | 34,103 | 11 |

### Raw dataset columns

- Datetime
- ID
- Username
- Text
- Location

### Processed dataset columns

- Datetime
- Username
- Text
- Location
- translated_Text
- Cleaned_Text
- sentiment_score
- sentiment_label
- risk_level
- assigned_topic
- risk_score

## 4. Team Contribution – Member 1: Data Engineer

Responsible for data collection, data preparation, database development, and data ingestion.

### Responsibilities

**Data Collection and Handling**
- Retrieved and organised raw and processed CSV datasets.
- Used Python and Pandas to load and inspect datasets.
- Examined dataset structures, columns, and data types.

**Data Quality Assessment**
- Checked missing values and duplicate records.
- Investigated repeated tweet IDs.
- Examined data completeness and potential data integrity limitations.

**Database Development**
- Designed and implemented an SQLite database.
- Created `raw_tweets` and `processed_tweets` tables.
- Imported both CSV datasets into the database.
- Verified database records and storage types.

**SQL Data Analysis**
- Analysed sentiment distribution.
- Examined assigned risk-level distribution.
- Identified the most frequent food insecurity topics.
- Analysed sentiment scores.
- Investigated monthly record, sentiment, and risk-level patterns.

## 5. Technologies Used

- **Python** – Data processing and analysis
- **Pandas** – Dataset inspection and manipulation
- **SQLite** – Relational database management
- **SQL** – Data retrieval and analytical queries
- **Git and GitHub** – Version control and project repository
- **Visual Studio Code** – Development environment

## 6. Project Structure

```text
food-insecurity-sentiment-analysis/
│
├── data/
│   ├── raw/
│   │   ├── food_security_tweets_malaysia.csv
│   │   └── food_security_processed_data.csv
│   ├── database/
│   │   └── food_insecurity.db
│   ├── final_model_dataset.csv
│   └── split_ids.csv
│
├── scripts/
│   ├── inspect_dataset.py
│   ├── check_data_quality.py
│   ├── check_duplicates.py
│   ├── analyze_repeated_ids.py
│   ├── create_database.py
│   ├── verify_database.py
│   ├── check_tweet_id.py
│   ├── sql_analysis.py
│   ├── advanced_sql_analysis.py
│   ├── sentiment_score_analysis.py
│   ├── monthly_data_analysis.py
│   ├── monthly_sentiment_analysis.py
│   └── monthly_risk_analysis.py
│
├── 02_preprocessing_eda/
│   └── 02_member2_preprocessing.R
│
├── outputs/
│   ├── cleaning_audit.csv
│   ├── label_mapping.csv
│   └── split_summary.csv
│
├── visualisations/
│   ├── eda_01.png
│   ├── eda_02.png
│   └── eda_03.png
│
├── documentation/
│   ├── eda_notes.txt
│   ├── filtering_justification.txt
│   └── tweet_relevance_review.csv
│
├── screenshots/
├── .gitignore
└── README.md
```

## 7. Database Information

The SQLite database is named `food_insecurity.db`.

It contains two tables:

| Table | Description |
|---|---|
| `raw_tweets` | Stores the original raw dataset |
| `processed_tweets` | Stores the processed dataset with sentiment, risk, and topic labels |

Database record counts:

- Raw tweets: 75,336
- Processed tweets: 34,103

## 8. Key Analytical Findings

Based on the processed dataset:

### Sentiment distribution

| Sentiment | Records |
|---|---:|
| Negative | 20,367 |
| Positive | 9,404 |
| Very positive | 2,739 |
| Very negative | 1,593 |

### Risk-level distribution

| Risk level | Records |
|---|---:|
| Medium | 19,539 |
| Low | 12,143 |
| High | 2,421 |

### Most frequent topic

**Daily Hunger Struggles** – 13,878 records.

These findings describe the labels and patterns present in the supplied dataset; they should not be interpreted as independently verified assessments of individuals.

## 9. How to Run the Project

Clone the repository:

```bash
git clone https://github.com/Vinothini14-hub/Food-insecurity-sentiment-analysis.git
```

Navigate into the project folder:

```bash
cd Food-insecurity-sentiment-analysis
```

Create a virtual environment:

```bash
python3 -m venv .venv
```

Activate it:

```bash
source .venv/bin/activate
```

Install the required libraries:

```bash
pip install pandas
```

Run a dataset inspection script:

```bash
python scripts/inspect_dataset.py
```

Create the SQLite database:

```bash
python scripts/create_database.py
```

Run SQL analysis:

```bash
python scripts/sql_analysis.py
```

## 10. Repository

**GitHub:** [Food Insecurity Sentiment Analysis](https://github.com/Vinothini14-hub/Food-insecurity-sentiment-analysis)

---

*Big Data Analysis – Group Project*

## 11. Team Contribution – Member 2: Data Preprocessing and EDA

### Preprocessing Methodology

- Imported 34,103 processed records using R.
- Assigned unique record IDs before filtering.
- Applied Malaysia relevance filtering using location and tweet content, retaining 8,402 records.
- Applied English and Malay food insecurity and affordability keywords, retaining 648 records.
- Removed empty text and duplicate records, resulting in 646 records.
- Normalised text by converting to lowercase, removing URLs and mentions, and standardising whitespace while preserving negation.
- Combined negative and very negative labels into negative, and positive and very positive labels into positive.

### Final Dataset

| Category | Records |
|---|---:|
| Positive | 367 |
| Negative | 279 |
| Total | 646 |
| Training | 516 |
| Testing | 130 |

A stratified 80:20 train-test split was generated using seed 42. No overlapping record IDs were found between the training and testing sets.

### R Packages and Dependencies

- R 4.4.0
- tidyverse
- tidytext
- lubridate
- RStudio (optional IDE)

### Execution Instructions

Open R or RStudio from the repository root directory. Install the required packages:

```r
install.packages(c("tidyverse", "tidytext", "lubridate"))
```

Run the preprocessing script:

```r
source("02_preprocessing_eda/02_member2_preprocessing.R")
```

### Generated Outputs

- `data/final_model_dataset.csv`
- `data/split_ids.csv`
- `outputs/cleaning_audit.csv`
- `outputs/label_mapping.csv`
- `outputs/split_summary.csv`
- `visualisations/eda_01.png`
- `visualisations/eda_02.png`
- `visualisations/eda_03.png`
- `documentation/eda_notes.txt`
- `documentation/filtering_justification.txt`

### Limitations

Keyword-based filtering may exclude relevant tweets or retain irrelevant tweets. Location information and translations may be inaccurate. Sentiment labels are inherited from the supplied dataset and are not independently verified ground truth.

### Tweet Relevance Review

A relevance review was conducted on 60 randomly selected tweets, consisting of 30 retained and 30 excluded records, using seed 42. The reviewer confirmed the classifications using AI-assisted suggestions.

The findings support the filtering approach while highlighting limitations in geographical and topic relevance. The sample does not establish the accuracy of the entire dataset.

Review log: `documentation/tweet_relevance_review.csv`

The final dataset of 646 records and the existing train-test split remain unchanged. Members 3 and 4 should use the same shared dataset and split IDs for consistent model evaluation.
