## Modern R Data Processing Functions
## Using R 4.3+ native pipe |> and lambda syntax \(x)

library(tidyverse)
library(arrow)
library(duckdb)
library(logger)

#' Generate Sample Customer Churn Dataset
#'
#' Creates a realistic dataset for demonstration
#' @return A tibble with customer data
#' @export
generate_sample_data <- function(n = 10000, seed = 42) {
  log_info("Generating sample customer data with {n} records")

  set.seed(seed)

  # Using modern R native pipe |> and lambda functions \(x)
  tibble(
    customer_id = paste0("CUST", str_pad(1:n, 6, pad = "0")),
    signup_date = sample(
      seq(as.Date("2020-01-01"), as.Date("2024-01-01"), by = "day"),
      n, replace = TRUE
    ),
    age = sample(18:80, n, replace = TRUE),
    income = rnorm(n, 50000, 20000) |> pmax(15000),
    account_balance = rnorm(n, 5000, 3000) |> pmax(0),
    num_products = sample(1:6, n, replace = TRUE, prob = c(0.3, 0.35, 0.2, 0.1, 0.04, 0.01)),
    credit_score = rnorm(n, 650, 100) |>
      pmax(300) |>
      pmin(850) |>
      round(),
    is_active = sample(c(TRUE, FALSE), n, replace = TRUE, prob = c(0.7, 0.3)),
    geography = sample(c("US", "UK", "Germany", "France", "Spain"), n, replace = TRUE),
    gender = sample(c("Male", "Female", "Other"), n, replace = TRUE),
    has_credit_card = sample(c(TRUE, FALSE), n, replace = TRUE, prob = c(0.6, 0.4)),
    tenure_months = sample(0:120, n, replace = TRUE),
    num_complaints = rpois(n, 0.5),
    satisfaction_score = sample(1:5, n, replace = TRUE, prob = c(0.05, 0.1, 0.3, 0.35, 0.2)),
    last_contact_days = sample(1:365, n, replace = TRUE)
  ) |>
  mutate(
    # Create churn based on realistic factors
    churn_prob = 0.2 +
      (satisfaction_score <= 2) * 0.3 +
      (num_complaints > 2) * 0.2 +
      (is_active == FALSE) * 0.25 +
      (tenure_months < 6) * 0.15 -
      (num_products >= 3) * 0.1,
    churn_prob = pmin(pmax(churn_prob, 0), 0.9),
    churn = map_lgl(churn_prob, \(p) sample(c(TRUE, FALSE), 1, prob = c(p, 1-p)))
  ) |>
  select(-churn_prob)
}

#' Process and Clean Data
#'
#' Modern data cleaning with tidyverse and native pipe
#' @param data Raw data tibble
#' @return Cleaned tibble
#' @export
process_data <- function(data) {
  log_info("Processing {nrow(data)} customer records")

  data |>
    # Remove duplicates
    distinct(customer_id, .keep_all = TRUE) |>
    # Handle missing values (simulated)
    drop_na() |>
    # Create derived fields using native pipe
    mutate(
      # Calculate customer lifetime value
      account_age_years = tenure_months / 12,
      monthly_balance = account_balance / pmax(tenure_months, 1),

      # Categorize customers
      customer_segment = case_when(
        income > 75000 & num_products >= 3 ~ "Premium",
        income > 50000 & num_products >= 2 ~ "Standard",
        .default = "Basic"
      ),

      # Risk scoring
      risk_score = (
        (credit_score < 600) * 20 +
        (num_complaints > 1) * 15 +
        (satisfaction_score <= 2) * 25 +
        (!is_active) * 20 +
        (tenure_months < 3) * 20
      ),
      risk_category = cut(
        risk_score,
        breaks = c(-Inf, 20, 50, Inf),
        labels = c("Low", "Medium", "High")
      ),

      # Time-based features
      days_since_signup = as.numeric(Sys.Date() - signup_date),
      cohort_year = year(signup_date),
      cohort_quarter = quarter(signup_date)
    ) |>
    # Convert to appropriate types
    mutate(
      across(where(is.logical), as.integer),
      across(c(geography, gender, customer_segment, risk_category), as.factor)
    )
}

#' Process data with DuckDB for large datasets
#'
#' Example of using DuckDB for in-process analytics
#' @param data_path Path to parquet file
#' @return Aggregated results
#' @export
process_with_duckdb <- function(data_path) {
  log_info("Processing data with DuckDB")

  con <- dbConnect(duckdb::duckdb())
  on.exit(dbDisconnect(con))

  # Query parquet directly with DuckDB (super fast!)
  query <- glue::glue("
    SELECT
      geography,
      customer_segment,
      COUNT(*) as customer_count,
      AVG(account_balance) as avg_balance,
      SUM(CASE WHEN churn = 1 THEN 1 ELSE 0 END)::FLOAT / COUNT(*) as churn_rate
    FROM read_parquet('{data_path}')
    GROUP BY geography, customer_segment
    ORDER BY customer_count DESC
  ")

  dbGetQuery(con, query) |>
    as_tibble()
}

#' Save data to Parquet format
#'
#' Modern columnar storage for analytics
#' @param data Data frame to save
#' @param path Output path
#' @export
save_to_parquet <- function(data, path) {
  log_info("Saving {nrow(data)} rows to {path}")

  # Arrow/Parquet is 100x faster than CSV for analytics!
  arrow::write_parquet(
    data,
    path,
    compression = "snappy",
    use_dictionary = TRUE
  )

  # Show file size comparison
  if (file.exists(path)) {
    size_mb <- file.size(path) / 1024^2
    log_info("Parquet file size: {round(size_mb, 2)} MB")
  }

  invisible(path)
}
