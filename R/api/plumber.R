# Plumber API for Real-Time ML Predictions
# Modern REST API with automatic documentation

library(plumber)
library(tidyverse)
library(vetiver)
library(pins)
library(logger)

# Initialize logging
log_appender(appender_console)
log_threshold(INFO)

#* @apiTitle Customer Churn Prediction API
#* @apiDescription Real-time predictions for customer churn using vetiver + tidymodels
#* @apiVersion 1.0.0

#* Log system information
#* @get /
function() {
  list(
    status = "online",
    api_name = "Customer Churn Prediction API",
    version = "1.0.0",
    timestamp = Sys.time(),
    endpoints = list(
      "/predict" = "POST - Get churn predictions",
      "/health" = "GET - Health check",
      "/model-info" = "GET - Model metadata",
      "/feature-importance" = "GET - Feature importance scores"
    )
  )
}

#* Health check endpoint
#* @get /health
function() {
  list(
    status = "healthy",
    timestamp = Sys.time(),
    r_version = R.version.string
  )
}

#* Get model information
#* @get /model-info
function() {
  tryCatch({
    board <- pins::board_folder("models")
    model_info <- pins::pin_meta(board, "customer_churn_model")

    list(
      model_name = "customer_churn_model",
      version = model_info$version,
      created = model_info$created,
      metadata = model_info$user
    )
  }, error = function(e) {
    log_error("Error retrieving model info: {e$message}")
    list(error = "Model not found", message = e$message)
  })
}

#* Predict churn for a single customer
#* @param customer_id Customer ID
#* @param age Customer age
#* @param income Annual income
#* @param account_balance Account balance
#* @param num_products Number of products
#* @param credit_score Credit score
#* @param is_active Is account active (1/0)
#* @param tenure_months Tenure in months
#* @param satisfaction_score Satisfaction score (1-5)
#* @param num_complaints Number of complaints
#* @post /predict
function(
  customer_id = "CUST001",
  age = 35,
  income = 50000,
  account_balance = 5000,
  num_products = 2,
  credit_score = 650,
  is_active = 1,
  tenure_months = 24,
  satisfaction_score = 3,
  num_complaints = 0
) {
  tryCatch({
    log_info("Prediction request for customer: {customer_id}")

    # Load vetiver model
    board <- pins::board_folder("models")
    v <- vetiver::vetiver_pin_read(board, "customer_churn_model")

    # Create input data frame
    input_data <- tibble(
      customer_id = as.character(customer_id),
      age = as.numeric(age),
      income = as.numeric(income),
      account_balance = as.numeric(account_balance),
      num_products = as.numeric(num_products),
      credit_score = as.numeric(credit_score),
      is_active = as.numeric(is_active),
      tenure_months = as.numeric(tenure_months),
      satisfaction_score = as.numeric(satisfaction_score),
      num_complaints = as.numeric(num_complaints),
      # Add derived features (simplified)
      engagement_score = (num_products / 6) * 20 + is_active * 25 +
                        (satisfaction_score / 5) * 30,
      risk_score = (credit_score < 600) * 20 + num_complaints * 15
    )

    # Generate prediction
    prediction <- predict(v, input_data)

    # Calculate probability
    churn_prob <- if (".pred_1" %in% names(prediction)) {
      prediction$.pred_1[1]
    } else {
      as.numeric(prediction$.pred_class[1])
    }

    # Generate risk level
    risk_level <- case_when(
      churn_prob >= 0.7 ~ "HIGH",
      churn_prob >= 0.4 ~ "MEDIUM",
      TRUE ~ "LOW"
    )

    # Return structured response
    response <- list(
      customer_id = customer_id,
      prediction = list(
        will_churn = churn_prob > 0.5,
        churn_probability = round(churn_prob, 4),
        risk_level = risk_level
      ),
      inputs = as.list(input_data),
      recommendations = generate_recommendations(churn_prob, input_data),
      timestamp = Sys.time(),
      model_version = v$metadata$user$created_at %||% "1.0.0"
    )

    log_info("Prediction complete - Churn probability: {round(churn_prob, 3)}")

    response
  }, error = function(e) {
    log_error("Prediction error: {e$message}")
    list(
      error = "Prediction failed",
      message = e$message,
      timestamp = Sys.time()
    )
  })
}

#* Batch prediction for multiple customers
#* @param data JSON array of customer data
#* @post /predict-batch
#* @parser json
function(req, data) {
  tryCatch({
    log_info("Batch prediction request for {length(data)} customers")

    # Convert to data frame
    input_df <- bind_rows(data)

    # Load model
    board <- pins::board_folder("models")
    v <- vetiver::vetiver_pin_read(board, "customer_churn_model")

    # Generate predictions
    predictions <- predict(v, input_df)

    # Combine with input
    results <- bind_cols(input_df, predictions) |>
      mutate(
        churn_probability = .pred_1,
        risk_level = case_when(
          .pred_1 >= 0.7 ~ "HIGH",
          .pred_1 >= 0.4 ~ "MEDIUM",
          TRUE ~ "LOW"
        )
      )

    list(
      predictions = results,
      count = nrow(results),
      timestamp = Sys.time()
    )
  }, error = function(e) {
    log_error("Batch prediction error: {e$message}")
    list(error = "Batch prediction failed", message = e$message)
  })
}

#* Get feature importance
#* @get /feature-importance
function() {
  tryCatch({
    board <- pins::board_folder("models")
    v <- vetiver::vetiver_pin_read(board, "customer_churn_model")

    # Extract feature importance
    importance <- v$model |>
      extract_fit_parsnip() |>
      vip::vi() |>
      as_tibble() |>
      arrange(desc(Importance)) |>
      slice_head(n = 15)

    list(
      features = importance,
      timestamp = Sys.time()
    )
  }, error = function(e) {
    log_error("Error getting feature importance: {e$message}")
    list(error = "Failed to retrieve feature importance", message = e$message)
  })
}

# Helper function to generate recommendations
generate_recommendations <- function(churn_prob, customer_data) {
  recommendations <- list()

  if (churn_prob > 0.7) {
    recommendations <- append(recommendations, "URGENT: Schedule immediate retention call")
  }

  if (customer_data$satisfaction_score < 3) {
    recommendations <- append(recommendations, "Address satisfaction issues through customer service")
  }

  if (customer_data$num_products == 1) {
    recommendations <- append(recommendations, "Offer cross-sell opportunities")
  }

  if (customer_data$num_complaints > 2) {
    recommendations <- append(recommendations, "Escalate to senior account manager")
  }

  if (churn_prob > 0.5 && customer_data$tenure_months < 12) {
    recommendations <- append(recommendations, "Enroll in new customer onboarding program")
  }

  if (length(recommendations) == 0) {
    recommendations <- list("Continue standard customer engagement")
  }

  recommendations
}

#* @plumber
function(pr) {
  # Enable CORS
  pr |>
    pr_set_api_spec(function(spec) {
      spec$info$contact <- list(
        name = "Analytics Team",
        email = "analytics@example.com"
      )
      spec
    })
}
