
# Member 3 - Additional Error Analysis and Saved Model Validation
# KD44103 Big Data Analytics
# Food Insecurity Sentiment Analysis

library(Matrix)
library(glmnet)

# --------------------------------------------------
# 1. Import existing prediction and dataset files
# --------------------------------------------------

output_dir <- "outputs/member3"

predictions <- read.csv(
  file.path(output_dir, "r_predictions.csv"),
  colClasses = "character",
  stringsAsFactors = FALSE
)

dataset <- read.csv(
  "data/final_model_dataset.csv",
  colClasses = "character",
  stringsAsFactors = FALSE
)

split_ids <- read.csv(
  "data/split_ids.csv",
  colClasses = "character",
  stringsAsFactors = FALSE
)

vocabulary <- read.csv(
  file.path(output_dir, "vocabulary.csv"),
  stringsAsFactors = FALSE
)

train_data <- subset(dataset, split == "train")
test_data <- subset(dataset, split == "test")

lr <- subset(
  predictions,
  model == "Logistic Regression"
)

nb <- subset(
  predictions,
  model == "Multinomial Naive Bayes"
)

# --------------------------------------------------
# 2. Validate record identifiers and labels
# --------------------------------------------------

stopifnot(
  nrow(train_data) == 516,
  nrow(test_data) == 130,
  nrow(predictions) == 260,
  nrow(lr) == 130,
  nrow(nb) == 130,
  !anyNA(predictions),
  !anyDuplicated(test_data$record_id),
  !anyDuplicated(lr$record_id),
  !anyDuplicated(nb$record_id),
  setequal(lr$record_id, test_data$record_id),
  setequal(nb$record_id, test_data$record_id),
  setequal(
    test_data$record_id,
    split_ids$record_id[split_ids$split == "test"]
  ),
  all(predictions$actual %in% c("negative", "positive")),
  all(predictions$predicted %in% c("negative", "positive"))
)

lr <- lr[match(test_data$record_id, lr$record_id), ]
nb <- nb[match(test_data$record_id, nb$record_id), ]

stopifnot(
  identical(lr$record_id, nb$record_id),
  identical(lr$actual, nb$actual),
  identical(lr$actual, test_data$label)
)

cat("\nPrediction alignment validation: PASSED\n")

# --------------------------------------------------
# 3. Load and validate saved RDS objects
# --------------------------------------------------

lr_model <- readRDS(
  file.path(output_dir, "r_lr_model.rds")
)

nb_model <- readRDS(
  file.path(output_dir, "r_nb_model.rds")
)

x_train <- readRDS(
  file.path(output_dir, "x_train_tfidf.rds")
)

x_test <- readRDS(
  file.path(output_dir, "x_test_tfidf.rds")
)

stopifnot(
  inherits(lr_model, "glmnet"),
  is.list(nb_model),
  inherits(x_train, "sparseMatrix"),
  inherits(x_test, "sparseMatrix"),
  identical(dim(x_train), c(516L, 2557L)),
  identical(dim(x_test), c(130L, 2557L)),
  identical(rownames(x_train), train_data$record_id),
  identical(rownames(x_test), test_data$record_id),
  identical(colnames(x_train), colnames(x_test)),
  identical(colnames(x_train), as.character(vocabulary$term))
)

cat("\nSaved TF-IDF matrices: PASSED\n")

# --------------------------------------------------
# 4. Reproduce predictions using saved models
# --------------------------------------------------

lr_probability <- as.numeric(
  predict(
    lr_model,
    newx = x_test,
    s = 0.01,
    type = "response"
  )
)

lr_reproduced <- ifelse(
  lr_probability > 0.5,
  "positive",
  "negative"
)

nb_scores <- as.matrix(
  x_test %*% t(nb_model$log_feature_probabilities)
)

nb_scores <- sweep(
  nb_scores,
  2,
  nb_model$log_priors,
  "+"
)

nb_reproduced <- nb_model$classes[
  max.col(nb_scores, ties.method = "first")
]

stopifnot(
  identical(as.character(lr_reproduced), lr$predicted),
  identical(as.character(nb_reproduced), nb$predicted)
)

cat("Saved Logistic Regression predictions: PASSED\n")
cat("Saved Naive Bayes predictions: PASSED\n")

# --------------------------------------------------
# 5. Per-class misclassification analysis
# --------------------------------------------------

calculate_errors <- function(data) {
  
  classes <- c("negative", "positive")
  
  do.call(
    rbind,
    lapply(classes, function(class_name) {
      
      records <- data[data$actual == class_name, ]
      
      errors <- sum(
        records$actual != records$predicted
      )
      
      data.frame(
        model = unique(data$model),
        actual_class = class_name,
        support = nrow(records),
        correct_predictions = nrow(records) - errors,
        incorrect_predictions = errors,
        error_rate = errors / nrow(records)
      )
    })
  )
}

error_summary <- rbind(
  calculate_errors(lr),
  calculate_errors(nb)
)

rownames(error_summary) <- NULL

# --------------------------------------------------
# 6. Compare correctness on identical testing records
# --------------------------------------------------

lr_correct <- lr$actual == lr$predicted
nb_correct <- nb$actual == nb$predicted

error_agreement <- data.frame(
  outcome = c(
    "Both models correct",
    "Only Logistic Regression correct",
    "Only Naive Bayes correct",
    "Both models incorrect"
  ),
  count = c(
    sum(lr_correct & nb_correct),
    sum(lr_correct & !nb_correct),
    sum(!lr_correct & nb_correct),
    sum(!lr_correct & !nb_correct)
  )
)

error_agreement$percentage <- (
  error_agreement$count / nrow(test_data)
) * 100

# --------------------------------------------------
# 7. Final analytical validation
# --------------------------------------------------

stopifnot(
  sum(lr_correct) == 85,
  sum(nb_correct) == 76,
  sum(!lr_correct) == 45,
  sum(!nb_correct) == 54,
  sum(error_agreement$count) == 130,
  nrow(error_summary) == 4
)

# --------------------------------------------------
# 8. Export verified results
# --------------------------------------------------

write.csv(
  error_summary,
  file.path(output_dir, "r_error_summary.csv"),
  row.names = FALSE
)

write.csv(
  error_agreement,
  file.path(output_dir, "r_error_agreement.csv"),
  row.names = FALSE
)

# --------------------------------------------------
# 9. Display final results
# --------------------------------------------------

cat("\n========================================\n")
cat("MEMBER 3 - MISCLASSIFICATION ANALYSIS\n")
cat("========================================\n\n")

cat("PER-CLASS ERROR SUMMARY\n")
print(error_summary, row.names = FALSE)

cat("\nMODEL ERROR AGREEMENT\n")
print(error_agreement, row.names = FALSE)

cat("\nTotal compared records:", nrow(test_data), "\n")
cat("Logistic Regression correct:", sum(lr_correct), "\n")
cat("Naive Bayes correct:", sum(nb_correct), "\n")

cat("\nSaved models and feature matrices: VERIFIED\n")
cat("Error analysis output files: 2\n")

cat("\nMEMBER 3 ADDITIONAL ERROR ANALYSIS COMPLETE\n")
