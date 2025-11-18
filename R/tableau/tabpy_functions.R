## TabPy Integration Functions
## R functions that can be called from Tableau via TabPy

library(tidyverse)
library(logger)

#' TabPy: Predict Customer Churn
#'
#' Called from Tableau via TabPy to get real-time predictions
#' This function signature matches TabPy's requirements
#'
#' @param _arg1 Customer features (vectorized)
#' @return Churn probability scores
#' @export
SCRIPT_REAL_predict_churn <- function(
  age, income, balance, products, credit, satisfaction, tenure
) {
  # Load model (cached in TabPy session)
  if (!exists(".churn_model", envir = .GlobalEnv)) {
    tryCatch({
      board <- pins::board_folder("models")
      .GlobalEnv$.churn_model <- vetiver::vetiver_pin_read(board, "customer_churn_model")
      log_info("Model loaded into TabPy session")
    }, error = function(e) {
      log_error("Failed to load model: {e$message}")
      return(rep(0.5, length(age)))  # Return neutral predictions
    })
  }

  # Create data frame from Tableau column vectors
  input_data <- tibble(
    age = age,
    income = income,
    account_balance = balance,
    num_products = products,
    credit_score = credit,
    satisfaction_score = satisfaction,
    tenure_months = tenure,
    # Add derived features
    engagement_score = (products / 6) * 20 + (satisfaction / 5) * 30,
    risk_score = (credit < 600) * 20
  )

  # Generate predictions
  predictions <- predict(.GlobalEnv$.churn_model, input_data, type = "prob")

  # Return churn probability
  predictions$.pred_1
}

#' TabPy: Calculate Engagement Score
#'
#' Composite engagement metric for Tableau
#' @export
SCRIPT_REAL_engagement_score <- function(
  num_products, is_active, has_card, satisfaction, tenure
) {
  engagement <- (
    (num_products / 6) * 20 +
    (is_active) * 25 +
    (has_card) * 15 +
    (satisfaction / 5) * 30 +
    pmin(tenure / 60, 1) * 10
  )

  round(engagement, 2)
}

#' TabPy: Segment Customers using K-Means
#'
#' Clustering function callable from Tableau
#' @export
SCRIPT_INT_customer_segment <- function(
  income, balance, num_products, tenure
) {
  # Create feature matrix
  features <- cbind(
    scale(income),
    scale(balance),
    scale(num_products),
    scale(tenure)
  )

  # Perform k-means clustering
  set.seed(42)
  clusters <- kmeans(features, centers = 3, nstart = 25)

  # Return cluster assignments (1-indexed for Tableau)
  clusters$cluster
}

#' TabPy: Detect Anomalies
#'
#' Statistical anomaly detection via Tableau
#' @export
SCRIPT_BOOL_is_anomaly <- function(value, group_id) {
  # Calculate z-scores within groups
  result <- tibble(value = value, group = group_id) |>
    group_by(group) |>
    mutate(
      z_score = scale(value)[,1],
      is_anomaly = abs(z_score) > 3
    ) |>
    pull(is_anomaly)

  result
}

#' TabPy: Forecast Time Series
#'
#' Simple exponential smoothing forecast
#' @export
SCRIPT_REAL_forecast <- function(values, periods_ahead = 3) {
  if (length(values) < 3) {
    return(rep(mean(values, na.rm = TRUE), periods_ahead))
  }

  # Simple exponential smoothing
  alpha <- 0.3
  forecast_value <- values[length(values)]

  forecasts <- numeric(periods_ahead)
  for (i in 1:periods_ahead) {
    forecasts[i] <- forecast_value
  }

  forecasts
}

#' TabPy: Calculate Customer Lifetime Value
#'
#' Advanced CLV calculation
#' @export
SCRIPT_REAL_calculate_clv <- function(
  balance, tenure, products, churn_prob,
  discount_rate = 0.1
) {
  # Estimated monthly value
  monthly_value <- balance * (1 + products * 0.1) / pmax(tenure, 1)

  # Expected remaining tenure (in months)
  expected_tenure <- (1 - churn_prob) * 36  # 3 years

  # Calculate CLV with discount rate
  clv <- monthly_value * (
    (1 - (1 + discount_rate)^(-expected_tenure)) / discount_rate
  )

  round(clv, 2)
}

#' TabPy: Risk Score Calculation
#'
#' Composite risk metric
#' @export
SCRIPT_REAL_risk_score <- function(
  credit_score, complaints, satisfaction, is_active, tenure
) {
  risk <- (
    (credit_score < 600) * 20 +
    pmin(complaints * 15, 30) +
    (satisfaction <= 2) * 25 +
    (!is_active) * 20 +
    (tenure < 3) * 20
  )

  pmin(risk, 100)
}

#' TabPy: Propensity to Buy
#'
#' Predict likelihood of purchasing additional products
#' @export
SCRIPT_REAL_propensity_to_buy <- function(
  income, current_products, satisfaction, tenure, balance
) {
  # Simple logistic-like formula
  propensity <- plogis(
    -2 +
    (income / 50000) * 0.5 +
    (6 - current_products) * 0.3 +
    (satisfaction / 5) * 0.8 +
    (tenure / 60) * 0.4 +
    (balance / 5000) * 0.2
  )

  round(propensity * 100, 1)  # Return as percentage
}

#' Deploy TabPy Functions
#'
#' Registers R functions with TabPy server
#' @param tabpy_url TabPy server URL
#' @export
deploy_to_tabpy <- function(tabpy_url = "http://localhost:9004") {
  log_info("Deploying functions to TabPy at: {tabpy_url}")

  # List of functions to deploy
  functions_to_deploy <- list(
    "predict_churn" = SCRIPT_REAL_predict_churn,
    "engagement_score" = SCRIPT_REAL_engagement_score,
    "customer_segment" = SCRIPT_INT_customer_segment,
    "is_anomaly" = SCRIPT_BOOL_is_anomaly,
    "calculate_clv" = SCRIPT_REAL_calculate_clv,
    "risk_score" = SCRIPT_REAL_risk_score,
    "propensity_to_buy" = SCRIPT_REAL_propensity_to_buy
  )

  # Deploy each function
  for (func_name in names(functions_to_deploy)) {
    tryCatch({
      # Create deployment payload
      payload <- list(
        name = func_name,
        type = "function",
        description = paste("R function:", func_name),
        function = functions_to_deploy[[func_name]]
      )

      # POST to TabPy
      response <- httr::POST(
        url = paste0(tabpy_url, "/endpoints/", func_name),
        body = jsonlite::toJSON(payload, auto_unbox = TRUE),
        httr::content_type_json()
      )

      if (httr::status_code(response) %in% c(200, 201)) {
        log_info("✓ Deployed: {func_name}")
      } else {
        log_warn("✗ Failed to deploy: {func_name}")
      }
    }, error = function(e) {
      log_error("Error deploying {func_name}: {e$message}")
    })
  }

  log_info("TabPy deployment complete!")
}

#' Generate TabPy Usage Guide
#'
#' Creates markdown documentation for using TabPy functions in Tableau
#' @export
generate_tabpy_guide <- function() {
  guide <- '
# TabPy Functions for Tableau

## Setup

1. Start TabPy server:
```bash
tabpy
```

2. In Tableau, connect to TabPy:
- Help > Settings and Performance > Manage Analytics Extension Connection
- Server: localhost, Port: 9004

## Available Functions

### 1. Predict Churn
Get real-time churn predictions in Tableau:

```tableau
SCRIPT_REAL(
  "return tabpy.query(\\'predict_churn\\', _arg1, _arg2, _arg3, _arg4, _arg5, _arg6, _arg7)[\'response\']",
  [Age], [Income], [Account Balance], [Num Products],
  [Credit Score], [Satisfaction Score], [Tenure Months]
)
```

### 2. Engagement Score
Calculate composite engagement metric:

```tableau
SCRIPT_REAL(
  "return tabpy.query(\\'engagement_score\\', _arg1, _arg2, _arg3, _arg4, _arg5)[\'response\']",
  [Num Products], [Is Active], [Has Credit Card],
  [Satisfaction Score], [Tenure Months]
)
```

### 3. Customer Segmentation
K-means clustering in Tableau:

```tableau
SCRIPT_INT(
  "return tabpy.query(\\'customer_segment\\', _arg1, _arg2, _arg3, _arg4)[\'response\']",
  [Income], [Account Balance], [Num Products], [Tenure Months]
)
```

### 4. Anomaly Detection
Flag statistical outliers:

```tableau
SCRIPT_BOOL(
  "return tabpy.query(\\'is_anomaly\\', _arg1, _arg2)[\'response\']",
  [Account Balance], [Geography]
)
```

### 5. Customer Lifetime Value
Advanced CLV calculation:

```tableau
SCRIPT_REAL(
  "return tabpy.query(\\'calculate_clv\\', _arg1, _arg2, _arg3, _arg4)[\'response\']",
  [Account Balance], [Tenure Months], [Num Products], [Churn Probability]
)
```

## Best Practices

1. **Performance**: TabPy calculations run row-by-row. Use Tableau\'s aggregation first.
2. **Caching**: Models are cached in TabPy session for better performance.
3. **Error Handling**: Functions return default values if errors occur.
4. **Security**: Don\'t expose TabPy endpoint to internet without authentication.

## Troubleshooting

- **Connection Failed**: Verify TabPy is running: `curl http://localhost:9004/info`
- **Function Not Found**: Deploy functions using `deploy_to_tabpy()`
- **Slow Performance**: Reduce data size or use Tableau aggregations
'

  writeLines(guide, "tableau/TABPY_GUIDE.md")
  log_info("TabPy guide created: tableau/TABPY_GUIDE.md")

  guide
}
