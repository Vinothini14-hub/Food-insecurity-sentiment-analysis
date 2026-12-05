

# SECTION 1: Load Required Packages

library(readr)
library(dplyr)
library(tidyr)
library(tidytext)
library(stringr)
library(stringi)
library(Matrix)
library(glmnet)
library(ggplot2)

set.seed(42)

# SECTION 2: Configure File Paths

dataset_path <- "data/final_model_dataset.csv"
split_path <- "data/split_ids.csv"
output_dir <- "outputs/member3"

dir.create(
  output_dir,
  recursive = TRUE,
  showWarnings = FALSE
)

stopifnot(file.exists(dataset_path))
stopifnot(file.exists(split_path))

# SECTION 3: Import Dataset

data <- read_csv(
  dataset_path,
  col_types = cols(.default = col_character()),
  show_col_types = FALSE
)

split_ids <- read_csv(
  split_path,
  col_types = cols(.default = col_character()),
  show_col_types = FALSE
)

cat("\nDataset dimensions:\n")
print(dim(data))

cat("\nDataset column names:\n")
print(names(data))

cat("\nDataset structure:\n")
str(data, give.attr = FALSE, vec.len = 0)

cat("\nDataset imported successfully!\n")

# SECTION 4: Dataset Quality Validation

required_columns <- c(
  "record_id",
  "text",
  "label",
  "split"
)

stopifnot(
  all(required_columns %in% names(data))
)

cat("\nMissing values:\n")
print(colSums(is.na(data)))

cat("\nDuplicate record IDs:\n")
print(sum(duplicated(data$record_id)))

cat("\nDuplicate cleaned texts:\n")
print(sum(duplicated(data$text)))

cat("\nEmpty text records:\n")
print(sum(trimws(data$text) == "", na.rm = TRUE))

cat("\nSentiment distribution:\n")
print(table(data$label))

stopifnot(
  nrow(data) == 646,
  !anyNA(data),
  !anyDuplicated(data$record_id),
  !anyDuplicated(data$text),
  all(nzchar(trimws(data$record_id))),
  all(nzchar(trimws(data$text))),
  setequal(data$label, c("negative", "positive")),
  setequal(data$split, c("train", "test"))
)

cat("\nDataset quality validation PASSED.\n")

# SECTION 5: Shared Train/Test Split Validation

stopifnot(
  all(c("record_id", "split") %in% names(split_ids)),
  nrow(split_ids) == nrow(data),
  !anyNA(split_ids$record_id),
  !anyNA(split_ids$split),
  !anyDuplicated(split_ids$record_id),
  setequal(data$record_id, split_ids$record_id)
)

split_check <- split_ids$split[
  match(data$record_id, split_ids$record_id)
]

stopifnot(
  identical(data$split, split_check)
)

train_data <- data %>%
  filter(split == "train")

test_data <- data %>%
  filter(split == "test")

cat("\nTraining records:", nrow(train_data), "\n")
cat("Testing records:", nrow(test_data), "\n")

cat("\nClass distribution by split:\n")
print(table(data$label, data$split))

id_overlap <- intersect(
  train_data$record_id,
  test_data$record_id
)

text_overlap <- intersect(
  train_data$text,
  test_data$text
)

cat("\nOverlapping IDs:", length(id_overlap), "\n")
cat("Overlapping texts:", length(text_overlap), "\n")

stopifnot(
  nrow(train_data) == 516,
  nrow(test_data) == 130,
  length(id_overlap) == 0,
  length(text_overlap) == 0,
  sum(train_data$label == "negative") == 223,
  sum(train_data$label == "positive") == 293,
  sum(test_data$label == "negative") == 56,
  sum(test_data$label == "positive") == 74
)

cat("\nShared train/test split validation PASSED.\n")

# SECTION 6: Export Dataset Validation Results

validation_summary <- data.frame(
  Metric = c(
    "Total records",
    "Total columns",
    "Training records",
    "Testing records",
    "Positive records",
    "Negative records",
    "Missing values",
    "Duplicate IDs",
    "Duplicate texts",
    "Overlapping train/test IDs",
    "Overlapping train/test texts"
  ),
  Value = c(
    nrow(data),
    ncol(data),
    nrow(train_data),
    nrow(test_data),
    sum(data$label == "positive"),
    sum(data$label == "negative"),
    sum(is.na(data)),
    sum(duplicated(data$record_id)),
    sum(duplicated(data$text)),
    length(id_overlap),
    length(text_overlap)
  )
)

write_csv(
  validation_summary,
  file.path(output_dir, "r_dataset_validation.csv")
)

# Record dataset version using MD5 checksums

dataset_version <- data.frame(
  File = c(dataset_path, split_path),
  MD5 = unname(
    tools::md5sum(c(dataset_path, split_path))
  )
)

write_csv(
  dataset_version,
  file.path(output_dir, "dataset_version.csv")
)

print(validation_summary)
print(dataset_version)

cat("\n====================================\n")
cat("MEMBER 3 DATASET VALIDATION COMPLETE\n")
cat("====================================\n")


# ============================================================
# SECTION 7: Text Mining and Tokenisation
# ============================================================

# Define a shared tokenisation function

token_pattern <- "[a-z]+(?:'[a-z]+)*"

tokenize_words <- function(x) {
  
  x <- stringi::stri_replace_all_fixed(
    x, "\u2019", "'"
  )
  
  x <- chartr(
    "ABCDEFGHIJKLMNOPQRSTUVWXYZ",
    "abcdefghijklmnopqrstuvwxyz",
    x
  )
  
  stringi::stri_extract_all_regex(
    x,
    token_pattern,
    omit_no_match = TRUE
  )
}

# Tokenise training and testing text separately

train_tokens_raw <- train_data %>%
  select(record_id, text) %>%
  tidytext::unnest_tokens(
    term,
    text,
    token = tokenize_words,
    to_lower = FALSE
  ) %>%
  filter(!is.na(term), nzchar(term))

test_tokens_raw <- test_data %>%
  select(record_id, text) %>%
  tidytext::unnest_tokens(
    term,
    text,
    token = tokenize_words,
    to_lower = FALSE
  ) %>%
  filter(!is.na(term), nzchar(term))

cat("\nMEMBER 3 - TEXT TOKENISATION\n")
cat("\nTraining documents:", nrow(train_data), "\n")
cat("Testing documents:", nrow(test_data), "\n")

cat("\nTraining tokens before stopword removal:",
    nrow(train_tokens_raw), "\n")

cat("Testing tokens before stopword removal:",
    nrow(test_tokens_raw), "\n")

cat("\nUnique training terms:",
    n_distinct(train_tokens_raw$term), "\n")

cat("Unique testing terms:",
    n_distinct(test_tokens_raw$term), "\n")

cat("\nTokenisation completed successfully!\n")

# ============================================================
# SECTION 8: Stopword Removal
# ============================================================

# Preserve important sentiment-related negation words

protected_words <- c(
  "no",
  "not",
  "never",
  "nor",
  "neither",
  "cannot",
  "nothing",
  "nobody",
  "none",
  "nowhere",
  "without"
)

# Construct the shared stopword list

shared_stopwords <- tidytext::stop_words %>%
  transmute(term = word) %>%
  distinct() %>%
  filter(
    !term %in% protected_words,
    !grepl("n't$", term)
  ) %>%
  arrange(term, .locale = "C")

# Remove stopwords from training tokens

train_tokens <- train_tokens_raw %>%
  anti_join(shared_stopwords, by = "term")

# Remove stopwords from testing tokens

test_tokens_all <- test_tokens_raw %>%
  anti_join(shared_stopwords, by = "term")

# Verify that protected words are not removed

stopifnot(
  !any(protected_words %in% shared_stopwords$term)
)

cat("\nMEMBER 3 - STOPWORD REMOVAL\n")

cat("\nShared stopword list size:",
    nrow(shared_stopwords), "\n")

cat("\nTraining tokens before removal:",
    nrow(train_tokens_raw), "\n")

cat("Training tokens after removal:",
    nrow(train_tokens), "\n")

cat("Training stopwords removed:",
    nrow(train_tokens_raw) - nrow(train_tokens), "\n")

cat("\nTesting tokens before removal:",
    nrow(test_tokens_raw), "\n")

cat("Testing tokens after removal:",
    nrow(test_tokens_all), "\n")

cat("Testing stopwords removed:",
    nrow(test_tokens_raw) - nrow(test_tokens_all), "\n")

cat("\nRetained negation word frequencies:\n")

print(
  train_tokens %>%
    filter(term %in% protected_words) %>%
    count(term, sort = TRUE)
)

# Export the shared stopword list for Member 4

write_csv(
  shared_stopwords,
  file.path(output_dir, "stopwords.csv")
)

cat("\nStopword removal completed successfully!\n")

# ============================================================
# SECTION 9: Training Vocabulary Construction
# ============================================================

vocabulary <- train_tokens %>%
  group_by(term) %>%
  summarise(
    term_frequency = n(),
    document_frequency = n_distinct(record_id),
    .groups = "drop"
  ) %>%
  arrange(term, .locale = "C") %>%
  mutate(
    feature_index = row_number() - 1L,
    .before = 1
  )

# Validate the training vocabulary

stopifnot(
  nrow(vocabulary) > 0,
  !anyDuplicated(vocabulary$term),
  !anyDuplicated(vocabulary$feature_index),
  all(vocabulary$document_frequency >= 1),
  all(vocabulary$document_frequency <= nrow(train_data)),
  all(vocabulary$term_frequency >=
        vocabulary$document_frequency)
)

cat("\nMEMBER 3 - TRAINING VOCABULARY\n")

cat("\nTraining vocabulary size:",
    nrow(vocabulary), "\n")

cat("\nFirst 10 vocabulary entries:\n")
print(head(vocabulary, 10))

cat("\nTop 10 frequent training terms:\n")

print(
  vocabulary %>%
    arrange(desc(term_frequency)) %>%
    slice_head(n = 10)
)

# Export the ordered training vocabulary

write_csv(
  vocabulary,
  file.path(output_dir, "vocabulary.csv")
)

cat("\nTraining vocabulary constructed successfully!\n")

# ============================================================
# SECTION 10: Out-of-Vocabulary Handling
# ============================================================

# Identify testing terms absent from training vocabulary

oov_tokens <- test_tokens_all %>%
  anti_join(vocabulary, by = "term")

# Keep only terms recognised by the training vocabulary

test_tokens <- test_tokens_all %>%
  semi_join(vocabulary, by = "term")

# Validate vocabulary alignment

stopifnot(
  all(test_tokens$term %in% vocabulary$term),
  nrow(test_tokens_all) ==
    nrow(test_tokens) + nrow(oov_tokens)
)

# Identify documents with no remaining usable tokens

empty_train_docs <- sum(
  !train_data$record_id %in% train_tokens$record_id
)

empty_test_docs <- sum(
  !test_data$record_id %in% test_tokens$record_id
)

oov_rate <- if (nrow(test_tokens_all) > 0) {
  nrow(oov_tokens) / nrow(test_tokens_all) * 100
} else {
  0
}

cat("\nMEMBER 3 - OUT-OF-VOCABULARY ANALYSIS\n")

cat("\nTesting tokens after stopword removal:",
    nrow(test_tokens_all), "\n")

cat("Recognised testing tokens:",
    nrow(test_tokens), "\n")

cat("Out-of-vocabulary tokens:",
    nrow(oov_tokens), "\n")

cat("Unique out-of-vocabulary terms:",
    n_distinct(oov_tokens$term), "\n")

cat("Out-of-vocabulary rate:",
    round(oov_rate, 2), "%\n")

cat("\nTraining documents without usable tokens:",
    empty_train_docs, "\n")

cat("Testing documents without usable tokens:",
    empty_test_docs, "\n")

cat("\nVocabulary alignment validation PASSED.\n")

# ============================================================
# SECTION 11: Export Text Mining Results
# ============================================================

text_mining_summary <- data.frame(
  Metric = c(
    "Training documents",
    "Testing documents",
    "Training tokens before stopword removal",
    "Training tokens after stopword removal",
    "Training stopwords removed",
    "Testing tokens before stopword removal",
    "Testing tokens after stopword removal",
    "Testing stopwords removed",
    "Training vocabulary size",
    "Recognised testing tokens",
    "Out-of-vocabulary tokens",
    "Unique out-of-vocabulary terms",
    "Out-of-vocabulary rate (%)",
    "Training documents without usable tokens",
    "Testing documents without usable tokens",
    "Shared stopword list size"
  ),
  
  Value = c(
    nrow(train_data),
    nrow(test_data),
    nrow(train_tokens_raw),
    nrow(train_tokens),
    nrow(train_tokens_raw) - nrow(train_tokens),
    nrow(test_tokens_raw),
    nrow(test_tokens_all),
    nrow(test_tokens_raw) - nrow(test_tokens_all),
    nrow(vocabulary),
    nrow(test_tokens),
    nrow(oov_tokens),
    n_distinct(oov_tokens$term),
    round(oov_rate, 2),
    empty_train_docs,
    empty_test_docs,
    nrow(shared_stopwords)
  )
)

write_csv(
  text_mining_summary,
  file.path(output_dir, "r_text_mining_summary.csv")
)

# Export shared tokenisation rules

tokenisation_rules <- c(
  "Tokenisation: Unigram",
  paste("Regular expression:", token_pattern),
  "Lowercase: ASCII uppercase to lowercase",
  "Normalise curly apostrophes to straight apostrophes",
  "Stopword list: stopwords.csv",
  "Negation words and contractions preserved",
  "Stemming: None",
  "Lemmatization: None",
  "Minimum document frequency: 1",
  "Vocabulary fitted using training data only",
  "Vocabulary ordering: C locale alphabetical",
  "Feature index: Zero-based",
  "Testing OOV terms excluded",
  "All original train/test records retained"
)

writeLines(
  tokenisation_rules,
  file.path(output_dir, "tokenisation_rules.txt")
)

cat("\nMEMBER 3 - TEXT MINING SUMMARY\n\n")

print(text_mining_summary, row.names = FALSE)

cat("\n====================================\n")
cat("MEMBER 3 TEXT MINING COMPLETE\n")
cat("====================================\n")


# ============================================================
# SECTION 12: Inverse Document Frequency (IDF)
# ============================================================

# Number of training documents

N_train <- nrow(train_data)

# Calculate IDF using the shared R-Spark formula

idf_weights <- vocabulary %>%
  mutate(
    idf = log(
      (N_train + 1) /
        (document_frequency + 1)
    )
  )

# Validate IDF weights

stopifnot(
  nrow(idf_weights) == nrow(vocabulary),
  identical(idf_weights$term, vocabulary$term),
  all(is.finite(idf_weights$idf)),
  all(idf_weights$idf >= 0)
)

cat("\nMEMBER 3 - IDF CALCULATION\n")

cat("\nTraining documents:", N_train, "\n")

cat("Total IDF weights:",
    nrow(idf_weights), "\n")

cat("\nIDF statistical summary:\n")
print(summary(idf_weights$idf))

cat("\nFirst 10 IDF entries:\n")
print(head(idf_weights, 10))

cat("\nIDF weights of selected terms:\n")

print(
  idf_weights %>%
    filter(term %in% c(
      "food", "expensive", "price",
      "not", "prices"
    )) %>%
    select(
      term,
      document_frequency,
      idf
    )
)

# Export IDF weights for Member 4

write_csv(
  idf_weights,
  file.path(output_dir, "idf_weights.csv")
)


# ============================================================
# SECTION 13: Term Counts and TF-IDF Values
# ============================================================

# Calculate raw term counts for training documents

train_term_counts <- train_tokens %>%
  count(record_id, term, name = "tf")

# Calculate raw term counts for testing documents

test_term_counts <- test_tokens %>%
  count(record_id, term, name = "tf")

# Apply training IDF to training term counts

train_tfidf_long <- train_term_counts %>%
  left_join(
    idf_weights %>%
      select(feature_index, term, idf),
    by = "term"
  ) %>%
  mutate(
    tfidf = tf * idf
  )

# Apply the SAME training IDF to testing counts

test_tfidf_long <- test_term_counts %>%
  left_join(
    idf_weights %>%
      select(feature_index, term, idf),
    by = "term"
  ) %>%
  mutate(
    tfidf = tf * idf
  )

# Validate term counts and TF-IDF values

stopifnot(
  sum(train_term_counts$tf) ==
    nrow(train_tokens),
  
  sum(test_term_counts$tf) ==
    nrow(test_tokens),
  
  !anyNA(train_tfidf_long),
  !anyNA(test_tfidf_long),
  
  all(is.finite(train_tfidf_long$tfidf)),
  all(is.finite(test_tfidf_long$tfidf)),
  
  all(train_tfidf_long$tfidf >= 0),
  all(test_tfidf_long$tfidf >= 0)
)

cat("\nMEMBER 3 - TF-IDF CALCULATION\n")

cat("\nTotal training term occurrences:",
    sum(train_term_counts$tf), "\n")

cat("Total testing term occurrences:",
    sum(test_term_counts$tf), "\n")

cat("\nTraining document-term pairs:",
    nrow(train_tfidf_long), "\n")

cat("Testing document-term pairs:",
    nrow(test_tfidf_long), "\n")

cat("\nSample training TF-IDF values:\n")
print(head(train_tfidf_long, 10))

cat("\nSample testing TF-IDF values:\n")
print(head(test_tfidf_long, 10))

cat("\nTF-IDF calculation PASSED.\n")
cat("\nIDF calculation PASSED.\n")

# ============================================================
# SECTION 14: Sparse TF-IDF Matrix Construction
# ============================================================

# Function to construct a sparse document-term matrix

build_sparse_matrix <- function(
    tfidf_data,
    documents,
    vocab
) {
  
  row_index <- match(
    tfidf_data$record_id,
    documents$record_id
  )
  
  col_index <- match(
    tfidf_data$term,
    vocab$term
  )
  
  stopifnot(
    !anyNA(row_index),
    !anyNA(col_index)
  )
  
  sparse_mat <- Matrix::sparseMatrix(
    i = row_index,
    j = col_index,
    x = tfidf_data$tfidf,
    
    dims = c(
      nrow(documents),
      nrow(vocab)
    ),
    
    dimnames = list(
      documents$record_id,
      vocab$term
    )
  )
  
  Matrix::drop0(sparse_mat)
}

# Construct training matrix

x_train <- build_sparse_matrix(
  train_tfidf_long,
  train_data,
  vocabulary
)

# Construct testing matrix

x_test <- build_sparse_matrix(
  test_tfidf_long,
  test_data,
  vocabulary
)

# Prepare sentiment labels

class_levels <- c(
  "negative",
  "positive"
)

y_train <- factor(
  train_data$label,
  levels = class_levels
)

y_test <- factor(
  test_data$label,
  levels = class_levels
)

cat("\nMEMBER 3 - SPARSE TF-IDF MATRICES\n")

cat("\nTraining matrix dimensions:\n")
print(dim(x_train))

cat("\nTesting matrix dimensions:\n")
print(dim(x_test))

cat("\nTraining matrix class:\n")
print(class(x_train))

cat("\nTesting matrix class:\n")
print(class(x_test))

cat("\nTraining labels:\n")
print(table(y_train))

cat("\nTesting labels:\n")
print(table(y_test))

cat("\nSparse matrix construction completed!\n")

# ============================================================
# SECTION 15: TF-IDF Matrix Validation
# ============================================================

# Validate dimensions, IDs and feature alignment

stopifnot(
  nrow(x_train) == nrow(train_data),
  nrow(x_test) == nrow(test_data),
  
  ncol(x_train) == nrow(vocabulary),
  ncol(x_test) == nrow(vocabulary),
  
  identical(
    colnames(x_train),
    colnames(x_test)
  ),
  
  identical(
    colnames(x_train),
    vocabulary$term
  ),
  
  identical(
    rownames(x_train),
    train_data$record_id
  ),
  
  identical(
    rownames(x_test),
    test_data$record_id
  ),
  
  length(y_train) == nrow(x_train),
  length(y_test) == nrow(x_test),
  
  !anyNA(y_train),
  !anyNA(y_test),
  
  all(is.finite(x_train@x)),
  all(is.finite(x_test@x)),
  
  all(x_train@x >= 0),
  all(x_test@x >= 0)
)

# Count non-zero features

train_nonzero <- Matrix::nnzero(x_train)

test_nonzero <- Matrix::nnzero(x_test)

# Calculate matrix sparsity

train_sparsity <- (
  1 - train_nonzero /
    (nrow(x_train) * ncol(x_train))
) * 100

test_sparsity <- (
  1 - test_nonzero /
    (nrow(x_test) * ncol(x_test))
) * 100

# Count documents with zero-valued features

train_zero_rows <- sum(
  Matrix::rowSums(x_train) == 0
)

test_zero_rows <- sum(
  Matrix::rowSums(x_test) == 0
)

cat("\nMEMBER 3 - MATRIX VALIDATION\n")

cat("\nTraining non-zero entries:",
    train_nonzero, "\n")

cat("Testing non-zero entries:",
    test_nonzero, "\n")

cat("\nTraining sparsity:",
    round(train_sparsity, 4), "%\n")

cat("Testing sparsity:",
    round(test_sparsity, 4), "%\n")

cat("\nTraining zero-vector documents:",
    train_zero_rows, "\n")

cat("Testing zero-vector documents:",
    test_zero_rows, "\n")

cat("\nIdentical feature columns:",
    identical(
      colnames(x_train),
      colnames(x_test)
    ), "\n")

cat("Training record alignment:",
    identical(
      rownames(x_train),
      train_data$record_id
    ), "\n")

cat("Testing record alignment:",
    identical(
      rownames(x_test),
      test_data$record_id
    ), "\n")

cat("\nTF-IDF matrix validation PASSED.\n")

# ============================================================
# SECTION 16: Shared TF-IDF Verification Sample
# ============================================================

# Select three training and three testing documents

sample_train_ids <- head(
  train_data$record_id, 3
)

sample_test_ids <- head(
  test_data$record_id, 3
)

# Create training verification sample

sample_train <- train_tfidf_long %>%
  filter(record_id %in% sample_train_ids) %>%
  mutate(split = "train")

# Create testing verification sample

sample_test <- test_tfidf_long %>%
  filter(record_id %in% sample_test_ids) %>%
  mutate(split = "test")

# Combine verification samples

tfidf_sample <- bind_rows(
  sample_train,
  sample_test
) %>%
  select(
    split,
    record_id,
    feature_index,
    term,
    tf,
    idf,
    tfidf
  ) %>%
  arrange(
    split,
    record_id,
    feature_index
  )

# Export the verification sample

write_csv(
  tfidf_sample,
  file.path(
    output_dir,
    "tfidf_sample.csv"
  )
)

cat("\nMEMBER 3 - SHARED TF-IDF SAMPLE\n")

cat("\nSample document count:",
    n_distinct(tfidf_sample$record_id), "\n")

cat("Sample document-term pairs:",
    nrow(tfidf_sample), "\n")

cat("\nFirst 10 verification entries:\n")
print(head(tfidf_sample, 10), width = Inf)

cat("\nTF-IDF sample exported successfully!\n")

# ============================================================
# SECTION 17: Export TF-IDF Results
# ============================================================

# Create TF-IDF matrix summary

tfidf_summary <- data.frame(
  Split = c("train", "test"),
  
  Documents = c(
    nrow(x_train),
    nrow(x_test)
  ),
  
  Features = c(
    ncol(x_train),
    ncol(x_test)
  ),
  
  Total_positions = c(
    nrow(x_train) * ncol(x_train),
    nrow(x_test) * ncol(x_test)
  ),
  
  Nonzero_entries = c(
    train_nonzero,
    test_nonzero
  ),
  
  Sparsity_percent = c(
    round(train_sparsity, 4),
    round(test_sparsity, 4)
  ),
  
  Zero_vector_documents = c(
    train_zero_rows,
    test_zero_rows
  ),
  
  Sparse_memory_KB = c(
    round(as.numeric(object.size(x_train)) /
            1024, 2),
    
    round(as.numeric(object.size(x_test)) /
            1024, 2)
  )
)

# Export matrix summary

write_csv(
  tfidf_summary,
  file.path(
    output_dir,
    "r_tfidf_summary.csv"
  )
)

# Save sparse matrices for future model training

saveRDS(
  x_train,
  file.path(output_dir, "x_train_tfidf.rds")
)

saveRDS(
  x_test,
  file.path(output_dir, "x_test_tfidf.rds")
)

# Export TF-IDF configuration

tfidf_rules <- c(
  "Term frequency: Raw term count",
  "IDF: ln((N+1)/(DF+1))",
  paste("Training documents:", N_train),
  paste("Vocabulary size:", nrow(vocabulary)),
  "Vocabulary: Training documents only",
  "IDF: Training documents only",
  "Testing IDF: Reuse training IDF",
  "Additional normalisation: None",
  "Feature index: Zero-based in exported CSV",
  "Class order: negative, positive",
  "Record order: Original shared split order"
)

writeLines(
  tfidf_rules,
  file.path(
    output_dir,
    "tfidf_rules.txt"
  )
)

cat("\nMEMBER 3 - TF-IDF SUMMARY\n\n")

print(
  tfidf_summary,
  row.names = FALSE
)

cat("\n====================================\n")
cat("MEMBER 3 TF-IDF FEATURE EXTRACTION COMPLETE\n")
cat("====================================\n")

# ============================================================
# SECTION 18: Logistic Regression Input Preparation
# ============================================================

set.seed(42)

# Convert sentiment labels into numeric values

y_train_binary <- as.integer(y_train == "positive")

y_test_binary <- as.integer(y_test == "positive")

# Set Logistic Regression parameters

lr_alpha <- 0

lr_lambda <- 0.01

lr_threshold <- 0.5

lr_maxit <- 100000

# Validate model inputs

stopifnot(
  inherits(x_train, "dgCMatrix"),
  inherits(x_test, "dgCMatrix"),
  
  nrow(x_train) == length(y_train_binary),
  nrow(x_test) == length(y_test_binary),
  
  ncol(x_train) == ncol(x_test),
  
  identical(
    colnames(x_train),
    colnames(x_test)
  ),
  
  identical(
    rownames(x_train),
    train_data$record_id
  ),
  
  identical(
    rownames(x_test),
    test_data$record_id
  ),
  
  all(y_train_binary %in% c(0, 1)),
  all(y_test_binary %in% c(0, 1))
)

cat("\nMEMBER 3 - LOGISTIC REGRESSION INPUTS\n")

cat("\nTraining matrix dimensions:\n")
print(dim(x_train))

cat("\nTesting matrix dimensions:\n")
print(dim(x_test))

cat("\nTraining numeric labels:\n")
print(table(y_train_binary))

cat("\nTesting numeric labels:\n")
print(table(y_test_binary))

cat("\nAlpha:", lr_alpha, "\n")

cat("Lambda:", lr_lambda, "\n")

cat("Classification threshold:",
    lr_threshold, "\n")

cat("\nLogistic Regression input validation PASSED.\n")

# ============================================================
# SECTION 19: Logistic Regression Model Training
# ============================================================

# Measure model training time

lr_fit_time <- system.time({
  
  lr_model <- glmnet::glmnet(
    
    x = x_train,
    
    y = y_train_binary,
    
    family = "binomial",
    
    alpha = lr_alpha,
    
    lambda = lr_lambda,
    
    standardize = FALSE,
    
    intercept = TRUE,
    
    control = list(
      maxit = lr_maxit,
      thresh = 1e-7
    )
  )
  
})

# Extract elapsed training time

lr_fit_seconds <- unname(
  lr_fit_time["elapsed"]
)

# Validate trained model

stopifnot(
  inherits(lr_model, "glmnet"),
  
  lr_model$jerr == 0,
  
  isTRUE(
    all.equal(
      as.numeric(lr_model$lambda),
      lr_lambda
    )
  )
)

# Extract model coefficients

lr_coef_matrix <- as.matrix(
  coef(
    lr_model,
    s = lr_lambda
  )
)

stopifnot(
  all(is.finite(lr_coef_matrix))
)

cat("\nMEMBER 3 - LOGISTIC REGRESSION TRAINING\n")

cat("\nModel family: Binomial\n")

cat("Regularisation: L2 Ridge\n")

cat("Training records:", nrow(x_train), "\n")

cat("Input features:", ncol(x_train), "\n")

cat("Lambda:", lr_model$lambda, "\n")

cat("Model error code:", lr_model$jerr, "\n")

cat("\nTraining time:",
    round(lr_fit_seconds, 4),
    "seconds\n")

cat("\nTotal model coefficients:",
    nrow(lr_coef_matrix), "\n")

cat("Non-zero feature coefficients:",
    sum(lr_coef_matrix[-1, 1] != 0),
    "\n")

cat("\nModel summary:\n")

print(lr_model)

cat("\nLogistic Regression training PASSED.\n")


# ============================================================
# SECTION 20: Logistic Regression Prediction
# ============================================================

# Measure model prediction time

lr_predict_time <- system.time({
  
  lr_probabilities <- as.numeric(
    
    predict(
      lr_model,
      newx = x_test,
      s = lr_lambda,
      type = "response"
    )
    
  )
  
  lr_predicted <- ifelse(
    lr_probabilities > lr_threshold,
    "positive",
    "negative"
  )
  
})

# Extract elapsed prediction time

lr_predict_seconds <- unname(
  lr_predict_time["elapsed"]
)

# Validate prediction probabilities and labels

stopifnot(
  
  length(lr_probabilities) ==
    nrow(test_data),
  
  length(lr_predicted) ==
    nrow(test_data),
  
  all(is.finite(lr_probabilities)),
  
  all(lr_probabilities >= 0),
  
  all(lr_probabilities <= 1),
  
  all(lr_predicted %in% class_levels)
)

# Create prediction table

lr_predictions <- data.frame(
  
  record_id = test_data$record_id,
  
  actual = as.character(y_test),
  
  predicted = lr_predicted,
  
  model = "Logistic Regression"
)

# Check record alignment

stopifnot(
  
  nrow(lr_predictions) ==
    nrow(test_data),
  
  !anyDuplicated(
    lr_predictions$record_id
  ),
  
  identical(
    lr_predictions$record_id,
    test_data$record_id
  ),
  
  !anyNA(lr_predictions)
)

cat("\nMEMBER 3 - LOGISTIC REGRESSION PREDICTIONS\n")

cat("\nTotal test predictions:",
    nrow(lr_predictions), "\n")

cat("\nPredicted sentiment distribution:\n")
print(table(lr_predicted))

cat("\nPrediction probability summary:\n")
print(summary(lr_probabilities))

cat("\nFirst 10 predictions:\n")
print(head(lr_predictions, 10))

cat("\nPrediction time:",
    round(lr_predict_seconds, 4),
    "seconds\n")

cat("\nTest record alignment:",
    identical(
      lr_predictions$record_id,
      test_data$record_id
    ), "\n")

cat("\nLogistic Regression prediction PASSED.\n")

# ============================================================
# SECTION 21: Logistic Regression Coefficient Analysis
# ============================================================

# Create coefficient table

lr_coefficients <- data.frame(
  
  term = rownames(lr_coef_matrix),
  
  coefficient = as.numeric(
    lr_coef_matrix[, 1]
  )
  
) %>%
  
  filter(term != "(Intercept)") %>%
  
  mutate(
    absolute_coefficient =
      abs(coefficient)
  ) %>%
  
  arrange(
    desc(absolute_coefficient)
  )

# Extract positive sentiment-associated terms

lr_top_positive <- lr_coefficients %>%
  
  filter(coefficient > 0) %>%
  
  arrange(desc(coefficient)) %>%
  
  slice_head(n = 10)

# Extract negative sentiment-associated terms

lr_top_negative <- lr_coefficients %>%
  
  filter(coefficient < 0) %>%
  
  arrange(coefficient) %>%
  
  slice_head(n = 10)

cat("\nMEMBER 3 - LOGISTIC REGRESSION COEFFICIENTS\n")

cat("\nIntercept:\n")
print(lr_coef_matrix[1, 1])

cat("\nTop 10 positive sentiment-associated terms:\n")

print(
  lr_top_positive,
  row.names = FALSE
)

cat("\nTop 10 negative sentiment-associated terms:\n")

print(
  lr_top_negative,
  row.names = FALSE
)

cat("\nCoefficient analysis completed successfully!\n")


# ============================================================
# SECTION 22: Export Logistic Regression Results
# ============================================================

# Export model predictions

write_csv(
  lr_predictions,
  file.path(
    output_dir,
    "r_lr_predictions.csv"
  )
)

# Export model coefficients

write_csv(
  lr_coefficients,
  file.path(
    output_dir,
    "r_lr_coefficients.csv"
  )
)

# Save the trained model

saveRDS(
  lr_model,
  file.path(
    output_dir,
    "r_lr_model.rds"
  )
)

# Record model configuration

lr_configuration <- data.frame(
  
  Parameter = c(
    "Platform",
    "Model",
    "Package",
    "Family",
    "Regularisation",
    "Alpha",
    "Lambda",
    "Standardize",
    "Intercept",
    "Threshold",
    "Maximum iterations",
    "Convergence tolerance",
    "Random seed",
    "Hyperparameter selection",
    "Training records",
    "Testing records",
    "Input features"
  ),
  
  Value = c(
    "R",
    "Logistic Regression",
    as.character(packageVersion("glmnet")),
    "binomial",
    "L2 Ridge",
    lr_alpha,
    lr_lambda,
    "FALSE",
    "TRUE",
    lr_threshold,
    lr_maxit,
    "1e-7",
    "42",
    "Fixed baseline",
    nrow(x_train),
    nrow(x_test),
    ncol(x_train)
  )
)

write_csv(
  lr_configuration,
  file.path(
    output_dir,
    "r_lr_configuration.csv"
  )
)

# Record initial model runtime

lr_runtime_initial <- data.frame(
  
  platform = "R",
  
  model = "Logistic Regression",
  
  fit_seconds = lr_fit_seconds,
  
  predict_seconds = lr_predict_seconds
)

write_csv(
  lr_runtime_initial,
  file.path(
    output_dir,
    "r_lr_runtime_initial.csv"
  )
)

# Verify saved model

lr_saved_model <- readRDS(
  file.path(
    output_dir,
    "r_lr_model.rds"
  )
)

stopifnot(
  identical(lr_model, lr_saved_model)
)

cat("\nMEMBER 3 - LOGISTIC REGRESSION SUMMARY\n\n")

print(
  lr_configuration,
  row.names = FALSE
)

cat("\nInitial runtime results:\n")

print(
  lr_runtime_initial,
  row.names = FALSE
)

cat("\nSaved model verification:",
    identical(lr_model, lr_saved_model),
    "\n")

cat("\nTotal predictions:",
    nrow(lr_predictions), "\n")

cat("\n====================================\n")
cat("MEMBER 3 LOGISTIC REGRESSION COMPLETE\n")
cat("====================================\n")

# ============================================================
# SECTION 23: Multinomial Naive Bayes Input Preparation
# ============================================================

set.seed(42)

nb_smoothing <- 1

nb_classes <- c("negative", "positive")

nb_n_features <- ncol(x_train)

nb_n_classes <- length(nb_classes)

# Validate input matrices and labels

stopifnot(
  inherits(x_train, "dgCMatrix"),
  inherits(x_test, "dgCMatrix"),
  
  nrow(x_train) == length(y_train),
  nrow(x_test) == length(y_test),
  
  identical(
    colnames(x_train),
    colnames(x_test)
  ),
  
  identical(
    rownames(x_train),
    train_data$record_id
  ),
  
  identical(
    rownames(x_test),
    test_data$record_id
  ),
  
  all(is.finite(x_train@x)),
  all(is.finite(x_test@x)),
  
  all(x_train@x >= 0),
  all(x_test@x >= 0),
  
  all(y_train %in% nb_classes),
  all(y_test %in% nb_classes),
  
  all(nb_classes %in% y_train),
  
  nb_smoothing > 0
)

cat("\nMEMBER 3 - NAIVE BAYES INPUTS\n")

cat("\nTraining matrix dimensions:\n")
print(dim(x_train))

cat("\nTesting matrix dimensions:\n")
print(dim(x_test))

cat("\nTraining class distribution:\n")
print(table(y_train))

cat("\nNumber of features:",
    nb_n_features, "\n")

cat("Number of classes:",
    nb_n_classes, "\n")

cat("Laplace smoothing:",
    nb_smoothing, "\n")

cat("\nNon-negative training features:",
    all(x_train@x >= 0), "\n")

cat("Non-negative testing features:",
    all(x_test@x >= 0), "\n")

cat("\nNaive Bayes input validation PASSED.\n")

# ============================================================
# SECTION 24: Multinomial Naive Bayes Model Training
# ============================================================

# Define a reusable Naive Bayes training function

fit_multinomial_nb <- function(x, y,
                               smoothing = 1,
                               classes = c(
                                 "negative",
                                 "positive"
                               )) {
  
  y <- as.character(y)
  
  n_features <- ncol(x)
  
  n_classes <- length(classes)
  
  # Count documents in each class
  
  class_counts <- vapply(
    classes,
    function(cl) sum(y == cl),
    numeric(1)
  )
  
  # Calculate smoothed class priors
  
  class_priors <- (
    class_counts + smoothing
  ) / (
    nrow(x) + n_classes * smoothing
  )
  
  # Sum feature weights within each class
  
  feature_sums <- t(
    vapply(
      classes,
      function(cl) {
        
        as.numeric(
          Matrix::colSums(
            x[y == cl, , drop = FALSE]
          )
        )
        
      },
      numeric(n_features)
    )
  )
  
  rownames(feature_sums) <- classes
  
  colnames(feature_sums) <- colnames(x)
  
  # Calculate smoothed feature likelihoods
  
  feature_probabilities <- sweep(
    
    feature_sums + smoothing,
    
    MARGIN = 1,
    
    STATS = rowSums(feature_sums) +
      smoothing * n_features,
    
    FUN = "/"
  )
  
  # Store probabilities in logarithmic form
  
  list(
    
    classes = classes,
    
    smoothing = smoothing,
    
    class_counts = class_counts,
    
    class_priors = class_priors,
    
    log_priors = log(class_priors),
    
    feature_sums = feature_sums,
    
    feature_probabilities =
      feature_probabilities,
    
    log_feature_probabilities =
      log(feature_probabilities),
    
    feature_names = colnames(x)
  )
}

# Measure model training time

nb_fit_time <- system.time({
  
  nb_model <- fit_multinomial_nb(
    
    x = x_train,
    
    y = y_train,
    
    smoothing = nb_smoothing,
    
    classes = nb_classes
  )
  
})

nb_fit_seconds <- unname(
  nb_fit_time["elapsed"]
)

# Validate the trained model

stopifnot(
  
  all(nb_model$class_priors > 0),
  
  abs(
    sum(nb_model$class_priors) - 1
  ) < 1e-10,
  
  all(
    nb_model$feature_probabilities > 0
  ),
  
  all(
    abs(
      rowSums(
        nb_model$feature_probabilities
      ) - 1
    ) < 1e-10
  ),
  
  all(
    is.finite(
      nb_model$log_feature_probabilities
    )
  ),
  
  identical(
    dim(nb_model$feature_probabilities),
    c(nb_n_classes, nb_n_features)
  )
)

# Prepare class prior summary

nb_class_summary <- data.frame(
  
  class = nb_model$classes,
  
  training_records =
    as.numeric(nb_model$class_counts),
  
  prior_probability =
    as.numeric(nb_model$class_priors),
  
  log_prior =
    as.numeric(nb_model$log_priors),
  
  total_tfidf_weight =
    rowSums(nb_model$feature_sums),
  
  row.names = NULL
)

cat("\nMEMBER 3 - NAIVE BAYES TRAINING\n")

cat("\nModel type: Multinomial Naive Bayes\n")

cat("Laplace smoothing:",
    nb_model$smoothing, "\n")

cat("Training records:",
    nrow(x_train), "\n")

cat("Input features:",
    ncol(x_train), "\n")

cat("\nClass prior probabilities:\n")

print(
  nb_class_summary,
  row.names = FALSE
)

cat("\nSum of class prior probabilities:",
    sum(nb_model$class_priors), "\n")

cat("\nFeature probability matrix dimensions:\n")

print(
  dim(nb_model$feature_probabilities)
)

cat("\nFeature probability sums by class:\n")

print(
  rowSums(nb_model$feature_probabilities)
)

cat("\nTotal feature likelihoods:",
    length(nb_model$feature_probabilities),
    "\n")

cat("\nTraining time:",
    nb_fit_seconds, "seconds\n")

cat("\nNaive Bayes training PASSED.\n")

# ============================================================
# SECTION 25: Multinomial Naive Bayes Prediction
# ============================================================

# Define a reusable prediction function

predict_multinomial_nb <- function(model, x) {
  
  stopifnot(
    identical(
      colnames(x),
      model$feature_names
    )
  )
  
  # Calculate log scores for each sentiment class
  
  log_scores <- as.matrix(
    
    x %*% t(
      model$log_feature_probabilities
    )
    
  )
  
  log_scores <- sweep(
    
    log_scores,
    
    MARGIN = 2,
    
    STATS = model$log_priors,
    
    FUN = "+"
  )
  
  colnames(log_scores) <- model$classes
  
  # Stabilise scores before exponentiation
  
  row_maximum <- apply(
    log_scores,
    1,
    max
  )
  
  stable_scores <- sweep(
    
    log_scores,
    
    MARGIN = 1,
    
    STATS = row_maximum,
    
    FUN = "-"
  )
  
  exp_scores <- exp(stable_scores)
  
  probabilities <- sweep(
    
    exp_scores,
    
    MARGIN = 1,
    
    STATS = rowSums(exp_scores),
    
    FUN = "/"
  )
  
  colnames(probabilities) <- model$classes
  
  # Select the class with the highest score
  
  predicted_index <- max.col(
    
    log_scores,
    
    ties.method = "first"
  )
  
  predicted_labels <-
    model$classes[predicted_index]
  
  list(
    
    log_scores = log_scores,
    
    probabilities = probabilities,
    
    predicted = predicted_labels
  )
}

# Measure prediction time

nb_predict_time <- system.time({
  
  nb_prediction_result <-
    predict_multinomial_nb(
      
      model = nb_model,
      
      x = x_test
    )
  
})

nb_predict_seconds <- unname(
  nb_predict_time["elapsed"]
)

# Extract prediction results

nb_probabilities <-
  nb_prediction_result$probabilities

nb_predicted <-
  nb_prediction_result$predicted

nb_positive_probabilities <-
  nb_probabilities[, "positive"]

# Validate model predictions

stopifnot(
  
  nrow(nb_probabilities) ==
    nrow(test_data),
  
  ncol(nb_probabilities) == 2,
  
  length(nb_predicted) ==
    nrow(test_data),
  
  all(is.finite(nb_probabilities)),
  
  all(nb_probabilities >= 0),
  
  all(nb_probabilities <= 1),
  
  all(
    abs(
      rowSums(nb_probabilities) - 1
    ) < 1e-10
  ),
  
  all(nb_predicted %in% nb_classes)
)

# Create prediction output table

nb_predictions <- data.frame(
  
  record_id = test_data$record_id,
  
  actual = as.character(y_test),
  
  predicted = nb_predicted,
  
  model = "Multinomial Naive Bayes"
)

# Validate record alignment

stopifnot(
  
  nrow(nb_predictions) ==
    nrow(test_data),
  
  !anyDuplicated(
    nb_predictions$record_id
  ),
  
  !anyNA(nb_predictions),
  
  identical(
    nb_predictions$record_id,
    test_data$record_id
  ),
  
  identical(
    nb_predictions$record_id,
    lr_predictions$record_id
  ),
  
  identical(
    nb_predictions$actual,
    lr_predictions$actual
  )
)

cat("\nMEMBER 3 - NAIVE BAYES PREDICTIONS\n")

cat("\nTotal test predictions:",
    nrow(nb_predictions), "\n")

cat("\nPredicted sentiment distribution:\n")

print(table(nb_predicted))

cat("\nPositive probability summary:\n")

print(
  summary(nb_positive_probabilities)
)

cat("\nFirst 10 predictions:\n")

print(
  head(nb_predictions, 10)
)

cat("\nFirst 10 probability values:\n")

print(
  head(nb_probabilities, 10)
)

cat("\nAll probability rows sum to 1:",
    all(
      abs(
        rowSums(nb_probabilities) - 1
      ) < 1e-10
    ), "\n")

cat("Missing prediction values:",
    sum(is.na(nb_predictions)), "\n")

cat("Duplicate prediction IDs:",
    sum(
      duplicated(nb_predictions$record_id)
    ), "\n")

cat("Test record alignment:",
    identical(
      nb_predictions$record_id,
      test_data$record_id
    ), "\n")

cat("Same test records as Logistic Regression:",
    identical(
      nb_predictions$record_id,
      lr_predictions$record_id
    ), "\n")

cat("\nPrediction time:",
    nb_predict_seconds, "seconds\n")

cat("\nNaive Bayes prediction PASSED.\n")

# ============================================================
# SECTION 26: Naive Bayes Feature Analysis
# ============================================================

nb_feature_analysis <- data.frame(
  
  term = nb_model$feature_names,
  
  negative_probability = as.numeric(
    
    nb_model$feature_probabilities[
      "negative", ]
  ),
  
  positive_probability = as.numeric(
    
    nb_model$feature_probabilities[
      "positive", ]
  )
)

# Calculate feature log-likelihood ratios

nb_feature_analysis$log_likelihood_ratio <-
  
  log(
    nb_feature_analysis$positive_probability
  ) -
  
  log(
    nb_feature_analysis$negative_probability
  )

nb_feature_analysis$absolute_ratio <-
  
  abs(
    nb_feature_analysis$log_likelihood_ratio
  )

nb_feature_analysis <-
  
  nb_feature_analysis %>%
  
  arrange(desc(absolute_ratio))

# Extract positive sentiment-associated terms

nb_top_positive <-
  
  nb_feature_analysis %>%
  
  filter(log_likelihood_ratio > 0) %>%
  
  arrange(desc(log_likelihood_ratio)) %>%
  
  slice_head(n = 10)

# Extract negative sentiment-associated terms

nb_top_negative <-
  
  nb_feature_analysis %>%
  
  filter(log_likelihood_ratio < 0) %>%
  
  arrange(log_likelihood_ratio) %>%
  
  slice_head(n = 10)

stopifnot(
  
  nrow(nb_feature_analysis) ==
    nb_n_features,
  
  all(
    is.finite(
      nb_feature_analysis$log_likelihood_ratio
    )
  )
)

cat("\nMEMBER 3 - NAIVE BAYES FEATURE ANALYSIS\n")

cat("\nTotal analysed features:",
    nrow(nb_feature_analysis), "\n")

cat("\nTop 10 positive sentiment-associated terms:\n")

print(
  
  nb_top_positive %>%
    
    select(
      term,
      log_likelihood_ratio
    ),
  
  row.names = FALSE
)

cat("\nTop 10 negative sentiment-associated terms:\n")

print(
  
  nb_top_negative %>%
    
    select(
      term,
      log_likelihood_ratio
    ),
  
  row.names = FALSE
)

cat("\nNaive Bayes feature analysis PASSED.\n")

# ============================================================
# SECTION 27: Export Naive Bayes Results
# ============================================================

# Export prediction results

write_csv(
  
  nb_predictions,
  
  file.path(
    output_dir,
    "r_nb_predictions.csv"
  )
)

# Export class prior information

write_csv(
  
  nb_class_summary,
  
  file.path(
    output_dir,
    "r_nb_class_priors.csv"
  )
)

# Export feature likelihood analysis

write_csv(
  
  nb_feature_analysis,
  
  file.path(
    output_dir,
    "r_nb_feature_analysis.csv"
  )
)

# Save the trained model

saveRDS(
  
  nb_model,
  
  file.path(
    output_dir,
    "r_nb_model.rds"
  )
)

# Prepare model configuration

nb_configuration <- data.frame(
  
  Parameter = c(
    
    "Platform",
    "Model",
    "Implementation",
    "Matrix package version",
    "Laplace smoothing",
    "Class prior method",
    "Feature weighting",
    "Additional normalisation",
    "Prediction rule",
    "Tie handling",
    "Random seed",
    "Hyperparameter selection",
    "Training records",
    "Testing records",
    "Input features",
    "Number of classes"
  ),
  
  Value = c(
    
    "R",
    "Multinomial Naive Bayes",
    "Sparse matrix operations",
    as.character(packageVersion("Matrix")),
    nb_smoothing,
    "Laplace-smoothed training frequencies",
    "TF-IDF",
    "None",
    "Maximum log score",
    "Negative class",
    "42",
    "Fixed baseline",
    nrow(x_train),
    nrow(x_test),
    ncol(x_train),
    nb_n_classes
  )
)

write_csv(
  
  nb_configuration,
  
  file.path(
    output_dir,
    "r_nb_configuration.csv"
  )
)

# Export initial runtime measurements

nb_runtime_initial <- data.frame(
  
  platform = "R",
  
  model = "Multinomial Naive Bayes",
  
  fit_seconds = nb_fit_seconds,
  
  predict_seconds = nb_predict_seconds
)

write_csv(
  
  nb_runtime_initial,
  
  file.path(
    output_dir,
    "r_nb_runtime_initial.csv"
  )
)

# Verify saved model

nb_saved_model <- readRDS(
  
  file.path(
    output_dir,
    "r_nb_model.rds"
  )
)

stopifnot(
  identical(nb_model, nb_saved_model)
)

# Verify predictions from saved model

nb_saved_predictions <-
  
  predict_multinomial_nb(
    
    model = nb_saved_model,
    
    x = x_test
  )

stopifnot(
  
  identical(
    nb_predicted,
    nb_saved_predictions$predicted
  ),
  
  isTRUE(
    all.equal(
      nb_probabilities,
      nb_saved_predictions$probabilities
    )
  )
)

cat("\nMEMBER 3 - NAIVE BAYES SUMMARY\n\n")

print(
  nb_configuration,
  row.names = FALSE
)

cat("\nInitial runtime results:\n")

print(
  nb_runtime_initial,
  row.names = FALSE
)

cat("\nSaved model verification:",
    identical(
      nb_model,
      nb_saved_model
    ), "\n")

cat("Saved model prediction verification:",
    identical(
      nb_predicted,
      nb_saved_predictions$predicted
    ), "\n")

cat("Total predictions:",
    nrow(nb_predictions), "\n")

cat("\n====================================\n")
cat("MEMBER 3 MULTINOMIAL NAIVE BAYES COMPLETE\n")
cat("====================================\n")

# ==================================================
# SECTION 28: PERFORMANCE EVALUATION INPUT VALIDATION
# ==================================================

cat("\nMEMBER 3 - EVALUATION INPUT VALIDATION\n\n")

evaluation_classes <- c("negative", "positive")

evaluation_actual <- as.character(test_data$label)

evaluation_lr <- as.character(
  lr_predictions$predicted
)

evaluation_nb <- as.character(
  nb_predictions$predicted
)

# Validate prediction counts, labels and alignment

stopifnot(
  length(evaluation_actual) == nrow(test_data),
  
  length(evaluation_lr) == nrow(test_data),
  
  length(evaluation_nb) == nrow(test_data),
  
  !anyNA(evaluation_actual),
  
  !anyNA(evaluation_lr),
  
  !anyNA(evaluation_nb),
  
  all(evaluation_actual %in% evaluation_classes),
  
  all(evaluation_lr %in% evaluation_classes),
  
  all(evaluation_nb %in% evaluation_classes),
  
  identical(
    lr_predictions$record_id,
    test_data$record_id
  ),
  
  identical(
    nb_predictions$record_id,
    test_data$record_id
  ),
  
  identical(
    as.character(lr_predictions$actual),
    evaluation_actual
  ),
  
  identical(
    as.character(nb_predictions$actual),
    evaluation_actual
  )
)

# Compare actual and predicted class distributions

evaluation_input_summary <- data.frame(
  Sentiment = evaluation_classes,
  
  Actual = as.integer(table(factor(
    evaluation_actual,
    levels = evaluation_classes
  ))),
  
  Logistic_Regression = as.integer(table(factor(
    evaluation_lr,
    levels = evaluation_classes
  ))),
  
  Naive_Bayes = as.integer(table(factor(
    evaluation_nb,
    levels = evaluation_classes
  )))
)

cat("Testing records:", nrow(test_data), "\n")

cat("\nActual and predicted sentiment distributions:\n")

print(evaluation_input_summary, row.names = FALSE)

cat("\nBoth models use identical test records: TRUE\n")

cat("Actual labels are consistent: TRUE\n")

cat("Missing predictions: 0\n")

cat("Evaluation input validation PASSED.\n")

# ============================================================
# SECTION 29: CONFUSION MATRIX CONSTRUCTION
# ============================================================

# Define a reusable confusion matrix function

create_confusion_matrix <- function(actual, predicted) {
  
  table(
    Actual = factor(
      actual,
      levels = evaluation_classes
    ),
    
    Predicted = factor(
      predicted,
      levels = evaluation_classes
    )
  )
}

# Logistic Regression confusion matrix

lr_confusion_matrix <- create_confusion_matrix(
  actual = evaluation_actual,
  predicted = evaluation_lr
)

# Multinomial Naive Bayes confusion matrix

nb_confusion_matrix <- create_confusion_matrix(
  actual = evaluation_actual,
  predicted = evaluation_nb
)

# Extract Logistic Regression confusion matrix values

lr_tn <- as.integer(
  lr_confusion_matrix["negative", "negative"]
)

lr_fp <- as.integer(
  lr_confusion_matrix["negative", "positive"]
)

lr_fn <- as.integer(
  lr_confusion_matrix["positive", "negative"]
)

lr_tp <- as.integer(
  lr_confusion_matrix["positive", "positive"]
)

# Extract Naive Bayes confusion matrix values

nb_tn <- as.integer(
  nb_confusion_matrix["negative", "negative"]
)

nb_fp <- as.integer(
  nb_confusion_matrix["negative", "positive"]
)

nb_fn <- as.integer(
  nb_confusion_matrix["positive", "negative"]
)

nb_tp <- as.integer(
  nb_confusion_matrix["positive", "positive"]
)

# Validate confusion matrix dimensions and totals

stopifnot(
  
  identical(
    dim(lr_confusion_matrix),
    c(2L, 2L)
  ),
  
  identical(
    dim(nb_confusion_matrix),
    c(2L, 2L)
  ),
  
  sum(lr_confusion_matrix) == nrow(test_data),
  
  sum(nb_confusion_matrix) == nrow(test_data),
  
  all(
    rowSums(lr_confusion_matrix) ==
      evaluation_input_summary$Actual
  ),
  
  all(
    rowSums(nb_confusion_matrix) ==
      evaluation_input_summary$Actual
  ),
  
  all(
    colSums(lr_confusion_matrix) ==
      evaluation_input_summary$Logistic_Regression
  ),
  
  all(
    colSums(nb_confusion_matrix) ==
      evaluation_input_summary$Naive_Bayes
  )
)

# Prepare confusion matrix comparison summary

confusion_summary <- data.frame(
  
  Model = c(
    "Logistic Regression",
    "Multinomial Naive Bayes"
  ),
  
  TN = c(lr_tn, nb_tn),
  
  FP = c(lr_fp, nb_fp),
  
  FN = c(lr_fn, nb_fn),
  
  TP = c(lr_tp, nb_tp),
  
  Correct_Predictions = c(
    lr_tn + lr_tp,
    nb_tn + nb_tp
  ),
  
  Incorrect_Predictions = c(
    lr_fp + lr_fn,
    nb_fp + nb_fn
  ),
  
  Total_Predictions = c(
    sum(lr_confusion_matrix),
    sum(nb_confusion_matrix)
  )
)

# Validate correct and incorrect prediction totals

stopifnot(
  
  all(
    confusion_summary$Correct_Predictions +
      confusion_summary$Incorrect_Predictions ==
      confusion_summary$Total_Predictions
  ),
  
  lr_tn + lr_tp ==
    sum(evaluation_actual == evaluation_lr),
  
  nb_tn + nb_tp ==
    sum(evaluation_actual == evaluation_nb)
)

# Display results

cat("\nMEMBER 3 - CONFUSION MATRIX ANALYSIS\n\n")

cat("Logistic Regression confusion matrix:\n")

print(lr_confusion_matrix)

cat("\nMultinomial Naive Bayes confusion matrix:\n")

print(nb_confusion_matrix)

cat("\nConfusion matrix comparison summary:\n")

print(
  confusion_summary,
  row.names = FALSE
)

cat("\nLogistic Regression matrix total:",
    sum(lr_confusion_matrix), "\n")

cat("Naive Bayes matrix total:",
    sum(nb_confusion_matrix), "\n")

cat("\nActual class totals are consistent:",
    identical(
      rowSums(lr_confusion_matrix),
      rowSums(nb_confusion_matrix)
    ), "\n")

cat("Confusion matrix validation PASSED.\n")

# ============================================================
# SECTION 30: MODEL PERFORMANCE METRICS
# ============================================================

# Define a safe division function

safe_divide <- function(numerator, denominator) {
  
  if (denominator == 0) {
    
    return(0)
    
  } else {
    
    return(numerator / denominator)
  }
}

# Define a reusable evaluation function

calculate_model_metrics <- function(
    confusion_matrix,
    model_name) {
  
  # Extract confusion matrix values
  
  tn <- as.numeric(
    confusion_matrix["negative", "negative"]
  )
  
  fp <- as.numeric(
    confusion_matrix["negative", "positive"]
  )
  
  fn <- as.numeric(
    confusion_matrix["positive", "negative"]
  )
  
  tp <- as.numeric(
    confusion_matrix["positive", "positive"]
  )
  
  total <- tn + fp + fn + tp
  
  # Calculate overall accuracy
  
  accuracy <- safe_divide(
    tp + tn,
    total
  )
  
  # Positive class precision and recall
  
  positive_precision <- safe_divide(
    tp,
    tp + fp
  )
  
  positive_recall <- safe_divide(
    tp,
    tp + fn
  )
  
  # Negative class precision and recall
  
  negative_precision <- safe_divide(
    tn,
    tn + fn
  )
  
  negative_recall <- safe_divide(
    tn,
    tn + fp
  )
  
  # Positive class F1-score
  
  positive_f1 <- safe_divide(
    
    2 * positive_precision * positive_recall,
    
    positive_precision + positive_recall
  )
  
  # Negative class F1-score
  
  negative_f1 <- safe_divide(
    
    2 * negative_precision * negative_recall,
    
    negative_precision + negative_recall
  )
  
  # Calculate macro-averaged metrics
  
  macro_precision <- mean(
    c(negative_precision, positive_precision)
  )
  
  macro_recall <- mean(
    c(negative_recall, positive_recall)
  )
  
  macro_f1 <- mean(
    c(negative_f1, positive_f1)
  )
  
  # Return model performance results
  
  data.frame(
    
    platform = "R",
    
    model = model_name,
    
    accuracy = accuracy,
    
    macro_precision = macro_precision,
    
    macro_recall = macro_recall,
    
    macro_f1 = macro_f1,
    
    stringsAsFactors = FALSE
  )
}

# Evaluate Logistic Regression

lr_metrics <- calculate_model_metrics(
  
  confusion_matrix = lr_confusion_matrix,
  
  model_name = "Logistic Regression"
)

# Evaluate Multinomial Naive Bayes

nb_metrics <- calculate_model_metrics(
  
  confusion_matrix = nb_confusion_matrix,
  
  model_name = "Multinomial Naive Bayes"
)

# Combine model evaluation results

r_model_metrics <- bind_rows(
  
  lr_metrics,
  
  nb_metrics
)

# Identify evaluation metric columns

metric_columns <- c(
  
  "accuracy",
  
  "macro_precision",
  
  "macro_recall",
  
  "macro_f1"
)

# Validate calculated metrics

stopifnot(
  
  nrow(r_model_metrics) == 2,
  
  !anyNA(r_model_metrics),
  
  all(
    is.finite(
      as.matrix(r_model_metrics[, metric_columns])
    )
  ),
  
  all(
    as.matrix(r_model_metrics[, metric_columns]) >= 0
  ),
  
  all(
    as.matrix(r_model_metrics[, metric_columns]) <= 1
  ),
  
  isTRUE(
    all.equal(
      lr_metrics$accuracy,
      mean(evaluation_actual == evaluation_lr)
    )
  ),
  
  isTRUE(
    all.equal(
      nb_metrics$accuracy,
      mean(evaluation_actual == evaluation_nb)
    )
  )
)

# Create percentage-based results for reporting

r_model_metrics_percent <- r_model_metrics %>%
  
  mutate(
    
    across(
      
      all_of(metric_columns),
      
      ~ round(.x * 100, 4)
    )
  )

# Identify the highest-performing models

best_accuracy_model <- r_model_metrics$model[
  which.max(r_model_metrics$accuracy)
]

best_macro_f1_model <- r_model_metrics$model[
  which.max(r_model_metrics$macro_f1)
]

# Calculate performance differences

accuracy_difference <- (
  
  lr_metrics$accuracy -
    nb_metrics$accuracy
  
) * 100

macro_f1_difference <- (
  
  lr_metrics$macro_f1 -
    nb_metrics$macro_f1
  
) * 100

# Display evaluation results

cat("\nMEMBER 3 - MODEL PERFORMANCE EVALUATION\n\n")

cat("Evaluation results (decimal values):\n")

print(
  
  as.data.frame(r_model_metrics),
  
  row.names = FALSE,
  
  digits = 8
)

cat("\nEvaluation results (percentages):\n")

print(
  
  as.data.frame(r_model_metrics_percent),
  
  row.names = FALSE
)

cat("\nHighest accuracy model:",
    
    best_accuracy_model, "\n")

cat("Highest macro F1-score model:",
    
    best_macro_f1_model, "\n")

cat("\nAccuracy difference (percentage points):",
    
    round(accuracy_difference, 4), "\n")

cat("Macro F1 difference (percentage points):",
    
    round(macro_f1_difference, 4), "\n")

cat("\nAll evaluation metrics are finite: ",
    
    all(is.finite(
      as.matrix(r_model_metrics[, metric_columns])
    )), "\n", sep = "")

cat("Accuracy independently verified against predictions: TRUE\n")

cat("Model performance evaluation PASSED.\n")

# ============================================================
# SECTION 31: PER-CLASS PERFORMANCE EVALUATION
# ============================================================

# Define a reusable per-class evaluation function

calculate_per_class_metrics <- function(
    confusion_matrix,
    model_name) {
  
  class_results <- lapply(
    evaluation_classes,
    
    function(class_name) {
      
      # Correctly classified records for the class
      
      tp_class <- as.numeric(
        confusion_matrix[class_name, class_name]
      )
      
      # Incorrect predictions assigned to the class
      
      fp_class <- sum(
        confusion_matrix[, class_name]
      ) - tp_class
      
      # Actual class records incorrectly classified
      
      fn_class <- sum(
        confusion_matrix[class_name, ]
      ) - tp_class
      
      # Actual and predicted class support
      
      support <- sum(
        confusion_matrix[class_name, ]
      )
      
      predicted_count <- sum(
        confusion_matrix[, class_name]
      )
      
      # Calculate class-specific precision
      
      precision <- safe_divide(
        tp_class,
        tp_class + fp_class
      )
      
      # Calculate class-specific recall
      
      recall <- safe_divide(
        tp_class,
        tp_class + fn_class
      )
      
      # Calculate class-specific F1-score
      
      f1 <- safe_divide(
        2 * precision * recall,
        precision + recall
      )
      
      # Return class-specific results
      
      data.frame(
        
        platform = "R",
        
        model = model_name,
        
        class = class_name,
        
        precision = precision,
        
        recall = recall,
        
        f1 = f1,
        
        support = as.integer(support),
        
        predicted_count = as.integer(
          predicted_count
        ),
        
        correct_predictions = as.integer(
          tp_class
        ),
        
        stringsAsFactors = FALSE
      )
    }
  )
  
  bind_rows(class_results)
}

# Evaluate Logistic Regression by sentiment class

lr_per_class_metrics <- calculate_per_class_metrics(
  
  confusion_matrix = lr_confusion_matrix,
  
  model_name = "Logistic Regression"
)

# Evaluate Multinomial Naive Bayes by sentiment class

nb_per_class_metrics <- calculate_per_class_metrics(
  
  confusion_matrix = nb_confusion_matrix,
  
  model_name = "Multinomial Naive Bayes"
)

# Combine per-class performance results

r_per_class_metrics <- bind_rows(
  
  lr_per_class_metrics,
  
  nb_per_class_metrics
)

# Define class-specific metric columns

class_metric_columns <- c(
  
  "precision",
  
  "recall",
  
  "f1"
)

# Validate per-class performance results

stopifnot(
  
  nrow(r_per_class_metrics) == 4,
  
  !anyNA(r_per_class_metrics),
  
  all(is.finite(
    as.matrix(
      r_per_class_metrics[, class_metric_columns]
    )
  )),
  
  all(
    as.matrix(
      r_per_class_metrics[, class_metric_columns]
    ) >= 0
  ),
  
  all(
    as.matrix(
      r_per_class_metrics[, class_metric_columns]
    ) <= 1
  ),
  
  sum(lr_per_class_metrics$support) ==
    nrow(test_data),
  
  sum(nb_per_class_metrics$support) ==
    nrow(test_data),
  
  sum(lr_per_class_metrics$predicted_count) ==
    nrow(test_data),
  
  sum(nb_per_class_metrics$predicted_count) ==
    nrow(test_data),
  
  sum(lr_per_class_metrics$correct_predictions) ==
    lr_tn + lr_tp,
  
  sum(nb_per_class_metrics$correct_predictions) ==
    nb_tn + nb_tp,
  
  all(
    lr_per_class_metrics$support ==
      evaluation_input_summary$Actual
  ),
  
  all(
    nb_per_class_metrics$support ==
      evaluation_input_summary$Actual
  )
)

# Independently reconstruct macro-averaged metrics

reconstructed_macro_metrics <- r_per_class_metrics %>%
  
  group_by(platform, model) %>%
  
  summarise(
    
    macro_precision = mean(precision),
    
    macro_recall = mean(recall),
    
    macro_f1 = mean(f1),
    
    .groups = "drop"
  )

# Align reconstructed results with Section 30

macro_reference <- r_model_metrics %>%
  
  select(
    platform,
    model,
    macro_precision,
    macro_recall,
    macro_f1
  ) %>%
  
  arrange(platform, model)

macro_reconstructed <- reconstructed_macro_metrics %>%
  
  arrange(platform, model)

# Verify consistency with overall performance metrics

stopifnot(
  
  identical(
    macro_reference$model,
    macro_reconstructed$model
  ),
  
  isTRUE(all.equal(
    
    macro_reference$macro_precision,
    
    macro_reconstructed$macro_precision
  )),
  
  isTRUE(all.equal(
    
    macro_reference$macro_recall,
    
    macro_reconstructed$macro_recall
  )),
  
  isTRUE(all.equal(
    
    macro_reference$macro_f1,
    
    macro_reconstructed$macro_f1
  ))
)

# Convert class metrics into percentages

r_per_class_metrics_percent <- r_per_class_metrics %>%
  
  mutate(
    
    across(
      
      all_of(class_metric_columns),
      
      ~ round(.x * 100, 4)
    )
  )

# Identify the best-performing model for each class

best_class_models <- r_per_class_metrics %>%
  
  group_by(class) %>%
  
  slice_max(
    
    order_by = f1,
    
    n = 1,
    
    with_ties = TRUE
  ) %>%
  
  ungroup() %>%
  
  select(
    class,
    model,
    precision,
    recall,
    f1
  )

# Display per-class evaluation results

cat("\nMEMBER 3 - PER-CLASS PERFORMANCE EVALUATION\n\n")

cat("Per-class results (decimal values):\n")

print(
  
  as.data.frame(r_per_class_metrics),
  
  row.names = FALSE,
  
  digits = 8
)

cat("\nPer-class results (percentages):\n")

print(
  
  as.data.frame(r_per_class_metrics_percent),
  
  row.names = FALSE
)

cat("\nReconstructed macro-averaged metrics:\n")

print(
  
  as.data.frame(reconstructed_macro_metrics),
  
  row.names = FALSE,
  
  digits = 8
)

cat("\nBest-performing model for each sentiment class:\n")

print(
  
  as.data.frame(best_class_models),
  
  row.names = FALSE,
  
  digits = 8
)

cat("\nTotal Logistic Regression class support:",
    
    sum(lr_per_class_metrics$support), "\n")

cat("Total Naive Bayes class support:",
    
    sum(nb_per_class_metrics$support), "\n")

cat("\nPer-class support validation: PASSED\n")

cat("Macro metric consistency validation: PASSED\n")

cat("Per-class performance evaluation PASSED.\n")

# ============================================================
# SECTION 32: MAJORITY-CLASS BASELINE COMPARISON
# ============================================================

# Determine the majority class using training data only

training_class_counts <- table(y_train)

majority_class <- names(training_class_counts)[
  which.max(training_class_counts)
]

majority_class_percentage <- (
  max(training_class_counts) /
    sum(training_class_counts)
) * 100

# Generate baseline predictions for all testing records

baseline_predicted <- rep(
  
  majority_class,
  
  nrow(test_data)
)

# Construct the baseline prediction dataset

baseline_predictions <- data.frame(
  
  record_id = test_data$record_id,
  
  actual = as.character(y_test),
  
  predicted = baseline_predicted,
  
  model = "Majority-Class Baseline",
  
  stringsAsFactors = FALSE
)

# Construct the baseline confusion matrix

baseline_confusion_matrix <- table(
  
  Actual = factor(
    
    baseline_predictions$actual,
    
    levels = evaluation_classes
  ),
  
  Predicted = factor(
    
    baseline_predictions$predicted,
    
    levels = evaluation_classes
  )
)

# Calculate baseline evaluation metrics

baseline_metrics <- calculate_model_metrics(
  
  confusion_matrix = baseline_confusion_matrix,
  
  model_name = "Majority-Class Baseline"
)

# Calculate baseline per-class metrics

baseline_per_class_metrics <- calculate_per_class_metrics(
  
  confusion_matrix = baseline_confusion_matrix,
  
  model_name = "Majority-Class Baseline"
)

# Validate baseline predictions and evaluation

stopifnot(
  
  majority_class %in% evaluation_classes,
  
  nrow(baseline_predictions) ==
    nrow(test_data),
  
  !anyNA(baseline_predictions),
  
  sum(duplicated(
    baseline_predictions$record_id
  )) == 0,
  
  all(
    baseline_predictions$predicted ==
      majority_class
  ),
  
  identical(
    
    baseline_predictions$record_id,
    
    test_data$record_id
  ),
  
  all(
    
    baseline_predictions$actual ==
      as.character(evaluation_actual)
  ),
  
  sum(baseline_confusion_matrix) ==
    nrow(test_data),
  
  isTRUE(all.equal(
    
    baseline_metrics$accuracy,
    
    mean(
      baseline_predictions$actual ==
        baseline_predictions$predicted
    )
  )),
  
  isTRUE(all.equal(
    
    baseline_metrics$macro_f1,
    
    mean(baseline_per_class_metrics$f1)
  ))
)

# Combine trained model and baseline results

r_baseline_comparison <- bind_rows(
  
  r_model_metrics,
  
  baseline_metrics
)

# Calculate improvements over the baseline

r_baseline_comparison <- r_baseline_comparison %>%
  
  mutate(
    
    accuracy_gain_pp = (
      accuracy - baseline_metrics$accuracy
    ) * 100,
    
    macro_f1_gain_pp = (
      macro_f1 - baseline_metrics$macro_f1
    ) * 100
  )

# Convert evaluation metrics into percentages

r_baseline_comparison_percent <-
  r_baseline_comparison %>%
  
  mutate(
    
    across(
      
      all_of(metric_columns),
      
      ~ round(.x * 100, 4)
    ),
    
    accuracy_gain_pp = round(
      accuracy_gain_pp, 4
    ),
    
    macro_f1_gain_pp = round(
      macro_f1_gain_pp, 4
    )
  )

# Determine whether the trained models outperform the baseline

lr_beats_baseline_accuracy <-
  lr_metrics$accuracy >
  baseline_metrics$accuracy

nb_beats_baseline_accuracy <-
  nb_metrics$accuracy >
  baseline_metrics$accuracy

lr_beats_baseline_f1 <-
  lr_metrics$macro_f1 >
  baseline_metrics$macro_f1

nb_beats_baseline_f1 <-
  nb_metrics$macro_f1 >
  baseline_metrics$macro_f1

# Create the baseline improvement summary

baseline_improvement_summary <- data.frame(
  
  model = c(
    
    "Logistic Regression",
    
    "Multinomial Naive Bayes"
  ),
  
  beats_baseline_accuracy = c(
    
    lr_beats_baseline_accuracy,
    
    nb_beats_baseline_accuracy
  ),
  
  beats_baseline_macro_f1 = c(
    
    lr_beats_baseline_f1,
    
    nb_beats_baseline_f1
  ),
  
  stringsAsFactors = FALSE
)

# Validate the combined comparison

stopifnot(
  
  nrow(r_baseline_comparison) == 3,
  
  !anyNA(r_baseline_comparison),
  
  all(is.finite(
    
    as.matrix(
      r_baseline_comparison[, metric_columns]
    )
  )),
  
  all(
    
    as.matrix(
      r_baseline_comparison[, metric_columns]
    ) >= 0
  ),
  
  all(
    
    as.matrix(
      r_baseline_comparison[, metric_columns]
    ) <= 1
  )
)

# Display baseline evaluation results

cat("\nMEMBER 3 - MAJORITY-CLASS BASELINE\n\n")

cat("Training class distribution:\n")

print(training_class_counts)

cat("\nMajority class:",
    
    majority_class, "\n")

cat("Majority class training percentage:",
    
    round(majority_class_percentage, 4),
    
    "%\n")

cat("Total baseline predictions:",
    
    nrow(baseline_predictions), "\n")

cat("\nBaseline predicted sentiment distribution:\n")

print(table(
  
  factor(
    
    baseline_predictions$predicted,
    
    levels = evaluation_classes
  )
))

cat("\nBaseline confusion matrix:\n")

print(baseline_confusion_matrix)

cat("\nBaseline evaluation metrics:\n")

print(
  
  as.data.frame(baseline_metrics),
  
  row.names = FALSE,
  
  digits = 8
)

cat("\nBaseline per-class evaluation:\n")

print(
  
  as.data.frame(baseline_per_class_metrics),
  
  row.names = FALSE,
  
  digits = 8
)

cat("\nModel comparison against baseline (percentages):\n")

print(
  
  as.data.frame(
    r_baseline_comparison_percent
  ),
  
  row.names = FALSE
)

cat("\nBaseline improvement validation:\n")

print(
  
  baseline_improvement_summary,
  
  row.names = FALSE
)

cat("\nBaseline prediction record alignment:",
    
    identical(
      
      baseline_predictions$record_id,
      
      test_data$record_id
      
    ), "\n")

cat("Baseline selected using training data only: TRUE\n")

cat("Baseline comparison validation PASSED.\n")

# ============================================================
# SECTION 33: COMBINED MODEL COMPARISON AND RESULTS EXPORT
# ============================================================

# Ensure the Member 3 output directory exists

dir.create(
  "outputs/member3",
  recursive = TRUE,
  showWarnings = FALSE
)

# Combine predictions from both trained R models

r_predictions <- bind_rows(
  lr_predictions,
  nb_predictions
) %>%
  select(
    record_id,
    actual,
    predicted,
    model
  ) %>%
  mutate(
    across(everything(), as.character)
  )

# Prepare overall performance metrics

r_metrics <- r_model_metrics %>%
  select(
    platform,
    model,
    accuracy,
    macro_precision,
    macro_recall,
    macro_f1
  ) %>%
  mutate(
    n_train = nrow(train_data),
    n_test = nrow(test_data)
  )

# Prepare per-class performance metrics

r_class_metrics <- r_per_class_metrics

# Define a function to format confusion matrices

format_confusion_matrix <- function(
    confusion_matrix,
    model_name) {
  
  matrix_df <- as.data.frame(
    confusion_matrix,
    stringsAsFactors = FALSE
  )
  
  names(matrix_df) <- c(
    "actual",
    "predicted",
    "count"
  )
  
  matrix_df %>%
    mutate(
      platform = "R",
      model = model_name,
      actual = as.character(actual),
      predicted = as.character(predicted),
      count = as.integer(count)
    ) %>%
    select(
      platform,
      model,
      actual,
      predicted,
      count
    )
}

# Combine all confusion matrices

r_confusion_matrices <- bind_rows(
  
  format_confusion_matrix(
    lr_confusion_matrix,
    "Logistic Regression"
  ),
  
  format_confusion_matrix(
    nb_confusion_matrix,
    "Multinomial Naive Bayes"
  ),
  
  format_confusion_matrix(
    baseline_confusion_matrix,
    "Majority-Class Baseline"
  )
)

# Validate combined prediction records

stopifnot(
  
  nrow(r_predictions) ==
    2 * nrow(test_data),
  
  !anyNA(r_predictions),
  
  nrow(r_metrics) == 2,
  
  nrow(r_class_metrics) == 4,
  
  nrow(r_confusion_matrices) == 12,
  
  all(
    r_predictions$actual %in%
      evaluation_classes
  ),
  
  all(
    r_predictions$predicted %in%
      evaluation_classes
  ),
  
  anyDuplicated(
    r_predictions[, c("model", "record_id")]
  ) == 0
)

# Verify test records and actual labels for each model

for (model_name in unique(r_predictions$model)) {
  
  model_predictions <- r_predictions %>%
    filter(model == model_name)
  
  stopifnot(
    
    nrow(model_predictions) ==
      nrow(test_data),
    
    identical(
      model_predictions$record_id,
      as.character(test_data$record_id)
    ),
    
    identical(
      model_predictions$actual,
      as.character(y_test)
    )
  )
}

# Validate confusion matrix totals

confusion_export_summary <- r_confusion_matrices %>%
  group_by(model) %>%
  summarise(
    total_predictions = sum(count),
    .groups = "drop"
  )

stopifnot(
  
  all(
    confusion_export_summary$total_predictions ==
      nrow(test_data)
  )
)

# Export overall model performance

write_csv(
  r_metrics,
  "outputs/member3/r_metrics.csv"
)

# Export per-class performance

write_csv(
  r_class_metrics,
  "outputs/member3/r_class_metrics.csv"
)

# Export combined model predictions

write_csv(
  r_predictions,
  "outputs/member3/r_predictions.csv"
)

# Export confusion matrices

write_csv(
  r_confusion_matrices,
  "outputs/member3/r_confusion_matrices.csv"
)

# Export majority-class baseline comparison

write_csv(
  r_baseline_comparison,
  "outputs/member3/r_baseline_comparison.csv"
)

# Export baseline predictions separately

write_csv(
  baseline_predictions,
  "outputs/member3/r_baseline_predictions.csv"
)

# Reload exported prediction records

exported_predictions <- read_csv(
  
  "outputs/member3/r_predictions.csv",
  
  col_types = cols(
    .default = col_character()
  ),
  
  show_col_types = FALSE
)

# Reload exported evaluation metrics

exported_metrics <- read_csv(
  
  "outputs/member3/r_metrics.csv",
  
  show_col_types = FALSE
)

# Reload exported per-class evaluation metrics

exported_class_metrics <- read_csv(
  
  "outputs/member3/r_class_metrics.csv",
  
  show_col_types = FALSE
)

# Verify that exported predictions match original predictions

stopifnot(
  
  identical(
    as.data.frame(exported_predictions),
    as.data.frame(r_predictions)
  )
)

# Reconstruct metrics using exported predictions only

reproduced_metrics <- bind_rows(
  
  lapply(
    
    unique(exported_predictions$model),
    
    function(model_name) {
      
      model_predictions <- exported_predictions %>%
        filter(model == model_name)
      
      reconstructed_matrix <- table(
        
        Actual = factor(
          model_predictions$actual,
          levels = evaluation_classes
        ),
        
        Predicted = factor(
          model_predictions$predicted,
          levels = evaluation_classes
        )
      )
      
      calculate_model_metrics(
        confusion_matrix = reconstructed_matrix,
        model_name = model_name
      )
    }
  )
)

# Append shared experiment size information

reproduced_metrics <- reproduced_metrics %>%
  mutate(
    n_train = nrow(train_data),
    n_test = as.integer(
      table(exported_predictions$model)[model]
    )
  )

# Reconstruct per-class metrics from exported predictions

reproduced_class_metrics <- bind_rows(
  
  lapply(
    
    unique(exported_predictions$model),
    
    function(model_name) {
      
      model_predictions <- exported_predictions %>%
        filter(model == model_name)
      
      reconstructed_matrix <- table(
        
        Actual = factor(
          model_predictions$actual,
          levels = evaluation_classes
        ),
        
        Predicted = factor(
          model_predictions$predicted,
          levels = evaluation_classes
        )
      )
      
      calculate_per_class_metrics(
        confusion_matrix = reconstructed_matrix,
        model_name = model_name
      )
    }
  )
)

# Align exported and reproduced overall metrics

exported_metrics_sorted <- exported_metrics %>%
  arrange(platform, model)

reproduced_metrics_sorted <- reproduced_metrics %>%
  arrange(platform, model)

# Verify reproduced overall metrics

overall_metrics_verified <- isTRUE(
  
  all.equal(
    
    as.data.frame(exported_metrics_sorted),
    
    as.data.frame(reproduced_metrics_sorted),
    
    tolerance = 1e-10,
    
    check.attributes = FALSE
  )
)

# Align exported and reproduced per-class metrics

exported_class_metrics_sorted <-
  exported_class_metrics %>%
  arrange(platform, model, class)

reproduced_class_metrics_sorted <-
  reproduced_class_metrics %>%
  arrange(platform, model, class)

# Verify reproduced per-class metrics

class_metrics_verified <- isTRUE(
  
  all.equal(
    
    as.data.frame(exported_class_metrics_sorted),
    
    as.data.frame(reproduced_class_metrics_sorted),
    
    tolerance = 1e-10,
    
    check.attributes = FALSE
  )
)

# Final reproducibility validation

stopifnot(
  
  overall_metrics_verified,
  
  class_metrics_verified
)

# Define expected evaluation output files

evaluation_output_files <- c(
  
  "r_metrics.csv",
  
  "r_class_metrics.csv",
  
  "r_predictions.csv",
  
  "r_confusion_matrices.csv",
  
  "r_baseline_comparison.csv",
  
  "r_baseline_predictions.csv"
)

evaluation_output_paths <- file.path(
  
  "outputs/member3",
  
  evaluation_output_files
)

# Verify all evaluation files exist and are not empty

stopifnot(
  
  all(file.exists(evaluation_output_paths)),
  
  all(file.info(evaluation_output_paths)$size > 0)
)

# Create prediction record summary

prediction_export_summary <- r_predictions %>%
  group_by(model) %>%
  summarise(
    
    total_predictions = n(),
    
    unique_record_ids = n_distinct(record_id),
    
    correct_predictions = sum(actual == predicted),
    
    incorrect_predictions = sum(actual != predicted),
    
    .groups = "drop"
  )

# Display final model evaluation summary

cat("\nMEMBER 3 - COMBINED MODEL COMPARISON\n\n")

cat("Final overall performance metrics:\n")

print(
  
  as.data.frame(r_metrics),
  
  row.names = FALSE,
  
  digits = 8
)

cat("\nFinal performance comparison including baseline:\n")

print(
  
  as.data.frame(r_baseline_comparison_percent),
  
  row.names = FALSE
)

cat("\nPrediction export summary:\n")

print(
  
  as.data.frame(prediction_export_summary),
  
  row.names = FALSE
)

cat("\nCombined prediction records:",
    
    nrow(r_predictions), "\n")

cat("Overall metric records:",
    
    nrow(r_metrics), "\n")

cat("Per-class metric records:",
    
    nrow(r_class_metrics), "\n")

cat("Confusion matrix records:",
    
    nrow(r_confusion_matrices), "\n")

cat("Baseline prediction records:",
    
    nrow(baseline_predictions), "\n")

# Display reproducibility verification

cat("\nMEMBER 3 - EVALUATION REPRODUCIBILITY\n\n")

cat("Metrics reproduced from exported predictions:\n")

print(
  
  as.data.frame(reproduced_metrics),
  
  row.names = FALSE,
  
  digits = 8
)

cat("\nOverall metrics reproduced successfully:",
    
    overall_metrics_verified, "\n")

cat("Per-class metrics reproduced successfully:",
    
    class_metrics_verified, "\n")

cat("All evaluation output files exist:",
    
    all(file.exists(evaluation_output_paths)), "\n")

# Display generated evaluation files

cat("\nMEMBER 3 - EVALUATION OUTPUT FILES\n\n")

print(evaluation_output_files)

cat("\nEvaluation file information:\n")

print(
  
  file.info(evaluation_output_paths)[
    , c("size", "mtime")
  ]
)

cat("\nNew evaluation output files:",
    
    length(evaluation_output_files), "\n")

cat("Total Member 3 output files:",
    
    length(list.files("outputs/member3")), "\n")

cat("\nCombined prediction validation PASSED.\n")

cat("Evaluation reproducibility validation PASSED.\n")

cat("Evaluation output validation PASSED.\n")

cat("\n====================================\n")

cat("MEMBER 3 PERFORMANCE EVALUATION COMPLETE\n")

cat("====================================\n")

# ============================================================
# SECTION 34: VISUALISATION SETUP AND STYLING
# ============================================================

library(ggplot2)

# Create Member 3 visualisation directory

visual_dir <- "visualisations/member3"

dir.create(
  visual_dir,
  recursive = TRUE,
  showWarnings = FALSE
)

# Define model colour palette

model_colours <- c(
  
  "Logistic Regression" = "#2563EB",
  
  "Multinomial Naive Bayes" = "#EA580C",
  
  "Majority-Class Baseline" = "#94A3B8"
)

# Define sentiment colour palette

sentiment_colours <- c(
  
  "negative" = "#DC2626",
  
  "positive" = "#0D9488"
)

# Define consistent model order

visual_model_order <- c(
  
  "Logistic Regression",
  
  "Multinomial Naive Bayes",
  
  "Majority-Class Baseline"
)

# Define common publication-quality theme

member3_theme <- theme_minimal(
  base_size = 12,
  base_family = "sans"
) +
  
  theme(
    
    plot.title = element_text(
      size = 18,
      face = "bold",
      colour = "#1E293B"
    ),
    
    plot.subtitle = element_text(
      size = 11,
      colour = "#64748B",
      margin = margin(b = 12)
    ),
    
    plot.caption = element_text(
      size = 9,
      colour = "#64748B",
      hjust = 0,
      margin = margin(t = 12)
    ),
    
    axis.title = element_text(
      size = 12,
      face = "bold",
      colour = "#334155"
    ),
    
    axis.text = element_text(
      size = 11,
      colour = "#334155"
    ),
    
    legend.title = element_text(
      face = "bold",
      size = 11
    ),
    
    legend.text = element_text(
      size = 10
    ),
    
    legend.position = "bottom",
    
    panel.grid.minor = element_blank(),
    
    panel.grid.major = element_line(
      colour = "#E2E8F0"
    ),
    
    plot.background = element_rect(
      fill = "white",
      colour = NA
    ),
    
    panel.background = element_rect(
      fill = "white",
      colour = NA
    ),
    
    plot.margin = margin(
      18, 22, 18, 22
    )
  )

# Define reusable figure export function

save_member3_plot <- function(
    plot_object,
    filename,
    width = 9,
    height = 6) {
  
  output_path <- file.path(
    visual_dir,
    filename
  )
  
  ggsave(
    
    filename = output_path,
    
    plot = plot_object,
    
    device = "png",
    
    width = width,
    
    height = height,
    
    units = "in",
    
    dpi = 300,
    
    bg = "white"
  )
  
  stopifnot(
    
    file.exists(output_path),
    
    file.info(output_path)$size > 0
  )
  
  cat("Figure saved:", output_path, "\n")
  
  invisible(output_path)
}

# Validate visualisation inputs

stopifnot(
  
  dir.exists(visual_dir),
  
  nrow(r_metrics) == 2,
  
  nrow(r_class_metrics) == 4,
  
  nrow(r_confusion_matrices) == 12,
  
  nrow(r_baseline_comparison) == 3,
  
  nrow(vocabulary) == ncol(x_train),
  
  overall_metrics_verified,
  
  class_metrics_verified
)

# Display setup summary

cat("\nMEMBER 3 - VISUALISATION SETUP\n\n")

cat("ggplot2 version:",
    as.character(packageVersion("ggplot2")), "\n")

cat("Visualisation directory:",
    visual_dir, "\n")

cat("Directory exists:",
    dir.exists(visual_dir), "\n")

cat("Figure format: PNG\n")

cat("Figure resolution: 300 DPI\n")

cat("Figure background: White\n")

cat("\nModel colour palette:\n")

print(model_colours)

cat("\nSentiment colour palette:\n")

print(sentiment_colours)

cat("\nVisualisation input validation PASSED.\n")

cat("Publication-quality theme prepared.\n")

cat("Visualisation setup PASSED.\n")

# ============================================================
# SECTION 35: LOGISTIC REGRESSION CONFUSION MATRIX
# ============================================================

# Define reusable confusion matrix plotting function

create_confusion_plot <- function(
    confusion_matrix,
    model_name) {
  
  # Convert confusion matrix into plotting data
  
  plot_data <- as.data.frame(
    confusion_matrix,
    stringsAsFactors = FALSE
  )
  
  names(plot_data) <- c(
    "actual",
    "predicted",
    "count"
  )
  
  # Calculate percentages within each actual class
  
  plot_data <- plot_data %>%
    
    group_by(actual) %>%
    
    mutate(
      
      row_percentage = count / sum(count)
      
    ) %>%
    
    ungroup() %>%
    
    mutate(
      
      actual = factor(
        actual,
        levels = c("negative", "positive")
      ),
      
      predicted = factor(
        predicted,
        levels = c("negative", "positive")
      ),
      
      cell_label = sprintf(
        "%d\n(%.1f%%)",
        count,
        row_percentage * 100
      ),
      
      label_colour = ifelse(
        row_percentage >= 0.55,
        "white",
        "#16334E"
      )
    )
  
  # Validate plotting data
  
  stopifnot(
    
    nrow(plot_data) == 4,
    
    sum(plot_data$count) ==
      sum(confusion_matrix),
    
    all(is.finite(
      plot_data$row_percentage
    ))
  )
  
  # Calculate model accuracy
  
  plot_accuracy <- sum(
    diag(confusion_matrix)
  ) / sum(confusion_matrix)
  
  # Construct confusion matrix heatmap
  
  ggplot(
    
    plot_data,
    
    aes(
      x = predicted,
      y = actual,
      fill = row_percentage
    )
    
  ) +
    
    geom_tile(
      
      colour = "white",
      
      linewidth = 2
    ) +
    
    geom_text(
      
      aes(
        label = cell_label,
        colour = label_colour
      ),
      
      size = 7,
      
      fontface = "bold",
      
      show.legend = FALSE
    ) +
    
    scale_colour_identity() +
    guides(
      fill = guide_colourbar(
        direction = "horizontal",
        theme = theme(
          legend.key.width = grid::unit(3.5, "in"),
          legend.key.height = grid::unit(0.2, "in"),
          legend.title.position = "top",
          legend.text.position = "bottom"
        )
      )
    ) +
    
    scale_fill_gradient(
      
      low = "#EFF6FF",
      
      high = "#1E3A8A",
      
      limits = c(0, 1),
      
      breaks = seq(0, 1, 0.25),
      
      labels = scales::label_percent(),
      
      name = "Actual class percentage"
    ) +
    
    scale_x_discrete(
      
      position = "top",
      
      labels = c(
        "negative" = "Negative",
        "positive" = "Positive"
      ),
      
      expand = c(0, 0)
    ) +
    
    scale_y_discrete(
      
      limits = c("positive", "negative"),
      
      labels = c(
        "negative" = "Negative",
        "positive" = "Positive"
      ),
      
      expand = c(0, 0)
    ) +
    
    coord_fixed() +
    
    labs(
      
      title = paste(
        model_name,
        "- Confusion Matrix"
      ),
      
      subtitle = sprintf(
        
        "R classification | Test records: %d | Accuracy: %.2f%%",
        
        sum(confusion_matrix),
        
        plot_accuracy * 100
      ),
      
      x = "Predicted sentiment",
      
      y = "Actual sentiment",
      
      caption = paste(
        
        "Source: Member 3 held-out test predictions.",
        
        "\nPercentages are calculated within each actual sentiment class."
      )
    ) +
    
    member3_theme +
    
    theme(
      
      panel.grid = element_blank(),
      
      axis.ticks = element_blank(),
      
      legend.position = "bottom"
    )
}

# Generate Logistic Regression confusion matrix

p_lr_confusion <- create_confusion_plot(
  
  confusion_matrix = lr_confusion_matrix,
  
  model_name = "Logistic Regression"
)

# Export the figure

lr_confusion_plot_path <- save_member3_plot(
  
  plot_object = p_lr_confusion,
  
  filename = "r_confusion_lr.png",
  
  width = 9,
  
  height = 7
)

# Display the figure in RStudio

print(p_lr_confusion)

# Display validation results

cat("\nMEMBER 3 - LR CONFUSION MATRIX VISUALISATION\n\n")

print(lr_confusion_matrix)

cat("\nAccuracy:",
    round(lr_metrics$accuracy * 100, 4),
    "%\n")

cat("Figure exists:",
    file.exists(lr_confusion_plot_path), "\n")

cat("Figure size (KB):",
    
    round(
      file.info(lr_confusion_plot_path)$size /
        1024,
      2
    ), "\n")

cat("Figure resolution: 2700 x 2100 pixels\n")

cat("LR confusion matrix visualisation PASSED.\n")

# ============================================================
# SECTION 36: MULTINOMIAL NAIVE BAYES CONFUSION MATRIX
# ============================================================

# Generate Multinomial Naive Bayes confusion matrix

p_nb_confusion <- create_confusion_plot(
  
  confusion_matrix = nb_confusion_matrix,
  
  model_name = "Multinomial Naive Bayes"
)

# Export the figure

nb_confusion_plot_path <- save_member3_plot(
  
  plot_object = p_nb_confusion,
  
  filename = "r_confusion_nb.png",
  
  width = 9,
  
  height = 7
)

# Display the figure in RStudio

print(p_nb_confusion)

# Display validation results

cat("\nMEMBER 3 - NB CONFUSION MATRIX VISUALISATION\n\n")

print(nb_confusion_matrix)

cat("\nAccuracy:",
    
    round(nb_metrics$accuracy * 100, 4),
    
    "%\n")

cat("Figure exists:",
    
    file.exists(nb_confusion_plot_path), "\n")

cat("Figure size (KB):",
    
    round(
      
      file.info(nb_confusion_plot_path)$size /
        1024,
      
      2
      
    ), "\n")

cat("Figure resolution: 2700 x 2100 pixels\n")


cat("NB confusion matrix visualisation PASSED.\n")

# ============================================================
# SECTION 37: OVERALL MODEL PERFORMANCE COMPARISON
# ============================================================

# Reshape performance metrics for visualisation

performance_plot_data <- r_metrics %>%
  select(
    model,
    accuracy,
    macro_precision,
    macro_recall,
    macro_f1
  ) %>%
  tidyr::pivot_longer(
    cols = -model,
    names_to = "metric",
    values_to = "score"
  ) %>%
  mutate(
    model = factor(
      model,
      levels = visual_model_order
    ),
    metric = factor(
      metric,
      levels = c(
        "accuracy",
        "macro_precision",
        "macro_recall",
        "macro_f1"
      ),
      labels = c(
        "Accuracy",
        "Macro Precision",
        "Macro Recall",
        "Macro F1"
      )
    )
  )

# Validate plotting data

stopifnot(
  nrow(performance_plot_data) == 8,
  !anyNA(performance_plot_data),
  all(performance_plot_data$score >= 0),
  all(performance_plot_data$score <= 1)
)

# Define consistent bar positioning

performance_dodge <- position_dodge(
  width = 0.8
)

# Generate overall performance comparison

p_performance <- ggplot(
  performance_plot_data,
  aes(
    x = metric,
    y = score,
    fill = model
  )
) +
  
  geom_col(
    position = performance_dodge,
    width = 0.7
  ) +
  
  geom_text(
    aes(
      label = sprintf(
        "%.2f%%",
        score * 100
      )
    ),
    position = performance_dodge,
    vjust = -0.5,
    size = 3.6,
    fontface = "bold",
    colour = "#334155"
  ) +
  
  scale_fill_manual(
    values = model_colours
  ) +
  
  scale_y_continuous(
    limits = c(0, 1),
    breaks = seq(0, 1, 0.25),
    labels = scales::label_percent(),
    expand = expansion(mult = c(0, 0.05))
  ) +
  
  labs(
    title = "R Model Performance Comparison",
    
    subtitle = sprintf(
      "Held-out test set | %d testing records",
      nrow(test_data)
    ),
    
    x = NULL,
    y = "Performance score",
    fill = "Model",
    
    caption = paste(
      "Source: Member 3 held-out test predictions.",
      "\nMacro metrics give equal weight to both sentiment classes."
    )
  ) +
  
  member3_theme +
  
  theme(
    panel.grid.major.x = element_blank()
  )

# Export the figure

performance_plot_path <- save_member3_plot(
  plot_object = p_performance,
  filename = "r_performance_comparison.png",
  width = 11,
  height = 7
)

# Display figure in RStudio

print(p_performance)

# Display validation

cat("\nMEMBER 3 - OVERALL PERFORMANCE VISUALISATION\n\n")

print(
  as.data.frame(performance_plot_data),
  row.names = FALSE
)

cat("\nTotal plotted metric values:",
    nrow(performance_plot_data), "\n")

cat("Figure exists:",
    file.exists(performance_plot_path), "\n")

cat("Figure size (KB):",
    round(
      file.info(performance_plot_path)$size / 1024,
      2
    ), "\n")

cat("Overall performance visualisation PASSED.\n")

# ============================================================
# SECTION 38: PER-CLASS PERFORMANCE VISUALISATION
# ============================================================

# Reshape class-specific evaluation metrics

per_class_plot_data <- r_class_metrics %>%
  select(
    model,
    class,
    precision,
    recall,
    f1,
    support
  ) %>%
  tidyr::pivot_longer(
    cols = c(precision, recall, f1),
    names_to = "metric",
    values_to = "score"
  ) %>%
  mutate(
    model = factor(
      model,
      levels = visual_model_order
    ),
    
    metric = factor(
      metric,
      levels = c(
        "precision",
        "recall",
        "f1"
      ),
      labels = c(
        "Precision",
        "Recall",
        "F1-score"
      )
    ),
    
    sentiment = factor(
      class,
      levels = c(
        "negative",
        "positive"
      ),
      labels = c(
        "Negative sentiment",
        "Positive sentiment"
      )
    )
  )

# Validate plotting data

stopifnot(
  nrow(per_class_plot_data) == 12,
  !anyNA(per_class_plot_data),
  all(per_class_plot_data$score >= 0),
  all(per_class_plot_data$score <= 1)
)

# Define bar positioning

class_dodge <- position_dodge(
  width = 0.8
)

# Generate per-class comparison figure

p_per_class <- ggplot(
  per_class_plot_data,
  aes(
    x = metric,
    y = score,
    fill = model
  )
) +
  
  geom_col(
    position = class_dodge,
    width = 0.7
  ) +
  
  geom_text(
    aes(
      label = sprintf(
        "%.2f%%",
        score * 100
      )
    ),
    position = class_dodge,
    vjust = -0.5,
    size = 3.4,
    fontface = "bold",
    colour = "#334155"
  ) +
  
  facet_wrap(
    ~ sentiment,
    nrow = 1
  ) +
  
  scale_fill_manual(
    values = model_colours
  ) +
  
  scale_y_continuous(
    limits = c(0, 1),
    breaks = seq(0, 1, 0.25),
    labels = scales::label_percent(),
    expand = expansion(mult = c(0, 0.05))
  ) +
  
  labs(
    title = "Per-Class Performance Comparison",
    
    subtitle = sprintf(
      "Negative support: %d | Positive support: %d",
      sum(y_test == "negative"),
      sum(y_test == "positive")
    ),
    
    x = NULL,
    y = "Performance score",
    fill = "Model",
    
    caption = paste(
      "Source: Member 3 per-class evaluation.",
      "\nBoth models were evaluated on identical testing records."
    )
  ) +
  
  member3_theme +
  
  theme(
    panel.grid.major.x = element_blank(),
    
    strip.background = element_rect(
      fill = "#E2E8F0",
      colour = NA
    ),
    
    strip.text = element_text(
      face = "bold",
      size = 12,
      colour = "#334155"
    ),
    
    panel.spacing = grid::unit(
      1.5,
      "lines"
    )
  )

# Export the figure

per_class_plot_path <- save_member3_plot(
  plot_object = p_per_class,
  filename = "r_per_class_comparison.png",
  width = 12,
  height = 7
)

# Display the figure

print(p_per_class)

# Display validation

cat("\nMEMBER 3 - PER-CLASS PERFORMANCE VISUALISATION\n\n")

print(
  as.data.frame(
    per_class_plot_data %>%
      select(model, class, metric, score)
  ),
  row.names = FALSE
)

cat("\nTotal plotted metric values:",
    nrow(per_class_plot_data), "\n")

cat("Negative class support:",
    sum(y_test == "negative"), "\n")

cat("Positive class support:",
    sum(y_test == "positive"), "\n")

cat("Figure exists:",
    file.exists(per_class_plot_path), "\n")

cat("Figure size (KB):",
    round(
      file.info(per_class_plot_path)$size / 1024,
      2
    ), "\n")

cat("Per-class performance visualisation PASSED.\n")

# ============================================================
# SECTION 39: MAJORITY-CLASS BASELINE VISUALISATION
# ============================================================

# Prepare baseline comparison plotting data

baseline_plot_data <- r_baseline_comparison %>%
  select(
    model,
    accuracy,
    macro_f1
  ) %>%
  tidyr::pivot_longer(
    cols = c(
      accuracy,
      macro_f1
    ),
    names_to = "metric",
    values_to = "score"
  ) %>%
  mutate(
    model = factor(
      model,
      levels = visual_model_order
    ),
    
    metric = factor(
      metric,
      levels = c(
        "accuracy",
        "macro_f1"
      ),
      labels = c(
        "Accuracy",
        "Macro F1-score"
      )
    )
  )

# Validate plotting data

stopifnot(
  nrow(baseline_plot_data) == 6,
  !anyNA(baseline_plot_data),
  all(baseline_plot_data$score >= 0),
  all(baseline_plot_data$score <= 1)
)

# Define bar positioning

baseline_dodge <- position_dodge(
  width = 0.85
)

# Generate baseline comparison figure

p_baseline <- ggplot(
  baseline_plot_data,
  aes(
    x = metric,
    y = score,
    fill = model
  )
) +
  
  geom_col(
    position = baseline_dodge,
    width = 0.75
  ) +
  
  geom_text(
    aes(
      label = sprintf(
        "%.2f%%",
        score * 100
      )
    ),
    position = baseline_dodge,
    vjust = -0.5,
    size = 3.8,
    fontface = "bold",
    colour = "#334155"
  ) +
  
  scale_fill_manual(
    values = model_colours
  ) +
  
  scale_y_continuous(
    limits = c(0, 1),
    breaks = seq(0, 1, 0.25),
    labels = scales::label_percent(),
    expand = expansion(mult = c(0, 0.05))
  ) +
  
  labs(
    title = "Performance Against Majority-Class Baseline",
    
    subtitle = sprintf(
      "Held-out test set | %d testing records",
      nrow(test_data)
    ),
    
    x = NULL,
    y = "Performance score",
    fill = NULL,
    
    caption = paste(
      "Source: Member 3 baseline evaluation.",
      "\nThe baseline predicts the most frequent training sentiment class."
    )
  ) +
  
  member3_theme +
  
  theme(
    panel.grid.major.x = element_blank()
  )

# Export the figure

baseline_plot_path <- save_member3_plot(
  plot_object = p_baseline,
  filename = "r_baseline_comparison.png",
  width = 12,
  height = 7
)

# Display the figure

print(p_baseline)

# Display validation

cat("\nMEMBER 3 - BASELINE COMPARISON VISUALISATION\n\n")

print(
  as.data.frame(baseline_plot_data),
  row.names = FALSE
)

cat("\nTotal plotted metric values:",
    nrow(baseline_plot_data), "\n")

cat("Majority-class baseline accuracy:",
    round(baseline_metrics$accuracy * 100, 4),
    "%\n")

cat("Majority-class baseline Macro F1:",
    round(baseline_metrics$macro_f1 * 100, 4),
    "%\n")

cat("Figure exists:",
    file.exists(baseline_plot_path), "\n")

cat("Figure size (KB):",
    round(
      file.info(baseline_plot_path)$size / 1024,
      2
    ), "\n")

cat("Baseline comparison visualisation PASSED.\n")

# ============================================================
# SECTION 40: TF-IDF FEATURE VISUALISATION
# ============================================================

# Calculate aggregate TF-IDF weights using training data only

tfidf_feature_summary <- train_tfidf_long %>%
  group_by(term) %>%
  summarise(
    total_tfidf = sum(tfidf),
    mean_tfidf_when_present = mean(tfidf),
    document_frequency = n_distinct(record_id),
    .groups = "drop"
  ) %>%
  arrange(desc(total_tfidf), term)

# Select the top 15 terms

tfidf_plot_data <- tfidf_feature_summary %>%
  slice_head(n = 15) %>%
  mutate(
    term = factor(
      term,
      levels = rev(term)
    )
  )

# Validate plotting data

stopifnot(
  nrow(tfidf_feature_summary) == ncol(x_train),
  nrow(tfidf_plot_data) == 15,
  !anyNA(tfidf_plot_data),
  all(is.finite(tfidf_plot_data$total_tfidf)),
  all(tfidf_plot_data$total_tfidf >= 0),
  all(as.character(tfidf_plot_data$term) %in%
        vocabulary$term),
  isTRUE(all.equal(
    sum(tfidf_feature_summary$total_tfidf),
    as.numeric(sum(x_train))
  ))
)

# Generate TF-IDF feature visualisation

p_tfidf <- ggplot(
  tfidf_plot_data,
  aes(
    x = total_tfidf,
    y = term
  )
) +
  
  geom_col(
    fill = "#2563EB",
    width = 0.7
  ) +
  
  geom_text(
    aes(
      label = sprintf("%.2f", total_tfidf)
    ),
    hjust = -0.15,
    size = 3.6,
    fontface = "bold",
    colour = "#334155"
  ) +
  
  scale_x_continuous(
    expand = expansion(
      mult = c(0, 0.18)
    )
  ) +
  
  labs(
    title = "Top 15 Terms by Total TF-IDF Weight",
    
    subtitle = sprintf(
      "Training documents: %d | Vocabulary: %d terms",
      nrow(train_data),
      nrow(vocabulary)
    ),
    
    x = "Total TF-IDF weight",
    y = "Term",
    
    caption = paste(
      "Source: Member 3 training-only TF-IDF features.",
      "\nWeights are summed across training documents.",
      "\nDisplayed terms are not a reduced model feature set."
    )
  ) +
  
  member3_theme +
  
  theme(
    panel.grid.major.y = element_blank()
  )

# Export figure

tfidf_plot_path <- save_member3_plot(
  plot_object = p_tfidf,
  filename = "r_tfidf.png",
  width = 10,
  height = 7
)

# Display figure

print(p_tfidf)

# Display validation results

cat("\nMEMBER 3 - TF-IDF FEATURE VISUALISATION\n\n")

cat("Total training features:",
    nrow(tfidf_feature_summary), "\n")

cat("Total displayed terms:",
    nrow(tfidf_plot_data), "\n")

cat("\nTop 15 terms by aggregate TF-IDF:\n")

print(
  as.data.frame(tfidf_plot_data),
  row.names = FALSE,
  digits = 6
)

cat("\nAggregate TF-IDF weight:",
    sum(tfidf_feature_summary$total_tfidf), "\n")

cat("Sparse matrix total TF-IDF weight:",
    sum(x_train), "\n")

cat("Figure exists:",
    file.exists(tfidf_plot_path), "\n")

cat("Figure size (KB):",
    round(
      file.info(tfidf_plot_path)$size / 1024,
      2
    ), "\n")

cat("TF-IDF feature visualisation PASSED.\n")

# ============================================================
# SECTION 41: LOGISTIC REGRESSION COEFFICIENT VISUALISATION
# ============================================================

# Combine the strongest positive and negative coefficients

lr_feature_plot_data <- bind_rows(
  
  lr_top_positive %>%
    select(term, coefficient),
  
  lr_top_negative %>%
    select(term, coefficient)
  
) %>%
  mutate(
    association = ifelse(
      coefficient > 0,
      "positive",
      "negative"
    )
  ) %>%
  arrange(coefficient) %>%
  mutate(
    term = factor(
      term,
      levels = term
    )
  )

# Validate coefficient plotting data

stopifnot(
  nrow(lr_feature_plot_data) == 20,
  !anyNA(lr_feature_plot_data),
  all(is.finite(lr_feature_plot_data$coefficient)),
  sum(lr_feature_plot_data$coefficient > 0) == 10,
  sum(lr_feature_plot_data$coefficient < 0) == 10,
  anyDuplicated(lr_feature_plot_data$term) == 0
)

# Create reusable signed-feature plotting function

create_feature_association_plot <- function(
    plot_data,
    value_column,
    plot_title,
    plot_subtitle,
    axis_title,
    plot_caption) {
  
  plot_data$weight <- plot_data[[value_column]]
  
  plot_data$label_position <- ifelse(
    plot_data$weight < 0,
    1.15,
    -0.15
  )
  
  # Use symmetric axis limits
  
  axis_limit <- max(
    abs(plot_data$weight)
  ) * 1.25
  
  ggplot(
    plot_data,
    aes(
      x = weight,
      y = term,
      fill = association
    )
  ) +
    
    geom_vline(
      xintercept = 0,
      colour = "#64748B",
      linewidth = 0.6
    ) +
    
    geom_col(
      width = 0.72
    ) +
    
    geom_text(
      aes(
        label = sprintf("%.3f", weight),
        hjust = label_position
      ),
      size = 3.4,
      fontface = "bold",
      colour = "#334155"
    ) +
    
    scale_fill_manual(
      values = sentiment_colours,
      breaks = c("negative", "positive"),
      labels = c(
        "Negative association",
        "Positive association"
      )
    ) +
    
    scale_x_continuous(
      limits = c(-axis_limit, axis_limit),
      expand = expansion(
        mult = c(0.02, 0.02)
      )
    ) +
    
    labs(
      title = plot_title,
      subtitle = plot_subtitle,
      x = axis_title,
      y = "Term",
      fill = NULL,
      caption = plot_caption
    ) +
    
    member3_theme +
    
    theme(
      panel.grid.major.y = element_blank()
    )
}

# Generate Logistic Regression coefficient figure

p_lr_coefficients <- create_feature_association_plot(
  plot_data = lr_feature_plot_data,
  
  value_column = "coefficient",
  
  plot_title = "Logistic Regression Sentiment Associations",
  
  plot_subtitle = paste(
    "Top 10 positive and top 10 negative coefficients",
    "| L2 ridge regularisation"
  ),
  
  axis_title = "Logistic Regression coefficient",
  
  plot_caption = paste(
    "Source: Member 3 trained Logistic Regression model.",
    "\nPositive coefficients increase the predicted positive-class log odds,",
    "\nwhile negative coefficients decrease them, holding other features fixed."
  )
)

# Export figure

lr_coefficients_plot_path <- save_member3_plot(
  plot_object = p_lr_coefficients,
  filename = "r_lr_coefficients.png",
  width = 10,
  height = 9
)

# Display figure

print(p_lr_coefficients)

# Display validation results

cat("\nMEMBER 3 - LR COEFFICIENT VISUALISATION\n\n")

cat("Total displayed terms:",
    nrow(lr_feature_plot_data), "\n")

cat("Positive coefficients:",
    sum(lr_feature_plot_data$coefficient > 0), "\n")

cat("Negative coefficients:",
    sum(lr_feature_plot_data$coefficient < 0), "\n")

cat("\nPlotted coefficients:\n")

print(
  as.data.frame(lr_feature_plot_data),
  row.names = FALSE
)

cat("\nFigure exists:",
    file.exists(lr_coefficients_plot_path), "\n")

cat("Figure size (KB):",
    round(
      file.info(lr_coefficients_plot_path)$size / 1024,
      2
    ), "\n")

cat("LR coefficient visualisation PASSED.\n")

# ============================================================
# SECTION 42: NAIVE BAYES FEATURE VISUALISATION
# ============================================================

# Combine positive and negative sentiment-associated terms

nb_feature_plot_data <- bind_rows(
  
  nb_top_positive %>%
    select(term, log_likelihood_ratio),
  
  nb_top_negative %>%
    select(term, log_likelihood_ratio)
  
) %>%
  mutate(
    association = ifelse(
      log_likelihood_ratio > 0,
      "positive",
      "negative"
    )
  ) %>%
  arrange(log_likelihood_ratio) %>%
  mutate(
    term = factor(
      term,
      levels = term
    )
  )

# Validate plotting data

stopifnot(
  nrow(nb_feature_plot_data) == 20,
  !anyNA(nb_feature_plot_data),
  all(is.finite(
    nb_feature_plot_data$log_likelihood_ratio
  )),
  sum(nb_feature_plot_data$log_likelihood_ratio > 0) == 10,
  sum(nb_feature_plot_data$log_likelihood_ratio < 0) == 10,
  anyDuplicated(nb_feature_plot_data$term) == 0
)

# Generate Naive Bayes feature association figure

p_nb_features <- create_feature_association_plot(
  plot_data = nb_feature_plot_data,
  
  value_column = "log_likelihood_ratio",
  
  plot_title = "Naive Bayes Sentiment Associations",
  
  plot_subtitle = paste(
    "Top 10 positive and top 10 negative terms",
    "| Laplace smoothing = 1"
  ),
  
  axis_title = "Log-likelihood ratio",
  
  plot_caption = paste(
    "Source: Member 3 trained Multinomial Naive Bayes model.",
    "\nRatios compare positive-class and negative-class feature likelihoods.",
    "\nAssociations are model-specific and are not causal relationships."
  )
)

# Export figure

nb_feature_plot_path <- save_member3_plot(
  plot_object = p_nb_features,
  filename = "r_nb_feature_analysis.png",
  width = 10,
  height = 9
)

# Display figure

print(p_nb_features)

# Display validation results

cat("\nMEMBER 3 - NAIVE BAYES FEATURE VISUALISATION\n\n")

cat("Total displayed terms:",
    nrow(nb_feature_plot_data), "\n")

cat("Positive sentiment-associated terms:",
    sum(
      nb_feature_plot_data$log_likelihood_ratio > 0
    ), "\n")

cat("Negative sentiment-associated terms:",
    sum(
      nb_feature_plot_data$log_likelihood_ratio < 0
    ), "\n")

cat("\nPlotted log-likelihood ratios:\n")

print(
  as.data.frame(nb_feature_plot_data),
  row.names = FALSE
)

cat("\nAll plotted values are finite:",
    all(is.finite(
      nb_feature_plot_data$log_likelihood_ratio
    )), "\n")

cat("Figure exists:",
    file.exists(nb_feature_plot_path), "\n")

cat("Figure size (KB):",
    round(
      file.info(nb_feature_plot_path)$size / 1024,
      2
    ), "\n")

cat("Naive Bayes feature visualisation PASSED.\n")

# ============================================================
# SECTION 43: FINAL VISUALISATION VALIDATION
# ============================================================

# Define all expected visualisation files

expected_visualisations <- c(
  "r_confusion_lr.png",
  "r_confusion_nb.png",
  "r_performance_comparison.png",
  "r_per_class_comparison.png",
  "r_baseline_comparison.png",
  "r_tfidf.png",
  "r_lr_coefficients.png",
  "r_nb_feature_analysis.png"
)

# Define expected pixel dimensions

expected_width <- c(
  2700, 2700, 3300, 3600,
  3600, 3000, 3000, 3000
)

expected_height <- c(
  2100, 2100, 2100, 2100,
  2100, 2100, 2700, 2700
)

# Construct figure file paths

visualisation_paths <- file.path(
  visual_dir,
  expected_visualisations
)

# Validate file existence and size

stopifnot(
  length(expected_visualisations) == 8,
  all(file.exists(visualisation_paths)),
  all(file.info(visualisation_paths)$size > 0)
)

# Define a function to read actual PNG pixel dimensions

read_png_dimensions <- function(path) {
  
  connection <- file(path, open = "rb")
  
  on.exit(close(connection))
  
  header <- readBin(
    connection,
    what = "raw",
    n = 24
  )
  
  # Validate PNG signature and header type
  
  stopifnot(
    length(header) == 24,
    
    identical(
      header[1:8],
      as.raw(
        c(137, 80, 78, 71, 13, 10, 26, 10)
      )
    ),
    
    rawToChar(header[13:16]) == "IHDR"
  )
  
  # Extract width and height from PNG header
  
  readBin(
    header[17:24],
    what = "integer",
    n = 2,
    size = 4,
    endian = "big"
  )
}

# Read actual figure dimensions

actual_dimensions <- t(
  vapply(
    visualisation_paths,
    read_png_dimensions,
    integer(2)
  )
)

# Create visualisation validation summary

visualisation_summary <- data.frame(
  
  filename = expected_visualisations,
  
  width_pixels = actual_dimensions[, 1],
  
  height_pixels = actual_dimensions[, 2],
  
  size_KB = round(
    file.info(visualisation_paths)$size / 1024,
    2
  ),
  
  file_exists = file.exists(
    visualisation_paths
  ),
  
  dimensions_match = (
    actual_dimensions[, 1] == expected_width &
      actual_dimensions[, 2] == expected_height
  ),
  
  stringsAsFactors = FALSE,
  
  row.names = NULL
)

# Verify all figure dimensions

stopifnot(
  nrow(visualisation_summary) == 8,
  all(visualisation_summary$file_exists),
  all(visualisation_summary$dimensions_match),
  all(visualisation_summary$size_KB > 0),
  overall_metrics_verified,
  class_metrics_verified
)

# Export visualisation summary

write_csv(
  visualisation_summary,
  file.path(
    output_dir,
    "r_visualisation_summary.csv"
  )
)

# Verify the summary file was generated

stopifnot(
  file.exists(
    file.path(
      output_dir,
      "r_visualisation_summary.csv"
    )
  )
)

# Display final visualisation results

cat("\nMEMBER 3 - FINAL VISUALISATION VALIDATION\n\n")

print(
  visualisation_summary,
  row.names = FALSE
)

cat("\nExpected visualisations:",
    length(expected_visualisations), "\n")

cat("Total PNG figures in directory:",
    length(list.files(
      visual_dir,
      pattern = "\\.png$"
    )), "\n")

cat("All required figures exist:",
    all(visualisation_summary$file_exists), "\n")

cat("All figure dimensions verified:",
    all(visualisation_summary$dimensions_match), "\n")

cat("All figures are non-empty:",
    all(file.info(visualisation_paths)$size > 0),
    "\n")

cat("Overall model metrics verified:",
    overall_metrics_verified, "\n")

cat("Per-class metrics verified:",
    class_metrics_verified, "\n")

cat("Visualisation summary exported:",
    file.exists(
      file.path(
        output_dir,
        "r_visualisation_summary.csv"
      )
    ), "\n")

cat("Total Member 3 output files:",
    length(list.files(output_dir)), "\n")

cat("\nFinal visualisation validation PASSED.\n")

cat("\n====================================\n")
cat("MEMBER 3 DATA VISUALISATION COMPLETE\n")
cat("====================================\n")

# ============================================================
# SECTION 44: RUNTIME EXPERIMENT CONFIGURATION
# ============================================================

# Define runtime experiment settings

runtime_n_trials <- 3L

runtime_seed <- 42L

runtime_min_batch_seconds <- 0.5

runtime_max_repetitions <- 1024L

set.seed(runtime_seed)

# Define reusable batch timing function

runtime_measure_batch <- function(
    task,
    repetitions = 1L) {
  
  stopifnot(
    is.function(task),
    repetitions >= 1
  )
  
  start_time <- proc.time()[["elapsed"]]
  
  for (i in seq_len(repetitions)) {
    result <- task()
  }
  
  elapsed_seconds <-
    proc.time()[["elapsed"]] - start_time
  
  list(
    result = result,
    
    repetitions = repetitions,
    
    elapsed_seconds = elapsed_seconds,
    
    seconds_per_execution =
      elapsed_seconds / repetitions
  )
}

# Define repetition calibration function

runtime_calibrate <- function(task) {
  
  # Perform an unmeasured warm-up execution
  
  invisible(task())
  
  repetitions <- 1L
  
  repeat {
    
    measurement <- runtime_measure_batch(
      task,
      repetitions
    )
    
    if (
      measurement$elapsed_seconds >=
      runtime_min_batch_seconds
    ) {
      break
    }
    
    if (
      repetitions >= runtime_max_repetitions
    ) {
      warning(
        "Maximum repetitions reached before minimum timing duration."
      )
      
      break
    }
    
    repetitions <- min(
      repetitions * 2L,
      runtime_max_repetitions
    )
  }
  
  repetitions
}

# Validate experiment configuration

stopifnot(
  runtime_n_trials == 3L,
  runtime_min_batch_seconds > 0,
  runtime_max_repetitions >= 1,
  nrow(x_train) == nrow(train_data),
  nrow(x_test) == nrow(test_data),
  ncol(x_train) == ncol(x_test),
  overall_metrics_verified,
  class_metrics_verified
)

# Display runtime configuration

cat("\nMEMBER 3 - RUNTIME EXPERIMENT CONFIGURATION\n\n")

cat("Measured trials:",
    runtime_n_trials, "\n")

cat("Random seed:",
    runtime_seed, "\n")

cat("Minimum calibration batch duration:",
    runtime_min_batch_seconds, "seconds\n")

cat("Maximum batch repetitions:",
    runtime_max_repetitions, "\n")

cat("Training records:",
    nrow(train_data), "\n")

cat("Testing records:",
    nrow(test_data), "\n")

cat("Input features:",
    ncol(x_train), "\n")

cat("Timing method: Elapsed wall-clock time\n")

cat("Runtime summary statistic: Median\n")

cat("Warm-up executions excluded: TRUE\n")

cat("Disk input/output excluded: TRUE\n")

cat("Runtime experiment configuration PASSED.\n")

# ============================================================
# SECTION 45: HARDWARE AND SOFTWARE ENVIRONMENT
# ============================================================

# Retrieve operating system information

runtime_system_info <- Sys.info()

# Define Windows hardware information retrieval function

runtime_powershell <- function(command) {
  
  executable <- Sys.which("powershell.exe")
  
  if (
    .Platform$OS.type != "windows" ||
    !nzchar(executable)
  ) {
    return(NA_character_)
  }
  
  result <- tryCatch(
    
    suppressWarnings(
      system2(
        executable,
        args = c(
          "-NoProfile",
          "-NonInteractive",
          "-Command",
          shQuote(command)
        ),
        stdout = TRUE,
        stderr = TRUE
      )
    ),
    
    error = function(e) {
      NA_character_
    }
  )
  
  if (
    length(result) == 0 ||
    anyNA(result) ||
    !is.null(attr(result, "status"))
  ) {
    return(NA_character_)
  }
  
  paste(
    trimws(result),
    collapse = "; "
  )
}

# Retrieve processor information

runtime_cpu <- runtime_powershell(
  paste(
    "Get-CimInstance Win32_Processor",
    "| Select-Object -ExpandProperty Name"
  )
)

# Use processor environment variable as fallback

if (is.na(runtime_cpu) || !nzchar(runtime_cpu)) {
  
  runtime_cpu <- Sys.getenv(
    "PROCESSOR_IDENTIFIER",
    unset = "Not automatically detected"
  )
}

# Retrieve total physical memory

runtime_ram_bytes <- suppressWarnings(
  as.numeric(
    runtime_powershell(
      paste(
        "Get-CimInstance Win32_ComputerSystem",
        "| Select-Object -ExpandProperty TotalPhysicalMemory"
      )
    )
  )
)

runtime_ram_gib <- round(
  runtime_ram_bytes / (1024^3),
  2
)

# Retrieve CPU core information

runtime_logical_cores <- parallel::detectCores(
  logical = TRUE
)

# Define packages used in the R pipeline

runtime_packages <- c(
  "readr",
  "dplyr",
  "tidyr",
  "tidytext",
  "stringr",
  "stringi",
  "Matrix",
  "glmnet",
  "ggplot2"
)

# Retrieve package versions

runtime_package_versions <- vapply(
  runtime_packages,
  
  function(package_name) {
    as.character(
      packageVersion(package_name)
    )
  },
  
  character(1)
)

# Create hardware and software summary

runtime_environment <- data.frame(
  
  Parameter = c(
    "Platform",
    "Operating system",
    "OS release",
    "Architecture",
    "Processor",
    "Logical CPU cores",
    "Physical RAM (GiB)",
    "R version",
    "R platform",
    "Training records",
    "Testing records",
    "Input features",
    "Execution environment"
  ),
  
  Value = c(
    "R",
    runtime_system_info[["sysname"]],
    runtime_system_info[["release"]],
    runtime_system_info[["machine"]],
    runtime_cpu,
    as.character(runtime_logical_cores),
    
    ifelse(
      is.na(runtime_ram_gib),
      "Not automatically detected",
      as.character(runtime_ram_gib)
    ),
    
    R.version.string,
    R.version$platform,
    as.character(nrow(train_data)),
    as.character(nrow(test_data)),
    as.character(ncol(x_train)),
    "Local computer"
  ),
  
  stringsAsFactors = FALSE
)

# Prepare package version summary

runtime_package_summary <- data.frame(
  
  Package = names(runtime_package_versions),
  
  Version = unname(runtime_package_versions),
  
  stringsAsFactors = FALSE
)

# Export environment information

runtime_environment_path <- file.path(
  output_dir,
  "r_environment.txt"
)

writeLines(
  
  c(
    "MEMBER 3 - HARDWARE AND SOFTWARE ENVIRONMENT",
    
    "",
    
    paste(
      runtime_environment$Parameter,
      runtime_environment$Value,
      sep = ": "
    ),
    
    "",
    "R PACKAGE VERSIONS",
    "",
    
    paste(
      runtime_package_summary$Package,
      runtime_package_summary$Version,
      sep = ": "
    ),
    
    "",
    "R SESSION INFORMATION",
    "",
    
    capture.output(sessionInfo())
  ),
  
  con = runtime_environment_path
)

# Validate environment export

stopifnot(
  file.exists(runtime_environment_path),
  
  file.info(
    runtime_environment_path
  )$size > 0
)

# Display environment information

cat("\nMEMBER 3 - HARDWARE AND SOFTWARE ENVIRONMENT\n\n")

print(
  runtime_environment,
  row.names = FALSE
)

cat("\nPackage versions:\n")

print(
  runtime_package_summary,
  row.names = FALSE
)

cat("\nEnvironment information exported:",
    file.exists(runtime_environment_path), "\n")

cat("Hardware and software documentation PASSED.\n")

# ============================================================
# SECTION 46: TF-IDF FEATURE CONSTRUCTION BENCHMARK
# ============================================================

# Define a reusable feature reconstruction function

runtime_build_features <- function() {
  
  # Tokenise training documents
  
  rt_train_tokens <- train_data %>%
    
    select(record_id, text) %>%
    
    tidytext::unnest_tokens(
      term,
      text,
      token = tokenize_words,
      to_lower = FALSE
    ) %>%
    
    filter(
      !is.na(term),
      term != ""
    ) %>%
    
    anti_join(
      shared_stopwords,
      by = "term"
    )
  
  # Tokenise testing documents
  
  rt_test_tokens_all <- test_data %>%
    
    select(record_id, text) %>%
    
    tidytext::unnest_tokens(
      term,
      text,
      token = tokenize_words,
      to_lower = FALSE
    ) %>%
    
    filter(
      !is.na(term),
      term != ""
    ) %>%
    
    anti_join(
      shared_stopwords,
      by = "term"
    )
  
  # Construct vocabulary using training tokens only
  
  rt_vocabulary <- rt_train_tokens %>%
    
    group_by(term) %>%
    
    summarise(
      
      term_frequency = n(),
      
      document_frequency =
        n_distinct(record_id),
      
      .groups = "drop"
    ) %>%
    
    arrange(
      term,
      .locale = "C"
    ) %>%
    
    mutate(
      feature_index = row_number() - 1L,
      .before = 1
    )
  
  # Retain only recognised testing terms
  
  rt_test_tokens <- rt_test_tokens_all %>%
    
    semi_join(
      rt_vocabulary,
      by = "term"
    )
  
  # Calculate training-only IDF weights
  
  rt_idf_weights <- rt_vocabulary %>%
    
    mutate(
      
      idf = log(
        (nrow(train_data) + 1) /
          (document_frequency + 1)
      )
    )
  
  # Calculate training term frequencies and TF-IDF
  
  rt_train_tfidf <- rt_train_tokens %>%
    
    count(
      record_id,
      term,
      name = "tf"
    ) %>%
    
    left_join(
      
      rt_idf_weights %>%
        select(
          feature_index,
          term,
          idf
        ),
      
      by = "term"
    ) %>%
    
    mutate(
      tfidf = tf * idf
    )
  
  # Calculate testing term frequencies and TF-IDF
  
  rt_test_tfidf <- rt_test_tokens %>%
    
    count(
      record_id,
      term,
      name = "tf"
    ) %>%
    
    left_join(
      
      rt_idf_weights %>%
        select(
          feature_index,
          term,
          idf
        ),
      
      by = "term"
    ) %>%
    
    mutate(
      tfidf = tf * idf
    )
  
  # Construct sparse training matrix
  
  rt_x_train <- build_sparse_matrix(
    rt_train_tfidf,
    train_data,
    rt_vocabulary
  )
  
  # Construct sparse testing matrix
  
  rt_x_test <- build_sparse_matrix(
    rt_test_tfidf,
    test_data,
    rt_vocabulary
  )
  
  # Return reconstructed features
  
  list(
    x_train = rt_x_train,
    x_test = rt_x_test,
    vocabulary = rt_vocabulary,
    idf_weights = rt_idf_weights
  )
}

# Reconstruct features for correctness verification

runtime_feature_check <- runtime_build_features()

# Verify that reconstructed matrices match Stage 4

runtime_train_matrix_verified <- isTRUE(
  
  all.equal(
    runtime_feature_check$x_train,
    x_train,
    tolerance = 1e-12
  )
)

runtime_test_matrix_verified <- isTRUE(
  
  all.equal(
    runtime_feature_check$x_test,
    x_test,
    tolerance = 1e-12
  )
)

runtime_vocabulary_verified <- identical(
  
  runtime_feature_check$vocabulary$term,
  
  vocabulary$term
)

# Validate feature reconstruction before benchmarking

stopifnot(
  
  runtime_train_matrix_verified,
  
  runtime_test_matrix_verified,
  
  runtime_vocabulary_verified,
  
  identical(
    rownames(runtime_feature_check$x_train),
    train_data$record_id
  ),
  
  identical(
    rownames(runtime_feature_check$x_test),
    test_data$record_id
  )
)

# Calibrate repeated executions

runtime_feature_repetitions <- runtime_calibrate(
  runtime_build_features
)

# Create container for benchmark trials

runtime_feature_results <- vector(
  "list",
  runtime_n_trials
)

# Measure feature construction over three trials

for (trial in seq_len(runtime_n_trials)) {
  
  # Perform garbage collection outside timed section
  
  invisible(gc())
  
  measurement <- runtime_measure_batch(
    
    task = runtime_build_features,
    
    repetitions = runtime_feature_repetitions
  )
  
  # Verify reconstructed matrices outside timed section
  
  stopifnot(
    
    isTRUE(all.equal(
      measurement$result$x_train,
      x_train,
      tolerance = 1e-12
    )),
    
    isTRUE(all.equal(
      measurement$result$x_test,
      x_test,
      tolerance = 1e-12
    ))
  )
  
  # Store runtime results
  
  runtime_feature_results[[trial]] <- data.frame(
    
    trial = trial,
    
    repetitions = measurement$repetitions,
    
    batch_elapsed_seconds =
      measurement$elapsed_seconds,
    
    feature_seconds =
      measurement$seconds_per_execution
  )
}

# Combine repeated measurements

runtime_feature_trials <- bind_rows(
  runtime_feature_results
)

# Calculate median feature construction runtime

runtime_feature_median <- median(
  runtime_feature_trials$feature_seconds
)

# Validate timing results

stopifnot(
  
  nrow(runtime_feature_trials) ==
    runtime_n_trials,
  
  all(is.finite(
    runtime_feature_trials$feature_seconds
  )),
  
  all(
    runtime_feature_trials$feature_seconds > 0
  ),
  
  is.finite(runtime_feature_median),
  
  runtime_feature_median > 0
)

# Display feature benchmark results

cat("\nMEMBER 3 - FEATURE CONSTRUCTION BENCHMARK\n\n")

cat("Training matrix reconstruction verified:",
    runtime_train_matrix_verified, "\n")

cat("Testing matrix reconstruction verified:",
    runtime_test_matrix_verified, "\n")

cat("Vocabulary reconstruction verified:",
    runtime_vocabulary_verified, "\n")

cat("\nReconstructed training dimensions:\n")

print(
  dim(runtime_feature_check$x_train)
)

cat("\nReconstructed testing dimensions:\n")

print(
  dim(runtime_feature_check$x_test)
)

cat("\nCalibrated repetitions per trial:",
    runtime_feature_repetitions, "\n")

cat("\nFeature construction runtime trials:\n")

print(
  
  runtime_feature_trials,
  
  row.names = FALSE,
  
  digits = 8
)

cat("\nMinimum feature construction runtime:",
    
    min(runtime_feature_trials$feature_seconds),
    
    "seconds\n")

cat("Maximum feature construction runtime:",
    
    max(runtime_feature_trials$feature_seconds),
    
    "seconds\n")

cat("Median feature construction runtime:",
    
    runtime_feature_median,
    
    "seconds\n")

cat("\nAll runtime measurements are positive:",
    
    all(
      runtime_feature_trials$feature_seconds > 0
    ), "\n")

cat("Feature construction benchmark PASSED.\n")


# ============================================================
# SECTION 47: LOGISTIC REGRESSION RUNTIME BENCHMARK
# ============================================================

# Define the Logistic Regression training task

runtime_fit_lr <- function() {
  
  glmnet::glmnet(
    x = x_train,
    y = y_train_binary,
    family = "binomial",
    alpha = lr_alpha,
    lambda = lr_lambda,
    standardize = FALSE,
    intercept = TRUE,
    control = list(
      maxit = lr_maxit,
      thresh = 1e-7
    )
  )
}

# Train a model for prediction benchmarking

runtime_lr_model <- runtime_fit_lr()

# Define the Logistic Regression prediction task

runtime_predict_lr <- function() {
  
  probabilities <- as.numeric(
    predict(
      runtime_lr_model,
      newx = x_test,
      s = lr_lambda,
      type = "response"
    )
  )
  
  predicted <- ifelse(
    probabilities >= lr_threshold,
    "positive",
    "negative"
  )
  
  list(
    probabilities = probabilities,
    predicted = predicted
  )
}

# Verify reconstructed model predictions

runtime_lr_check <- runtime_predict_lr()

runtime_lr_verified <- identical(
  as.character(runtime_lr_check$predicted),
  as.character(lr_predictions$predicted)
)

stopifnot(
  runtime_lr_model$jerr == 0,
  runtime_lr_verified,
  length(runtime_lr_check$probabilities) ==
    nrow(test_data),
  isTRUE(all.equal(
    as.numeric(runtime_lr_check$probabilities),
    as.numeric(lr_probabilities),
    tolerance = 1e-8
  ))
)

cat("\nMEMBER 3 - LOGISTIC REGRESSION RUNTIME SETUP\n\n")

cat("Regularisation: L2 Ridge\n")
cat("Lambda:", lr_lambda, "\n")
cat("Training records:", nrow(x_train), "\n")
cat("Testing records:", nrow(x_test), "\n")
cat("Input features:", ncol(x_train), "\n")
cat("Model error code:", runtime_lr_model$jerr, "\n")
cat("Original predictions reproduced:", runtime_lr_verified, "\n")

cat("Logistic Regression runtime setup PASSED.\n")


# ============================================================
# SECTION 48: NAIVE BAYES RUNTIME BENCHMARK
# ============================================================

# Define the Naive Bayes training task

runtime_fit_nb <- function() {
  
  fit_multinomial_nb(
    x = x_train,
    y = y_train,
    smoothing = nb_smoothing,
    classes = evaluation_classes
  )
}

# Train a model for prediction benchmarking

runtime_nb_model <- runtime_fit_nb()

# Define the Naive Bayes prediction task

runtime_predict_nb <- function() {
  
  predict_multinomial_nb(
    model = runtime_nb_model,
    x = x_test
  )
}

# Verify reconstructed model predictions

runtime_nb_check <- runtime_predict_nb()

runtime_nb_verified <- identical(
  as.character(runtime_nb_check$predicted),
  as.character(nb_predictions$predicted)
)

stopifnot(
  runtime_nb_verified,
  length(runtime_nb_check$predicted) ==
    nrow(test_data),
  isTRUE(all.equal(
    runtime_nb_check$probabilities,
    nb_probabilities,
    tolerance = 1e-8
  ))
)

cat("\nMEMBER 3 - NAIVE BAYES RUNTIME SETUP\n\n")

cat("Model: Multinomial Naive Bayes\n")
cat("Laplace smoothing:", nb_smoothing, "\n")
cat("Training records:", nrow(x_train), "\n")
cat("Testing records:", nrow(x_test), "\n")
cat("Input features:", ncol(x_train), "\n")
cat("Original predictions reproduced:", runtime_nb_verified, "\n")

cat("Naive Bayes runtime setup PASSED.\n")


# ============================================================
# SECTION 49: REPEATED RUNTIME EXPERIMENTS
# ============================================================

# Define benchmark configurations

runtime_model_tasks <- list(
  
  "Logistic Regression" = list(
    fit = runtime_fit_lr,
    predict = runtime_predict_lr
  ),
  
  "Multinomial Naive Bayes" = list(
    fit = runtime_fit_nb,
    predict = runtime_predict_nb
  )
)

# Calibrate repetitions for each benchmark operation

runtime_calibration <- bind_rows(
  
  lapply(
    names(runtime_model_tasks),
    
    function(model_name) {
      
      tasks <- runtime_model_tasks[[model_name]]
      
      data.frame(
        model = model_name,
        
        fit_repetitions =
          runtime_calibrate(tasks$fit),
        
        predict_repetitions =
          runtime_calibrate(tasks$predict),
        
        stringsAsFactors = FALSE
      )
    }
  )
)

cat("\nMEMBER 3 - RUNTIME CALIBRATION\n\n")

print(runtime_calibration, row.names = FALSE)

# Prepare containers for measured results

runtime_results <- list()

runtime_batch_results <- list()

runtime_index <- 1L

# Conduct repeated experiments

for (trial in seq_len(runtime_n_trials)) {
  
  for (model_name in names(runtime_model_tasks)) {
    
    tasks <- runtime_model_tasks[[model_name]]
    
    calibration_row <- runtime_calibration[
      runtime_calibration$model == model_name,
    ]
    
    # Measure model training
    
    invisible(gc())
    
    fit_measurement <- runtime_measure_batch(
      task = tasks$fit,
      repetitions = calibration_row$fit_repetitions
    )
    
    # Validate the trained model outside timing
    
    if (model_name == "Logistic Regression") {
      
      stopifnot(
        fit_measurement$result$jerr == 0
      )
      
      fit_check <- ifelse(
        as.numeric(predict(
          fit_measurement$result,
          newx = x_test,
          s = lr_lambda,
          type = "response"
        )) > lr_threshold,
        "positive",
        "negative"
      )
      
      reference_predictions <- lr_predictions$predicted
      
    } else {
      
      fit_check <- predict_multinomial_nb(
        fit_measurement$result,
        x_test
      )$predicted
      
      reference_predictions <- nb_predictions$predicted
    }
    
    stopifnot(
      identical(
        as.character(fit_check),
        as.character(reference_predictions)
      )
    )
    
    # Measure model prediction
    
    invisible(gc())
    
    predict_measurement <- runtime_measure_batch(
      task = tasks$predict,
      repetitions = calibration_row$predict_repetitions
    )
    
    # Validate measured predictions outside timing
    
    stopifnot(
      identical(
        as.character(predict_measurement$result$predicted),
        as.character(reference_predictions)
      )
    )
    
    # Retrieve shared feature construction timing
    
    feature_row <- runtime_feature_trials[
      runtime_feature_trials$trial == trial,
    ]
    
    feature_time <- feature_row$feature_seconds
    
    fit_time <- fit_measurement$seconds_per_execution
    
    predict_time <- predict_measurement$seconds_per_execution
    
    # Calculate estimated total workflow time
    
    total_time <- feature_time +
      fit_time +
      predict_time
    
    # Store shared R-Spark runtime results
    
    runtime_results[[runtime_index]] <- data.frame(
      
      platform = "R",
      
      model = model_name,
      
      trial = trial,
      
      feature_seconds = feature_time,
      
      fit_seconds = fit_time,
      
      predict_seconds = predict_time,
      
      total_seconds = total_time,
      
      stringsAsFactors = FALSE
    )
    
    # Store detailed batch timing information
    
    runtime_batch_results[[runtime_index]] <- data.frame(
      
      platform = "R",
      
      model = model_name,
      
      trial = trial,
      
      feature_repetitions =
        feature_row$repetitions,
      
      feature_batch_seconds =
        feature_row$batch_elapsed_seconds,
      
      fit_repetitions =
        fit_measurement$repetitions,
      
      fit_batch_seconds =
        fit_measurement$elapsed_seconds,
      
      predict_repetitions =
        predict_measurement$repetitions,
      
      predict_batch_seconds =
        predict_measurement$elapsed_seconds,
      
      stringsAsFactors = FALSE
    )
    
    cat(
      "Runtime trial", trial,
      "-", model_name,
      "completed.\n"
    )
    
    runtime_index <- runtime_index + 1L
  }
}

# Combine runtime experiment results

r_runtime <- bind_rows(runtime_results)

r_runtime_batch_details <- bind_rows(
  runtime_batch_results
)

# Define timing columns

runtime_columns <- c(
  "feature_seconds",
  "fit_seconds",
  "predict_seconds",
  "total_seconds"
)

# Validate repeated runtime experiments

stopifnot(
  
  nrow(r_runtime) ==
    runtime_n_trials * 2,
  
  !anyNA(r_runtime),
  
  all(is.finite(
    as.matrix(r_runtime[, runtime_columns])
  )),
  
  all(
    as.matrix(r_runtime[, runtime_columns]) > 0
  ),
  
  anyDuplicated(
    r_runtime[, c("model", "trial")]
  ) == 0,
  
  all(
    abs(
      r_runtime$total_seconds -
        (
          r_runtime$feature_seconds +
            r_runtime$fit_seconds +
            r_runtime$predict_seconds
        )
    ) < 1e-10
  )
)

cat("\nMEMBER 3 - REPEATED RUNTIME EXPERIMENTS\n\n")

print(
  as.data.frame(r_runtime),
  row.names = FALSE,
  digits = 8
)

cat("\nMeasured trials per model:",
    runtime_n_trials, "\n")

cat("Total runtime records:",
    nrow(r_runtime), "\n")

cat("All runtime measurements are positive:",
    all(as.matrix(r_runtime[, runtime_columns]) > 0),
    "\n")

cat("Repeated runtime experiments PASSED.\n")


# ============================================================
# SECTION 50: RUNTIME SUMMARY AND MEDIAN CALCULATION
# ============================================================

# Calculate median runtime for each model

r_runtime_summary <- r_runtime %>%
  
  group_by(platform, model) %>%
  
  summarise(
    
    n_trials = n(),
    
    median_feature_seconds =
      median(feature_seconds),
    
    median_fit_seconds =
      median(fit_seconds),
    
    median_predict_seconds =
      median(predict_seconds),
    
    median_total_seconds =
      median(total_seconds),
    
    min_total_seconds =
      min(total_seconds),
    
    max_total_seconds =
      max(total_seconds),
    
    sd_total_seconds =
      sd(total_seconds),
    
    .groups = "drop"
  )

# Identify faster model by each median runtime measurement

fastest_training_model <- r_runtime_summary$model[
  which.min(r_runtime_summary$median_fit_seconds)
]

fastest_prediction_model <- r_runtime_summary$model[
  which.min(r_runtime_summary$median_predict_seconds)
]

fastest_workflow_model <- r_runtime_summary$model[
  which.min(r_runtime_summary$median_total_seconds)
]

# Convert runtime measurements into milliseconds for reporting

r_runtime_summary_ms <- r_runtime_summary %>%
  
  select(
    platform,
    model,
    n_trials,
    median_feature_seconds,
    median_fit_seconds,
    median_predict_seconds,
    median_total_seconds
  ) %>%
  
  mutate(
    across(
      ends_with("_seconds"),
      ~ .x * 1000
    )
  ) %>%
  
  rename_with(
    ~ sub("_seconds$", "_ms", .x),
    ends_with("_seconds")
  )

# Validate summary

stopifnot(
  nrow(r_runtime_summary) == 2,
  
  all(
    r_runtime_summary$n_trials ==
      runtime_n_trials
  ),
  
  all(
    r_runtime_summary$median_total_seconds > 0
  ),
  
  all(
    r_runtime_summary$min_total_seconds <=
      r_runtime_summary$median_total_seconds
  ),
  
  all(
    r_runtime_summary$max_total_seconds >=
      r_runtime_summary$median_total_seconds
  )
)

cat("\nMEMBER 3 - RUNTIME SUMMARY\n\n")

cat("Median runtime results (seconds):\n")

print(
  as.data.frame(r_runtime_summary),
  row.names = FALSE,
  digits = 8
)

cat("\nMedian runtime results (milliseconds):\n")

print(
  as.data.frame(r_runtime_summary_ms),
  row.names = FALSE,
  digits = 6
)

cat("\nFastest model training:",
    fastest_training_model, "\n")

cat("Fastest model prediction:",
    fastest_prediction_model, "\n")

cat("Fastest estimated total workflow:",
    fastest_workflow_model, "\n")

cat("Runtime summary calculation PASSED.\n")


# ============================================================
# SECTION 51: RUNTIME COMPARISON VISUALISATION
# ============================================================

# Prepare runtime plotting data

runtime_plot_data <- r_runtime_summary %>%
  
  select(
    model,
    median_feature_seconds,
    median_fit_seconds,
    median_predict_seconds,
    median_total_seconds
  ) %>%
  
  tidyr::pivot_longer(
    cols = -model,
    names_to = "stage",
    values_to = "seconds"
  ) %>%
  
  mutate(
    
    milliseconds = seconds * 1000,
    
    model = factor(
      model,
      levels = visual_model_order
    ),
    
    stage = factor(
      stage,
      
      levels = c(
        "median_feature_seconds",
        "median_fit_seconds",
        "median_predict_seconds",
        "median_total_seconds"
      ),
      
      labels = c(
        "Feature Construction",
        "Model Training",
        "Prediction",
        "Total Workflow"
      )
    ),
    
    model_short = factor(
      ifelse(
        model == "Logistic Regression",
        "LR",
        "NB"
      ),
      levels = c("LR", "NB")
    )
  )

# Validate plotting data

stopifnot(
  nrow(runtime_plot_data) == 8,
  !anyNA(runtime_plot_data),
  all(runtime_plot_data$milliseconds > 0),
  all(is.finite(runtime_plot_data$milliseconds))
)

# Generate runtime comparison figure

p_runtime <- ggplot(
  
  runtime_plot_data,
  
  aes(
    x = model_short,
    y = milliseconds,
    fill = model
  )
  
) +
  
  geom_col(
    width = 0.6
  ) +
  
  geom_text(
    
    aes(
      label = sprintf("%.3g", milliseconds)
    ),
    
    vjust = -0.5,
    
    size = 4,
    
    fontface = "bold",
    
    colour = "#334155"
  ) +
  
  facet_wrap(
    ~ stage,
    ncol = 2,
    scales = "free_y"
  ) +
  
  scale_fill_manual(
    values = model_colours
  ) +
  
  scale_y_continuous(
    expand = expansion(
      mult = c(0, 0.25)
    )
  ) +
  
  labs(
    
    title = "R Computational Runtime Comparison",
    
    subtitle = sprintf(
      "Median of %d trials | %d training and %d testing records",
      runtime_n_trials,
      nrow(train_data),
      nrow(test_data)
    ),
    
    x = NULL,
    
    y = "Elapsed time (milliseconds)",
    
    fill = NULL,
    
    caption = paste(
      "Source: Member 3 local R runtime experiments.",
      "\nEach panel has its own vertical scale.",
      "\nShared feature construction is counted once per model workflow.",
      "\nTotal workflow time is estimated from separately measured stages."
    )
  ) +
  
  member3_theme +
  
  theme(
    
    panel.grid.major.x =
      element_blank(),
    
    strip.background = element_rect(
      fill = "#E2E8F0",
      colour = NA
    ),
    
    strip.text = element_text(
      face = "bold",
      size = 12,
      colour = "#334155"
    ),
    
    panel.spacing = grid::unit(
      1.5,
      "lines"
    )
  )

# Export runtime comparison figure

runtime_plot_path <- save_member3_plot(
  
  plot_object = p_runtime,
  
  filename = "r_runtime_comparison.png",
  
  width = 12,
  
  height = 9
)

print(p_runtime)

cat("\nMEMBER 3 - RUNTIME VISUALISATION\n\n")

cat("Displayed runtime stages:",
    n_distinct(runtime_plot_data$stage), "\n")

cat("Displayed models:",
    n_distinct(runtime_plot_data$model), "\n")

cat("Figure exists:",
    file.exists(runtime_plot_path), "\n")

cat("Runtime comparison visualisation PASSED.\n")


# ============================================================
# SECTION 52: SHARED R-SPARK RUNTIME EXPORT
# ============================================================

# Define the required shared runtime format

shared_runtime_columns <- c(
  "platform",
  "model",
  "trial",
  "feature_seconds",
  "fit_seconds",
  "predict_seconds",
  "total_seconds"
)

# Ensure correct column order

r_runtime <- r_runtime %>%
  
  select(
    all_of(shared_runtime_columns)
  )

# Export shared runtime measurements

write_csv(
  r_runtime,
  file.path(output_dir, "r_runtime.csv")
)

# Export median runtime summary

write_csv(
  r_runtime_summary,
  file.path(output_dir, "r_runtime_summary.csv")
)

# Export detailed batch timing evidence

write_csv(
  r_runtime_batch_details,
  file.path(output_dir, "r_runtime_batch_details.csv")
)

# Prepare runtime methodology documentation

runtime_methodology <- c(
  
  "MEMBER 3 - R RUNTIME BENCHMARKING METHODOLOGY",
  
  "",
  
  "1. Experimental configuration",
  
  paste("Platform: R"),
  
  paste("Measured trials:", runtime_n_trials),
  
  paste("Training records:", nrow(train_data)),
  
  paste("Testing records:", nrow(test_data)),
  
  paste("Input features:", ncol(x_train)),
  
  paste("Random seed:", runtime_seed),
  
  paste(
    "Minimum calibration batch duration:",
    runtime_min_batch_seconds,
    "seconds"
  ),
  
  "",
  
  "2. Timing method",
  
  "Elapsed wall-clock time was measured using proc.time().",
  
  "Warm-up and calibration executions were excluded.",
  
  "Short operations were repeated in calibrated batches.",
  
  "Batch elapsed time was divided by the repetition count.",
  
  "Each reported trial represents an average per execution.",
  
  "The median of three measured trials was reported.",
  
  "Garbage collection was requested before measured batches.",
  
  "",
  
  "3. Feature construction scope",
  
  "Starts with the validated in-memory training and testing text.",
  
  "Includes tokenisation and stopword removal.",
  
  "Includes training-only vocabulary and IDF calculation.",
  
  "Includes TF-IDF weighting and sparse matrix construction.",
  
  "Includes transformation of the held-out testing documents.",
  
  "Excludes importing CSV files and preparing the stopword list.",
  
  "Feature construction is shared by both classification models.",
  
  "",
  
  "4. Model training scope",
  
  "Logistic Regression uses the fixed L2 ridge configuration.",
  
  paste("Logistic Regression lambda:", lr_lambda),
  
  paste("Logistic Regression alpha:", lr_alpha),
  
  "Additional feature standardisation is disabled.",
  
  "Multinomial Naive Bayes uses sparse matrix operations.",
  
  paste("Laplace smoothing:", nb_smoothing),
  
  "No hyperparameter tuning is included.",
  
  "Training uses preconstructed training feature matrices.",
  
  "",
  
  "5. Prediction scope",
  
  "Prediction uses the existing fitted model and test feature matrix.",
  
  "Includes model scores or probabilities and predicted class labels.",
  
  paste("Logistic Regression threshold:", lr_threshold),
  
  "Naive Bayes uses the maximum log-score prediction rule.",
  
  "Prediction CSV export and external evaluation are excluded.",
  
  "",
  
  "6. Total runtime convention",
  
  "Total seconds = feature seconds + fit seconds + predict seconds.",
  
  "Shared feature construction time is counted once per model workflow.",
  
  "The same feature construction trial is used for both models.",
  
  "Total runtime is an additive estimate, not a directly timed end-to-end run.",
  
  "The median total is calculated from individual trial totals.",
  
  "",
  
  "7. Excluded operations",
  
  "Package loading and application startup.",
  
  "Dataset import and file writing.",
  
  "Plot generation and screenshot creation.",
  
  "Warm-up and timing calibration.",
  
  "External validation and performance metric computation.",
  
  "",
  
  "8. R and Spark comparison requirements",
  
  "Use identical dataset versions and train/test record IDs.",
  
  "Use equivalent tokenisation, stopwords, vocabulary and TF-IDF.",
  
  "Use comparable model configurations and timing boundaries.",
  
  "Record Spark execution mode, caching and hardware information.",
  
  "Materialise Spark lazy operations before stopping each timer.",
  
  "Use three measured trials where feasible.",
  
  "Report any differences in execution scope and solver configuration.",
  
  "",
  
  "9. Limitations",
  
  "Repeated batch measurements represent warmed execution performance.",
  
  "They do not represent cold-start latency.",
  
  "The dataset contains only 646 modelling records.",
  
  "Runtime results may vary with hardware and system workload.",
  
  "Small-scale results do not establish large-scale scalability.",
  
  "Cross-platform differences must be interpreted cautiously."
)

# Export methodology documentation

writeLines(
  
  runtime_methodology,
  
  file.path(
    output_dir,
    "r_runtime_methodology.txt"
  )
)

# Reload shared runtime file

exported_runtime <- read_csv(
  
  file.path(
    output_dir,
    "r_runtime.csv"
  ),
  
  show_col_types = FALSE
)

# Verify shared schema

runtime_schema_verified <- identical(
  
  names(exported_runtime),
  
  shared_runtime_columns
)

# Verify exported measurements

runtime_export_verified <- isTRUE(
  
  all.equal(
    
    as.data.frame(exported_runtime),
    
    as.data.frame(r_runtime),
    
    tolerance = 1e-10,
    
    check.attributes = FALSE
  )
)

stopifnot(
  runtime_schema_verified,
  runtime_export_verified
)

cat("\nMEMBER 3 - SHARED R-SPARK RUNTIME EXPORT\n\n")

cat("Shared runtime columns:\n")

print(names(exported_runtime))

cat("\nShared runtime schema verified:",
    runtime_schema_verified, "\n")

cat("Exported runtime values verified:",
    runtime_export_verified, "\n")

cat("Exported runtime records:",
    nrow(exported_runtime), "\n")

cat("Shared runtime export PASSED.\n")


# ============================================================
# SECTION 53: FINAL RUNTIME VALIDATION
# ============================================================

# Define expected runtime output files

runtime_output_files <- c(
  
  "r_runtime.csv",
  
  "r_runtime_summary.csv",
  
  "r_runtime_batch_details.csv",
  
  "r_environment.txt",
  
  "r_runtime_methodology.txt"
)

runtime_output_paths <- file.path(
  
  output_dir,
  
  runtime_output_files
)

# Validate all runtime output files

stopifnot(
  
  all(file.exists(runtime_output_paths)),
  
  all(file.info(runtime_output_paths)$size > 0),
  
  file.exists(runtime_plot_path),
  
  file.info(runtime_plot_path)$size > 0,
  
  runtime_train_matrix_verified,
  
  runtime_test_matrix_verified,
  
  runtime_vocabulary_verified,
  
  runtime_lr_verified,
  
  runtime_nb_verified,
  
  runtime_schema_verified,
  
  runtime_export_verified,
  
  overall_metrics_verified,
  
  class_metrics_verified,
  
  nrow(r_runtime) == 6,
  
  nrow(r_runtime_summary) == 2
)

# Verify runtime figure dimensions

runtime_figure_dimensions <- read_png_dimensions(
  
  runtime_plot_path
)

stopifnot(
  
  identical(
    as.integer(runtime_figure_dimensions),
    c(3600L, 2700L)
  )
)

# Generate final runtime file summary

runtime_file_summary <- data.frame(
  
  filename = runtime_output_files,
  
  size_KB = round(
    file.info(runtime_output_paths)$size / 1024,
    2
  ),
  
  file_exists = file.exists(runtime_output_paths),
  
  stringsAsFactors = FALSE
)

# Display final validation results

cat("\nMEMBER 3 - FINAL RUNTIME VALIDATION\n\n")

cat("Training records:", nrow(train_data), "\n")

cat("Testing records:", nrow(test_data), "\n")

cat("Input features:", ncol(x_train), "\n")

cat("Models benchmarked: 2\n")

cat("Measured trials per model:",
    runtime_n_trials, "\n")

cat("Total runtime records:",
    nrow(r_runtime), "\n")

cat("\nTraining matrix verified:",
    runtime_train_matrix_verified, "\n")

cat("Testing matrix verified:",
    runtime_test_matrix_verified, "\n")

cat("Vocabulary verified:",
    runtime_vocabulary_verified, "\n")

cat("Logistic Regression predictions verified:",
    runtime_lr_verified, "\n")

cat("Naive Bayes predictions verified:",
    runtime_nb_verified, "\n")

cat("Overall performance metrics verified:",
    overall_metrics_verified, "\n")

cat("Per-class performance metrics verified:",
    class_metrics_verified, "\n")

cat("Shared runtime schema verified:",
    runtime_schema_verified, "\n")

cat("Runtime export reproducibility verified:",
    runtime_export_verified, "\n")

cat("\nRuntime figure dimensions:\n")

print(runtime_figure_dimensions)

cat("\nGenerated runtime output files:\n")

print(
  runtime_file_summary,
  row.names = FALSE
)

cat("\nRuntime output files:",
    length(runtime_output_files), "\n")

cat("Total Member 3 output files:",
    length(list.files(output_dir)), "\n")

cat("Total Member 3 visualisations:",
    
    length(list.files(
      visual_dir,
      pattern = "\\.png$"
    )), "\n")

cat("\nAll runtime output files verified: TRUE\n")

cat("Final runtime validation PASSED.\n")

cat("\n====================================\n")
cat("MEMBER 3 RUNTIME ANALYSIS COMPLETE\n")
cat("====================================\n")
