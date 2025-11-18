## Advanced Feature Engineering
## Using modern tidyverse patterns and R 4.3+ syntax

library(tidyverse)
library(logger)

#' Engineer Advanced Features
#'
#' Create sophisticated features using modern R patterns
#' @param data Processed data tibble
#' @return Data with engineered features
#' @export
engineer_features <- function(data) {
  log_info("Engineering features for {nrow(data)} records")

  data |>
    # Group-based features using modern summarise patterns
    group_by(geography, customer_segment) |>
    mutate(
      # Relative metrics within segment
      balance_vs_segment_avg = account_balance / mean(account_balance, na.rm = TRUE),
      income_percentile = percent_rank(income)
    ) |>
    ungroup() |>

    # Advanced calculated features
    mutate(
      # Engagement score (composite metric)
      engagement_score = (
        (num_products / 6) * 20 +
        (is_active) * 25 +
        (has_credit_card) * 15 +
        (satisfaction_score / 5) * 30 +
        pmin(tenure_months / 60, 1) * 10
      ),

      # CLV (Customer Lifetime Value) estimate
      estimated_clv = account_balance * (tenure_months / 12) *
        (1 + num_products * 0.1) *
        (satisfaction_score / 5),

      # Complaint rate
      complaint_rate = num_complaints / pmax(tenure_months, 1),

      # Days per product
      days_per_product = days_since_signup / pmax(num_products, 1),

      # Activity recency bucket
      recency_bucket = cut(
        last_contact_days,
        breaks = c(0, 30, 90, 180, 365, Inf),
        labels = c("Very Recent", "Recent", "Moderate", "Old", "Very Old")
      ),

      # Age group
      age_group = cut(
        age,
        breaks = c(0, 25, 35, 45, 55, 65, Inf),
        labels = c("18-25", "26-35", "36-45", "46-55", "56-65", "65+")
      ),

      # Credit score bucket
      credit_bucket = cut(
        credit_score,
        breaks = c(0, 580, 670, 740, 800, Inf),
        labels = c("Poor", "Fair", "Good", "Very Good", "Excellent")
      )
    ) |>

    # Interaction features (these often improve ML models)
    mutate(
      # High-value dissatisfied customers (high risk!)
      high_value_unhappy = (customer_segment == "Premium") &
                          (satisfaction_score <= 2),

      # New customers with issues
      new_with_problems = (tenure_months < 6) & (num_complaints > 0),

      # Inactive premium accounts
      inactive_premium = (!is_active) & (customer_segment == "Premium"),

      # Product-income fit
      product_income_ratio = num_products / (income / 10000)
    ) |>

    # Calculate rolling/cumulative features by cohort
    arrange(signup_date) |>
    group_by(cohort_year) |>
    mutate(
      cohort_position = row_number(),
      cohort_size = n()
    ) |>
    ungroup() |>

    # Final feature selection and type conversion
    mutate(
      across(where(is.logical), as.integer),
      across(c(recency_bucket, age_group, credit_bucket), as.factor)
    )
}

#' Create Time-Series Features
#'
#' For customers with temporal patterns
#' @param data Customer data
#' @return Data with time-series features
#' @export
create_temporal_features <- function(data) {
  data |>
    mutate(
      # Seasonality indicators
      signup_month = month(signup_date, label = TRUE),
      signup_season = case_when(
        month(signup_date) %in% c(12, 1, 2) ~ "Winter",
        month(signup_date) %in% c(3, 4, 5) ~ "Spring",
        month(signup_date) %in% c(6, 7, 8) ~ "Summer",
        month(signup_date) %in% c(9, 10, 11) ~ "Fall"
      ),

      # Tenure milestones
      is_new_customer = tenure_months < 3,
      is_established = tenure_months >= 12,
      is_longterm = tenure_months >= 36,

      # Decay functions for recency
      contact_recency_weight = exp(-last_contact_days / 90)
    )
}

#' Generate Feature Importance Report
#'
#' Document which features were created
#' @param data Feature data
#' @return Feature metadata tibble
#' @export
document_features <- function(data) {
  tibble(
    feature_name = names(data),
    feature_type = map_chr(data, \(x) class(x)[1]),
    n_unique = map_int(data, \(x) n_distinct(x)),
    missing_pct = map_dbl(data, \(x) mean(is.na(x)) * 100),
    created_at = Sys.time()
  ) |>
  arrange(feature_name)
}
