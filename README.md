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



---

## 12. Team Contribution - Member 3: R Text Mining and Sentiment Classification

### Overview

Member 3 implemented the R-based text mining and sentiment classification pipeline using the shared modelling dataset prepared by Member 2. The implementation includes dataset validation, text tokenisation, TF-IDF feature extraction, Logistic Regression, Multinomial Naive Bayes, performance evaluation, visualisation and computational runtime benchmarking.

### Shared Dataset Configuration

| Component | Value |
|---|---:|
| Total modelling records | 646 |
| Training records | 516 |
| Testing records | 130 |
| Negative records | 279 |
| Positive records | 367 |
| Training negative records | 223 |
| Training positive records | 293 |
| Testing negative records | 56 |
| Testing positive records | 74 |
| Split seed | 42 |
| Shared stopwords | 699 |
| TF-IDF features | 2,557 |

The existing train-test split prepared by Member 2 was retained without additional random splitting. Dataset integrity was verified using MD5 checksums, and no overlapping record IDs or duplicate texts were identified between the training and testing sets.

### Text Mining and Feature Extraction

- Applied English unigram tokenisation.
- Removed stopwords while preserving relevant negation terms.
- Constructed the vocabulary using training documents only.
- Assigned zero-based feature indices for R and Spark compatibility.
- Calculated term frequency using raw token counts.
- Calculated IDF using ln((N + 1) / (DF + 1)).
- Applied training-derived vocabulary and IDF weights to testing documents.
- Constructed sparse TF-IDF matrices without additional normalisation.
- Excluded metadata and sentiment-label-derived features.

The resulting training matrix contained 516 records and 2,557 features, while the testing matrix contained 130 records and the same 2,557 features.

### Classification Models

#### Logistic Regression

- Implementation: glmnet
- Classification type: Binary
- Regularisation: L2 Ridge
- Alpha: 0
- Lambda: 0.01
- Additional standardisation: Disabled
- Intercept: Enabled
- Classification threshold: 0.5
- Positive prediction rule: Probability greater than 0.5

#### Multinomial Naive Bayes

- Implementation: Custom sparse-matrix-based R classifier
- Model type: Multinomial
- Laplace smoothing: 1
- Class priors: Laplace-smoothed training class frequencies
- Features: Non-negative TF-IDF weights
- Prediction rule: Maximum class log-score
- Tie handling: Negative class

Both models were trained using fixed configurations without hyperparameter tuning on the held-out testing set.

### Model Performance Results

| Model | Accuracy | Macro Precision | Macro Recall | Macro F1-score |
|---|---:|---:|---:|---:|
| Logistic Regression | 65.38% | 64.87% | 65.03% | 64.92% |
| Multinomial Naive Bayes | 58.46% | 57.50% | 57.43% | 57.45% |
| Majority-Class Baseline | 56.92% | 28.46% | 50.00% | 36.27% |

Logistic Regression achieved the highest classification performance among the evaluated R models.

### Confusion Matrix Results

| Model | TN | FP | FN | TP | Correct | Incorrect |
|---|---:|---:|---:|---:|---:|---:|
| Logistic Regression | 35 | 21 | 24 | 50 | 85 | 45 |
| Multinomial Naive Bayes | 28 | 28 | 26 | 48 | 76 | 54 |

Both models were evaluated using the same 130 held-out testing records.

### Runtime Benchmarking

Computational runtime was measured separately for:

1. TF-IDF feature construction.
2. Model training.
3. Testing-set prediction.

Repeated execution batches were used to improve timing resolution. Median elapsed time was calculated across three measured trials.

Total workflow runtime was estimated as the sum of feature construction, training and prediction times.

Warm-up executions, package loading, file input/output, external evaluation and visualisation generation were excluded.

Actual runtime results are available in:

- `outputs/member3/r_runtime.csv`
- `outputs/member3/r_runtime_summary.csv`
- `outputs/member3/r_runtime_batch_details.csv`
- `outputs/member3/r_runtime_methodology.txt`
- `outputs/member3/r_environment.txt`

Runtime comparisons with Spark should account for hardware, execution mode, caching and optimisation differences.

### R Packages and Dependencies

The implementation was developed and tested using R 4.6.1.

Required packages:

- readr
- dplyr
- tidyr
- tidytext
- stringr
- stringi
- Matrix
- glmnet
- ggplot2

RStudio is recommended as an optional development environment.

### Execution Instructions

Open R or RStudio from the repository root directory.

Ensure the following shared dataset files are available:

- `data/final_model_dataset.csv`
- `data/split_ids.csv`

Install the required R packages:

    install.packages(c(
      "readr",
      "dplyr",
      "tidyr",
      "tidytext",
      "stringr",
      "stringi",
      "Matrix",
      "glmnet",
      "ggplot2"
    ))

Execute the Member 3 script:

    source("scripts/03_member3_R_models.R")

The script automatically generates model outputs and visualisations.

The complete modelling run also generates trained model objects and sparse feature matrices as RDS files. The trained model objects and sparse TF-IDF matrices are included in outputs/member3/ and can also be regenerated by executing the main R modelling script.

### Member 3 Project Structure

    scripts/
    └── 03_member3_R_models.R

    outputs/
    └── member3/
        ├── dataset_version.csv
        ├── stopwords.csv
        ├── vocabulary.csv
        ├── idf_weights.csv
        ├── tfidf_sample.csv
        ├── r_metrics.csv
        ├── r_class_metrics.csv
        ├── r_predictions.csv
        ├── r_confusion_matrices.csv
        ├── r_baseline_comparison.csv
        ├── r_runtime.csv
        ├── r_runtime_summary.csv
        ├── r_runtime_batch_details.csv
        ├── r_runtime_methodology.txt
        ├── r_environment.txt
        └── Other model and validation outputs

    visualisations/
    └── member3/
        ├── r_confusion_lr.png
        ├── r_confusion_nb.png
        ├── r_performance_comparison.png
        ├── r_per_class_comparison.png
        ├── r_baseline_comparison.png
        ├── r_tfidf.png
        ├── r_lr_coefficients.png
        ├── r_nb_feature_analysis.png
        └── r_runtime_comparison.png

### Reproducibility and Validation

- Verified shared dataset and split integrity using MD5 checksums.
- Verified training-only vocabulary and IDF construction.
- Verified training and testing feature alignment.
- Verified model prediction consistency.
- Reconstructed evaluation metrics from exported predictions.
- Verified shared R-Spark runtime export schema.
- Generated nine publication-quality PNG figures.

### Limitations

The final modelling dataset contains only 646 records following geographical and topic relevance filtering.

The sentiment labels were inherited from the supplied dataset and should not be interpreted as independently verified ground truth.

Keyword-based filtering, language variation, translation inaccuracies, contextual ambiguity and out-of-vocabulary terms may affect classification performance.

Small-dataset runtime measurements do not establish large-scale computational scalability.

### Member 4 Integration

The shared R results, vocabulary, IDF weights, prediction files, runtime measurements and technical configurations were prepared for Member 4's Spark MLlib implementation.

Both platforms should use identical dataset versions, split IDs, feature definitions and evaluation metrics for a meaningful comparison.


### Saved Model Objects and Feature Matrices

The following saved R objects are included to support reproducibility
and further analysis without repeating model training:

- `outputs/member3/r_lr_model.rds`
- `outputs/member3/r_nb_model.rds`
- `outputs/member3/x_train_tfidf.rds`
- `outputs/member3/x_test_tfidf.rds`

The training and testing matrices contain 516 and 130 records,
respectively, with 2,557 common TF-IDF features.

### Additional Misclassification Analysis

The additional analysis script validates the saved model objects,
reproduces the original test predictions and compares classification
errors across the same 130 testing records.

Run the following from the repository root in R:

    source("scripts/03_member3_error_analysis.R")

Generated outputs:

- `outputs/member3/r_error_summary.csv`
- `outputs/member3/r_error_agreement.csv`

The analysis uses the existing trained models and testing predictions.
No model retraining or additional dataset splitting is performed.

### Implementation Evidence

All 45 Member 3 implementation screenshots are available in:

- `screenshots/member3/`

The screenshots document environment setup, dataset validation,
text mining, TF-IDF construction, classification, performance
evaluation, runtime benchmarking and GitHub integration.

The nine generated analytical figures are available in:

- `visualisations/member3/`



## 13. Team Contribution -- Member 4: Apache Spark Implementation

Member 4 implemented the Apache Spark sentiment-classification workflow and compared its results with Member 3's R implementation. The work covers Spark environment configuration, text preprocessing, TF-IDF feature construction, Logistic Regression, custom Multinomial Naive Bayes, model evaluation, runtime benchmarking, visualisation and the comparison dashboard.

The implementation reuses the shared modelling dataset and predefined train-test split prepared by the group. No new train-test split was generated.

## Environment and Execution Configuration

The implementation was developed and executed in Google Colab.

| Component | Recorded configuration |
|---|---|
| Python | 3.13.18 |
| Java | OpenJDK 21.0.13.1 |
| Apache Spark | 4.0.5 |
| PySpark | 4.0.5 |
| Execution mode | `local[*]` |
| Operating system | Linux (Google Colab) |
| CPU | Intel Xeon CPU @ 2.20GHz, 2 logical CPU cores |

The experiment used local Spark execution in Google Colab. It was not conducted on a multi-node Spark cluster. Colab runtime storage is temporary; save or download the notebook and required outputs before the runtime is reset.

## Shared Dataset and Train-Test Split

The existing shared dataset and split identifiers were reused to maintain consistency with the R implementation.

| Category | Records |
|---|---:|
| Total dataset | 646 |
| Training set | 516 |
| Testing set | 130 |
| Negative training records | 223 |
| Positive training records | 293 |
| Negative testing records | 56 |
| Positive testing records | 74 |

Record IDs were read and handled as character strings. The predefined split IDs were retained, and no additional random split was generated.

## Text Preprocessing and TF-IDF Feature Construction

The Spark implementation followed the shared tokenisation rules and feature-extraction methodology:

- Converted ASCII uppercase letters to lowercase.
- Normalised curly apostrophes to straight apostrophes.
- Applied the token pattern `[a-z]+(?:'[a-z]+)*`.
- Used the shared stopword list containing 699 terms.
- Preserved protected negation terms and contractions ending in `n't`.
- Did not apply stemming or lemmatisation.
- Constructed the vocabulary using training records only.
- Used a minimum document frequency of 1.
- Ordered vocabulary terms alphabetically.
- Assigned zero-based feature indices.
- Excluded test terms not present in the training vocabulary.
- Retained all original train and test documents.

The final vocabulary contained 2,557 features.

The inverse document frequency was calculated as:

```text
IDF(t) = ln((N + 1) / (DF(t) + 1))
```

TF-IDF values were calculated using raw term frequency multiplied by the training-derived IDF value. No additional vector normalisation was applied. The same training vocabulary and IDF weights were used to transform the testing records.

The generated vocabulary, IDF weights and sample TF-IDF values were checked against the shared reference files supplied for the project.

## Spark Classification Models

### Logistic Regression

Logistic Regression was implemented using the PySpark MLlib `LogisticRegression` estimator.

| Parameter | Configuration |
|---|---:|
| `regParam` | 0.01 |
| `elasticNetParam` | 0.0 |
| `standardization` | `False` |
| `fitIntercept` | `True` |
| `maxIter` | 100000 |
| `tol` | 1e-7 |
| Classification threshold | 0.5 |

The negative class was encoded as `0.0` and the positive class as `1.0`. The positive class was assigned only when its predicted probability was strictly greater than 0.5.

The fitted Spark Logistic Regression model was saved under `models/spark_lr_model/`. Its Spark metadata records the model class, Spark version and fitted parameter configuration.

### Multinomial Naive Bayes

Multinomial Naive Bayes was implemented using custom PySpark DataFrame operations to reproduce Member 3's R methodology. It did **not** use Spark MLlib's built-in `NaiveBayes` estimator.

| Parameter | Configuration |
|---|---|
| Model | Multinomial Naive Bayes |
| Laplace smoothing | 1.0 |
| Classes | Negative and Positive |
| Vocabulary size | 2,557 |

Class priors and smoothed class-conditional feature likelihoods were calculated from the training data. Test-document log scores were calculated using TF-IDF values, log feature likelihoods and class log priors. A stable softmax transformation was used to calculate class probabilities. The class with the higher log score was selected; ties were assigned to the negative class.

The ZIP package contains the Naive Bayes predictions, class priors, feature likelihoods and analysis exports. It does not contain a separately saved Naive Bayes model object; the custom model can be reconstructed from its exported parameters and implementation.

## Model Evaluation Results

Both Spark models were evaluated on the shared 130-record testing set.

### Overall performance

| Model | Accuracy | Macro Precision | Macro Recall | Macro F1-score |
|---|---:|---:|---:|---:|
| Logistic Regression | 65.38% | 64.87% | 65.03% | 64.92% |
| Multinomial Naive Bayes | 58.46% | 57.50% | 57.43% | 57.45% |

### Per-class performance

| Model | Class | Precision | Recall | F1-score | Support |
|---|---|---:|---:|---:|---:|
| Logistic Regression | Negative | 59.32% | 62.50% | 60.87% | 56 |
| Logistic Regression | Positive | 70.42% | 67.57% | 68.97% | 74 |
| Multinomial Naive Bayes | Negative | 51.85% | 50.00% | 50.91% | 56 |
| Multinomial Naive Bayes | Positive | 63.16% | 64.86% | 64.00% | 74 |

### Confusion matrix counts

The class order is negative, then positive.

| Model | True Negative | False Positive | False Negative | True Positive |
|---|---:|---:|---:|---:|
| Logistic Regression | 35 | 21 | 24 | 50 |
| Multinomial Naive Bayes | 28 | 28 | 26 | 48 |

The corresponding R and Spark implementations produced matching reported overall and per-class metrics for each algorithm on the shared test set.

## Runtime Benchmarking

Runtime was measured separately for feature construction, model training and prediction. Three measured trials were recorded for each model on each platform. Each trial's total was calculated by adding its feature-construction, training and prediction times. The reported total is the **median of the three individual trial totals**.

All runtime values below are in seconds.

| Platform | Model | Feature construction | Training | Prediction | Median trial total |
|---|---|---:|---:|---:|---:|
| R | Logistic Regression | 0.435000 | 0.029688 | 0.004531 | **0.470469** |
| Spark | Logistic Regression | 27.732005 | 81.545961 | 3.333594 | **113.524242** |
| R | Multinomial Naive Bayes | 0.435000 | 0.002109 | 0.001348 | **0.438457** |
| Spark | Multinomial Naive Bayes | 27.732005 | 9.637985 | 13.903888 | **50.428927** |

### Total-runtime calculation

For each measured trial:

```text
Trial total = feature construction time + training time + prediction time
```

The final reported total is the median of those individual trial totals. It is **not** calculated by adding the three independently calculated stage medians. Feature construction is shared by the two model workflows within the same platform and trial, and is counted once in each model's workflow total.

The feature-construction, training and prediction columns in the table show the median of each stage across its three trials. The median trial total is calculated separately from the three trial-level totals. Consequently, the three displayed stage medians may not sum exactly to the displayed median trial total. The stacked runtime visualisation stacks the stage medians and annotates the separately calculated median trial total; interpret the annotation as the reported total rather than as the exact sum of the displayed bar segments.

The runtime exports include:

- `datasets/r_spark_runtime_trials.csv` — combined individual R and Spark trial measurements.
- `datasets/spark_runtime_trials.csv` — Spark-only trial measurements.
- `datasets/spark_runtime_summary.csv` — Spark median, minimum, maximum and standard-deviation summaries.
- `datasets/runtime_comparison.csv` — consolidated four-row R-versus-Spark runtime comparison, with stage medians and the median of trial totals.

### Timing methodology and limitations

The R implementation used calibrated repeated batches measured with `proc.time()`. Spark used `time.perf_counter()` and materialised lazy operations through Spark actions before stopping the relevant timers. Warm-up and calibration executions, file import/export, plot generation and external metric calculation were excluded according to the recorded timing procedures.

The timing procedures and execution environments differed between R and Spark. R ran locally on Windows, while Spark ran in Google Colab using local execution. Therefore, the results should be interpreted in the context of the recorded hardware, software and measurement methodology. They are not a universal benchmark of R against Spark.

The dataset contains only 646 records. These results do not demonstrate Spark performance on a larger dataset or a distributed cluster.

## R-versus-Spark Comparison

The comparison covered:

1. Overall predictive performance using accuracy, macro precision, macro recall and macro F1-score.
2. Per-class precision, recall and F1-score for negative and positive sentiment.
3. Confusion matrices and the distribution of correct and incorrect predictions.
4. Runtime for feature construction, model training and prediction.
5. Feature-level interpretation of Logistic Regression coefficients and Naive Bayes log-likelihood differences.

The corresponding R and Spark implementations produced matching reported overall and per-class evaluation metrics for each algorithm on the shared test set. This establishes agreement at the reported metric level; it should not be described as proof of identical record-level predictions unless the prediction files are compared by record ID.

R recorded shorter runtimes under the measured small-dataset experimental conditions. Spark incurred additional execution and materialisation overhead in the local Colab environment. The local Spark timing results should not be generalised to distributed Spark deployments.

## Model Feature Analysis

Logistic Regression feature analysis examined the learned model coefficients. Coefficient values indicate the direction and strength of feature associations within the fitted model; they do not establish causal relationships.

Naive Bayes feature analysis examined the difference between the positive-class and negative-class log feature probabilities. Positive log-likelihood differences indicate a stronger association with the positive class, while negative differences indicate a stronger association with the negative class.

The R and Spark feature-analysis outputs were prepared for side-by-side comparison.

## Project Folder Structure and Generated Outputs

The latest Member 4 ZIP package uses the following structure:

```text
Member4_Spark/
├── dashboard.html
├── datasets/
│   ├── comparison_metrics.csv
│   ├── confusion_matrix_comparison.csv
│   ├── runtime_comparison.csv
│   ├── r_spark_runtime_trials.csv
│   ├── spark_runtime_trials.csv
│   ├── spark_runtime_summary.csv
│   ├── spark_class_metrics_complete.csv
│   ├── Spark prediction and model-analysis exports
│   └── Spark CSV output directories and part files
├── member3_r/
│   └── Member3_R_Handover/
│       ├── READ_ME_MEMBER4.txt
│       ├── outputs/
│       ├── scripts/
│       └── visualisations/
├── models/
│   └── spark_lr_model/
│       ├── data/
│       └── metadata/
└── visualisations/
    ├── EDA figures
    ├── four-model comparison figures
    ├── runtime comparison figures
    ├── Spark Logistic Regression coefficients
    └── Spark Naive Bayes feature analysis
```

The `datasets/` directory contains exported predictions, overall and per-class evaluation metrics, confusion matrix data, runtime trials and summaries, TF-IDF-related exports and model-analysis data.

The `models/spark_lr_model/` directory contains the saved Spark Logistic Regression model. The custom Naive Bayes implementation is represented by its exported parameters and results rather than a separately saved model object.

The `visualisations/` directory contains exploratory analysis and model-comparison figures. The dashboard embeds the figures used in its 12 labelled sections.

Spark CSV output directories may contain `part-*.csv` files, `_SUCCESS` markers and checksum metadata. Preserve the complete Spark output directory when its contents are required; do not treat the zero-byte `_SUCCESS` markers as empty model results.

## Running the Implementation

The Member 4 Apache Spark implementation is provided as a Jupyter Notebook:

```text
scripts/Member4_Spark.ipynb
```

### Dependencies

The notebook's explicit package-installation command is:

```python
%pip install -q pyspark
```

The notebook also uses Python standard-library modules and the following Python packages: `pandas`, `numpy` and `matplotlib`. These are available in the recorded Google Colab environment used for the run. If they are not available in another environment, install them with:

```bash
python -m pip install pandas numpy matplotlib pyspark==4.0.5
```

The recorded run used Python 3.13.18, OpenJDK 21.0.13.1, Apache Spark 4.0.5 and PySpark 4.0.5. Check the installed versions before execution; a different environment may produce different results or require compatibility adjustments. The notebook creates a Spark session with `local[*]`.

### Required handover files and upload instructions

Before running the data-loading and modelling sections, prepare the files handed over by the earlier group members. In Google Colab, **Cell 5** contains the upload prompt:

```python
from google.colab import files

uploaded = files.upload()
```

Run this cell and select the required files from your computer. The upload dialog allows multiple files to be selected in one operation. Upload the following files (the names below are the expected names used by the notebook and its later processing cells):

| File to upload | Purpose / source |
|---|---|
| `final_model_dataset.csv` | Final shared modelling dataset prepared by the earlier data-preparation stage. |
| `split_ids.csv` | The fixed training/testing record assignments. Do not generate a new split. |
| `stopwords.csv` | Shared stopword list used by the agreed tokenisation procedure. |
| `vocabulary.csv` | Training-only ordered vocabulary and feature indices supplied in the handover. |
| `idf_weights.csv` | Training-derived IDF values supplied in the handover. |
| `tfidf_sample.csv` | Reference TF-IDF sample used to validate feature construction. |
| `Member3_R_Handover.zip` | Member 3's R handover package, including the R outputs, metrics, runtime measurements and visualisations used for the R-versus-Spark comparison. |
| `monthly_tweet_volume.png` | EDA visualisation supplied for the final comparison/dashboard. |
| `sentiment_distribution.png` | EDA visualisation supplied for the final comparison/dashboard. |
| `top_20_frequent_words.png` | EDA visualisation supplied for the final comparison/dashboard. |

The six CSV files are checked by **Cell 6**. Make sure each is reported as `FOUND` before proceeding. The Member 3 ZIP is extracted by a later notebook cell into the Member 3 handover folder. The three PNG files are used by the visualisation/dashboard preparation steps. Keep the filenames unchanged; if a file has a different name, rename it to the expected name before uploading.

The screenshot below illustrates the files to select in the Colab upload prompt. The actual file picker and folder location may differ depending on where the files are stored on your computer.

### Execution sequence

To reproduce the workflow in Google Colab:

1. Open the Member 4 notebook in Google Colab.
2. Run the environment/version checks and the PySpark installation cell.
3. Run **Cell 5** and upload all ten files listed above. Select the six CSV files, `Member3_R_Handover.zip` and the three EDA PNG images together.
4. Run **Cell 6** and confirm that all six required CSV files are detected. If any file is missing, upload it before continuing. Also confirm that the ZIP and PNG files appear in the uploaded-file listing.
5. Continue through the notebook cells sequentially. The Member 3 handover ZIP is extracted by the notebook's extraction step; do not manually create a different train-test split or replace the supplied handover outputs.
6. Allow the notebook to complete preprocessing, TF-IDF construction, model training, prediction, evaluation, runtime benchmarking, visualisation and dashboard export.
7. Check that the expected CSV files and figures have been generated and that the dashboard opens successfully.
8. Save or download the generated outputs before the Colab runtime is reset.

The implementation reuses the existing shared dataset and predefined train-test split. No additional dataset splitting is performed. Record IDs must remain strings.

## Main Findings

- Logistic Regression achieved higher predictive performance than Multinomial Naive Bayes on the shared testing set.
- The corresponding R and Spark implementations produced matching reported overall and per-class evaluation metrics.
- R recorded shorter runtimes in the measured experiment on the small dataset.
- Spark incurred additional execution and materialisation overhead in the local Colab environment.
- Further experiments using larger datasets and a distributed Spark cluster would be required to evaluate Spark scalability.

## Limitations

The modelling dataset contains 646 records, and the Spark runtime experiment was conducted using local execution. The measured runtime results do not establish performance at larger scale or on a multi-node cluster.

The sentiment labels are inherited from the shared dataset and should not be treated as independently verified ground truth. Classification results are also dependent on the shared preprocessing rules, vocabulary and feature representation.

The R and Spark implementations use different software environments and timing procedures. The results should therefore be interpreted as outcomes of this particular experiment rather than a general performance ranking of the platforms.
