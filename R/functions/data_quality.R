## Data Quality Monitoring with pointblank
## Enterprise-grade data validation

library(pointblank)
library(tidyverse)
library(logger)
library(gt)

#' Validate Data Quality
#'
#' Comprehensive data quality checks using pointblank
#' @param data Input data
#' @return pointblank agent object with results
#' @export
validate_data_quality <- function(data) {
  log_info("Running data quality validation on {nrow(data)} records")

  # Create validation agent
  agent <- create_agent(
    tbl = data,
    tbl_name = "customer_data",
    label = "Customer Churn Data Quality Report",
    actions = action_levels(
      warn_at = 0.05,  # Warn if 5% of rows fail
      stop_at = 0.10   # Stop if 10% of rows fail
    )
  ) |>

  # Column existence checks
  col_exists(customer_id) |>
  col_exists(churn) |>

  # Uniqueness constraints
  rows_distinct(columns = customer_id) |>

  # Completeness checks
  col_vals_not_null(customer_id) |>
  col_vals_not_null(churn) |>
  col_vals_not_null(age) |>

  # Range validations
  col_vals_between(
    age,
    left = 18, right = 120,
    na_pass = FALSE,
    label = "Age must be between 18 and 120"
  ) |>
  col_vals_between(
    credit_score,
    left = 300, right = 850,
    na_pass = TRUE,
    label = "Credit score must be between 300 and 850"
  ) |>
  col_vals_between(
    satisfaction_score,
    left = 1, right = 5,
    na_pass = FALSE,
    label = "Satisfaction score must be 1-5"
  ) |>
  col_vals_gte(
    account_balance,
    value = 0,
    label = "Account balance must be non-negative"
  ) |>
  col_vals_gte(
    tenure_months,
    value = 0,
    label = "Tenure must be non-negative"
  ) |>

  # Categorical validations
  col_vals_in_set(
    gender,
    set = c("Male", "Female", "Other"),
    label = "Gender must be valid category"
  ) |>
  col_vals_in_set(
    geography,
    set = c("US", "UK", "Germany", "France", "Spain"),
    label = "Geography must be valid country"
  ) |>

  # Logical consistency checks
  col_vals_expr(
    expr = num_products >= 1 & num_products <= 6,
    label = "Number of products should be 1-6"
  ) |>
  col_vals_expr(
    expr = tenure_months >= 0,
    label = "Tenure cannot be negative"
  ) |>

  # Business rule validations
  col_vals_expr(
    expr = signup_date <= Sys.Date(),
    label = "Signup date cannot be in future"
  ) |>

  # Execute validation
  interrogate()

  # Log results
  if (all_passed(agent)) {
    log_info("✓ All data quality checks passed!")
  } else {
    log_warn("⚠ Some data quality checks failed")
    failed_checks <- get_sundered_data(agent, type = "fail")
    log_warn("  Failed checks: {nrow(failed_checks)}")
  }

  agent
}

#' Generate Data Quality Report
#'
#' Create beautiful HTML report with gt
#' @param agent pointblank agent object
#' @return gt table
#' @export
create_quality_report <- function(agent) {
  # Extract validation results
  report_data <- get_agent_report(agent, display_table = FALSE)

  # Create summary metrics
  summary <- tibble(
    metric = c(
      "Total Checks",
      "Passed",
      "Failed",
      "Success Rate"
    ),
    value = c(
      nrow(report_data),
      sum(report_data$all_passed, na.rm = TRUE),
      sum(!report_data$all_passed, na.rm = TRUE),
      paste0(
        round(mean(report_data$all_passed, na.rm = TRUE) * 100, 1),
        "%"
      )
    )
  )

  # Create gt table
  summary |>
    gt() |>
    tab_header(
      title = "Data Quality Summary",
      subtitle = "Automated validation results"
    ) |>
    cols_label(
      metric = "Metric",
      value = "Value"
    ) |>
    tab_style(
      style = cell_fill(color = "#e8f4f8"),
      locations = cells_body(rows = metric == "Success Rate")
    ) |>
    tab_options(
      table.font.size = 14,
      heading.background.color = "#2c3e50",
      heading.title.font.size = 18
    )
}

#' Calculate Data Quality Score
#'
#' Composite quality metric
#' @param data Input data
#' @return Quality score (0-100)
#' @export
calculate_quality_score <- function(data) {
  scores <- list(
    completeness = (1 - mean(rowSums(is.na(data)) / ncol(data))) * 100,
    uniqueness = (n_distinct(data$customer_id) / nrow(data)) * 100,
    validity = 100,  # Would be calculated from validation rules
    consistency = 100  # Would check referential integrity
  )

  # Weighted average
  weights <- c(0.3, 0.2, 0.3, 0.2)
  weighted_score <- sum(unlist(scores) * weights)

  list(
    overall_score = round(weighted_score, 1),
    component_scores = scores
  )
}

#' Detect Anomalies in Data
#'
#' Statistical anomaly detection
#' @param data Input data
#' @return Data with anomaly flags
#' @export
detect_anomalies <- function(data) {
  data |>
    mutate(
      # Z-score based anomaly detection for numeric columns
      age_zscore = scale(age)[,1],
      income_zscore = scale(income)[,1],
      balance_zscore = scale(account_balance)[,1],

      # Flag extreme values (|z| > 3)
      is_anomaly = abs(age_zscore) > 3 |
                   abs(income_zscore) > 3 |
                   abs(balance_zscore) > 3
    ) |>
    mutate(
      anomaly_reason = case_when(
        abs(age_zscore) > 3 ~ "Unusual age",
        abs(income_zscore) > 3 ~ "Unusual income",
        abs(balance_zscore) > 3 ~ "Unusual balance",
        .default = NA_character_
      )
    )
}

#' Generate Data Profiling Report
#'
#' Comprehensive data profiling
#' @param data Input data
#' @return Profile summary
#' @export
profile_data <- function(data) {
  # Numeric columns profile
  numeric_profile <- data |>
    select(where(is.numeric)) |>
    summarise(across(
      everything(),
      list(
        mean = ~mean(.x, na.rm = TRUE),
        median = ~median(.x, na.rm = TRUE),
        sd = ~sd(.x, na.rm = TRUE),
        min = ~min(.x, na.rm = TRUE),
        max = ~max(.x, na.rm = TRUE),
        missing_pct = ~mean(is.na(.x)) * 100
      )
    )) |>
    pivot_longer(
      everything(),
      names_to = c("variable", "statistic"),
      names_sep = "_(?=[^_]+$)",
      values_to = "value"
    )

  # Categorical columns profile
  categorical_profile <- data |>
    select(where(is.character) | where(is.factor)) |>
    summarise(across(
      everything(),
      list(
        n_unique = ~n_distinct(.x),
        mode = ~names(sort(table(.x), decreasing = TRUE))[1],
        missing_pct = ~mean(is.na(.x)) * 100
      )
    )) |>
    pivot_longer(
      everything(),
      names_to = c("variable", "statistic"),
      names_sep = "_(?=[^_]+$)",
      values_to = "value"
    )

  list(
    numeric = numeric_profile,
    categorical = categorical_profile,
    summary = tibble(
      total_rows = nrow(data),
      total_columns = ncol(data),
      memory_size_mb = object.size(data) / 1024^2,
      duplicate_rows = sum(duplicated(data))
    )
  )
}
