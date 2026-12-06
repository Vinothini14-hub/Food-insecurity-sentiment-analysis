library(tidyverse)
library(tidytext)
library(lubridate)

# Create output folders
dir.create("data", showWarnings = FALSE)
dir.create("outputs", showWarnings = FALSE)
dir.create("visualisations", showWarnings = FALSE)
dir.create("documentation", showWarnings = FALSE)

# Load dataset
input_path <- "data/raw/food_security_processed_data.csv"

if (!file.exists(input_path)) {
  input_path <- "food_security_processed_data.csv"
}

data <- read_csv(input_path)
# Inspect dataset
dim(data)
names(data)

# Create unique record IDs
data <- data %>%
  mutate(record_id = row_number())

# Verify unique IDs
n_distinct(data$record_id)

# Check sentiment labels
table(data$sentiment_label, useNA = "ifany")

# Check missing values
colSums(is.na(data))

# Inspect locations
data %>%
  count(Location, sort = TRUE) %>%
  print(n = 30)

# Identify Malaysian locations
malaysia_pattern <- paste(
  "malaysia", "kuala lumpur", "selangor",
  "johor", "johore", "kedah", "kelantan",
  "melaka", "malacca", "negeri sembilan",
  "pahang", "perak", "perlis", "penang",
  "pulau pinang", "sabah", "sarawak",
  "terengganu", "putrajaya", "labuan",
  "kota kinabalu", "kuching", "ipoh",
  "shah alam", "petaling jaya",
  sep = "|"
)

data <- data %>%
  mutate(
    location_status = case_when(
      is.na(Location) |
        str_to_lower(str_trim(Location)) %in%
        c("unknown", "") ~ "Unknown",
      
      str_detect(
        str_to_lower(Location),
        malaysia_pattern
      ) ~ "Malaysia",
      
      TRUE ~ "Other/Unverified"
    )
  )

# Check classification results
table(data$location_status)

# Check Malaysia references in tweet content
data <- data %>%
  mutate(
    content_malaysia = str_detect(
      str_to_lower(paste(Text, translated_Text)),
      "\\b(malaysia|malaysian|kuala lumpur|ringgit|malaysians)\\b"
    )
  )

# Compare location and content relevance
table(data$location_status, data$content_malaysia)

# Identify potentially Malaysia-related records
data <- data %>%
  mutate(
    malaysia_relevant = location_status == "Malaysia" |
      content_malaysia
  )

# Check relevance counts
table(data$malaysia_relevant)

# Create candidate dataset
malaysia_data <- data %>%
  filter(malaysia_relevant)

# Check dataset size
dim(malaysia_data)

# Review retained records
set.seed(42)

malaysia_data %>%
  slice_sample(n = 10) %>%
  select(record_id, Location, translated_Text) %>%
  print(n = 10, width = Inf)

# Review excluded records
data %>%
  filter(!malaysia_relevant) %>%
  slice_sample(n = 10) %>%
  select(record_id, Location, translated_Text) %>%
  print(n = 10, width = Inf)

# Food insecurity and affordability keywords
food_pattern <- paste(
  "food insecurity", "food security",
  "food prices", "food price",
  "expensive food", "food.*expensive",
  "afford.*food", "afford.*rice",
  "cost of living", "food shortage",
  "food assistance", "food aid",
  "food bank", "food poverty",
  "no money.*eat", "no money.*food",
  "cannot afford.*eat",
  "harga makanan", "harga beras",
  "makanan mahal", "barang mahal",
  "kos sara hidup", "bantuan makanan",
  "tak mampu makan", "tiada makanan",
  "tak ada duit.*makan",
  "bekalan makanan",
  sep = "|"
)

# Identify topic-related records
malaysia_data <- malaysia_data %>%
  mutate(
    topic_relevant = str_detect(
      str_to_lower(paste(Text, translated_Text)),
      food_pattern
    )
  )

# Check topic relevance counts
table(malaysia_data$topic_relevant)
initial_topic_count <- sum(malaysia_data$topic_relevant)

# Review topic-matched tweets
set.seed(42)

malaysia_data %>%
  filter(topic_relevant) %>%
  slice_sample(n = 10) %>%
  select(record_id, translated_Text) %>%
  as.data.frame() %>%
  print(row.names = FALSE)

# Review topic-excluded tweets
malaysia_data %>%
  filter(!topic_relevant) %>%
  slice_sample(n = 10) %>%
  select(record_id, translated_Text) %>%
  as.data.frame() %>%
  print(row.names = FALSE)

# Additional food insecurity keywords
extra_pattern <- paste(
  "feed the hungry",
  "feeding the hungry",
  "food donation",
  "food help",
  "food inflation",
  "rising food prices",
  "cannot afford a meal",
  "skip meals",
  "can't afford food",
  "harga ayam",
  "harga barang naik",
  "sumbangan makanan",
  "tak cukup duit.*makan",
  sep = "|"
)

# Update topic relevance
malaysia_data <- malaysia_data %>%
  mutate(
    topic_relevant = topic_relevant |
      str_detect(
        str_to_lower(paste(Text, translated_Text)),
        extra_pattern
      )
  )

# Check updated counts
table(malaysia_data$topic_relevant)

# Create topic-filtered dataset
topic_data <- malaysia_data %>%
  filter(topic_relevant)

# Clean text for modelling
cleaned_data <- topic_data %>%
  mutate(
    text = if_else(
      is.na(translated_Text) |
        str_trim(translated_Text) == "",
      Text,
      translated_Text
    ),
    text = str_to_lower(text),
    text = str_remove_all(text, "https?://\\S+|www\\.\\S+"),
    text = str_remove_all(text, "@\\w+"),
    text = str_squish(text)
  )

# Check cleaned text
cleaned_data %>%
  select(record_id, text) %>%
  head(5)

# Check empty text
sum(is.na(cleaned_data$text) | cleaned_data$text == "")

# Remove empty text
cleaned_data <- cleaned_data %>%
  filter(!is.na(text), text != "")

# Check remaining records
nrow(cleaned_data)
non_empty_count <- nrow(cleaned_data)

# Count duplicate texts
sum(duplicated(cleaned_data$text))

# Check duplicate texts with conflicting labels
conflicting_texts <- cleaned_data %>%
  group_by(text) %>%
  summarise(
    label_count = n_distinct(sentiment_label),
    .groups = "drop"
  ) %>%
  filter(label_count > 1)

# Count conflicting texts
nrow(conflicting_texts)

# Remove duplicate texts
cleaned_data <- cleaned_data %>%
  distinct(text, .keep_all = TRUE)

# Check remaining records
nrow(cleaned_data)

# Map sentiment labels into two classes
cleaned_data <- cleaned_data %>%
  mutate(
    label = case_when(
      sentiment_label %in%
        c("negative", "very negative") ~ "negative",
      sentiment_label %in%
        c("positive", "very positive") ~ "positive",
      TRUE ~ NA_character_
    )
  )

# Verify label mapping
table(cleaned_data$sentiment_label, cleaned_data$label)

# Check final sentiment distribution
table(cleaned_data$label, useNA = "ifany")

# Stratified 80:20 train-test split
set.seed(42)

train_data <- cleaned_data %>%
  group_by(label) %>%
  slice_sample(prop = 0.8) %>%
  ungroup()

test_data <- cleaned_data %>%
  filter(!record_id %in% train_data$record_id)

# Check training and testing sizes
nrow(train_data)
nrow(test_data)

# Check class distribution
table(train_data$label)
table(test_data$label)

# Verify no overlapping records
length(intersect(
  train_data$record_id,
  test_data$record_id
))

# EDA Graph 1: Sentiment distribution
graph1 <- ggplot(cleaned_data,
                 aes(x = label, fill = label)) +
  geom_bar() +
  geom_text(stat = "count",
            aes(label = after_stat(count)),
            vjust = -0.5) +
  scale_fill_manual(values = c(
    "negative" = "tomato",
    "positive" = "seagreen"
  )) +
  labs(
    title = "Sentiment Distribution",
    subtitle = "Cleaned Malaysia Food Insecurity Dataset",
    x = "Sentiment",
    y = "Number of Tweets"
  ) +
  theme_minimal() +
  theme(legend.position = "none")

print(graph1)

# Save graph
ggsave("visualisations/eda_01.png", graph1,
       width = 8, height = 5, dpi = 300)

# EDA Graph 2: Monthly tweet volume
monthly_data <- cleaned_data %>%
  mutate(month = floor_date(Datetime, "month")) %>%
  count(month)

graph2 <- ggplot(monthly_data,
                 aes(x = month, y = n)) +
  geom_line(color = "steelblue", linewidth = 1) +
  geom_point(color = "steelblue", size = 3) +
  scale_x_datetime(
    date_breaks = "1 month",
    date_labels = "%b %Y"
  ) +
  labs(
    title = "Monthly Tweet Volume",
    subtitle = "Filtered Food Insecurity Dataset",
    x = "Month",
    y = "Number of Tweets"
  ) +
  theme_minimal() +
  theme(axis.text.x = element_text(
    angle = 45, hjust = 1
  ))

print(graph2)

# Save graph
ggsave("visualisations/eda_02.png", graph2,
       width = 10, height = 5, dpi = 300)

# EDA Graph 3: Top 20 frequent words

word_counts <- cleaned_data %>%
  unnest_tokens(word, text) %>%
  anti_join(
    stop_words %>%
      filter(!word %in% c("not", "no", "never")),
    by = "word"
  ) %>%
  filter(str_detect(word, "[a-z]")) %>%
  count(word, sort = TRUE) %>%
  slice_head(n = 20)

graph3 <- ggplot(word_counts,
                 aes(x = reorder(word, n), y = n)) +
  geom_col(fill = "steelblue") +
  coord_flip() +
  labs(
    title = "Top 20 Most Frequent Words",
    subtitle = "Filtered Food Insecurity Dataset",
    x = "Word",
    y = "Frequency"
  ) +
  theme_minimal()

print(graph3)

# Save graph
ggsave("visualisations/eda_03.png", graph3,
       width = 8, height = 7, dpi = 300)

# Create final modelling dataset
final_model_dataset <- bind_rows(
  train_data %>% mutate(split = "train"),
  test_data %>% mutate(split = "test")
) %>%
  select(record_id, text, label, split) %>%
  arrange(record_id)

# Export final dataset
write_csv(
  final_model_dataset,
  "data/final_model_dataset.csv"
)

# Export shared split IDs
write_csv(
  final_model_dataset %>%
    select(record_id, split),
  "data/split_ids.csv"
)

# Verify final dataset
dim(final_model_dataset)

table(
  final_model_dataset$label,
  final_model_dataset$split
)

# Cleaning audit
cleaning_audit <- tibble(
  stage = c(
    "Original dataset",
    "Malaysia relevance filtering",
    "Initial topic filtering",
    "Refined topic filtering",
    "Empty text removal",
    "Duplicate removal"
  ),
  records = c(
    nrow(data),
    nrow(malaysia_data),
    initial_topic_count,
    nrow(topic_data),
    non_empty_count,
    nrow(cleaned_data)
  )
)
  # Final dataset verification
  nrow(final_model_dataset)
  
  sum(duplicated(final_model_dataset$record_id))
  
  sum(duplicated(final_model_dataset$text))
  
  colSums(is.na(final_model_dataset))
  
  # Check exported files
  list.files()

write_csv(cleaning_audit, "outputs/cleaning_audit.csv")

# Label mapping
label_mapping <- cleaned_data %>%
  count(sentiment_label, label)

write_csv(label_mapping, "outputs/label_mapping.csv")

# Train-test split summary
split_summary <- final_model_dataset %>%
  count(split, label)

write_csv(split_summary, "outputs/split_summary.csv")

# Verify outputs
print(cleaning_audit)
print(label_mapping)
print(split_summary)
