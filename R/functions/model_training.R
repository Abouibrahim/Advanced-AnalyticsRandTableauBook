## ML Model Training with tidymodels
## Modern machine learning workflow in R

library(tidymodels)
library(logger)
library(vetiver)

#' Train Customer Churn Model
#'
#' Uses tidymodels for modern ML workflow
#' @param data_split rsample split object
#' @return Fitted workflow
#' @export
train_churn_model <- function(data_split) {
  log_info("Training churn prediction model with tidymodels")

  train_data <- rsample::training(data_split)
  test_data <- rsample::testing(data_split)

  log_info("Training set: {nrow(train_data)} records")
  log_info("Test set: {nrow(test_data)} records")

  # Define recipe with modern preprocessing
  churn_recipe <- recipe(churn ~ ., data = train_data) |>
    # Remove ID and date fields
    step_rm(customer_id, signup_date) |>

    # Handle factor levels
    step_novel(all_nominal_predictors()) |>
    step_unknown(all_nominal_predictors()) |>

    # Numeric transformations
    step_normalize(all_numeric_predictors()) |>
    step_YeoJohnson(all_numeric_predictors()) |>

    # Create dummy variables
    step_dummy(all_nominal_predictors(), one_hot = FALSE) |>

    # Handle near-zero variance
    step_nzv(all_predictors()) |>

    # Handle correlations
    step_corr(all_numeric_predictors(), threshold = 0.9)

  # Define model specification - XGBoost for high performance
  xgb_spec <- boost_tree(
    trees = 500,
    tree_depth = tune(),
    min_n = tune(),
    loss_reduction = tune(),
    sample_size = tune(),
    mtry = tune(),
    learn_rate = tune()
  ) |>
    set_engine("xgboost", nthread = parallel::detectCores()) |>
    set_mode("classification")

  # Alternative: Random Forest specification
  rf_spec <- rand_forest(
    mtry = tune(),
    trees = 500,
    min_n = tune()
  ) |>
    set_engine("ranger", importance = "impurity", num.threads = parallel::detectCores()) |>
    set_mode("classification")

  # Create workflow
  churn_workflow <- workflow() |>
    add_recipe(churn_recipe) |>
    add_model(xgb_spec)

  # Set up cross-validation
  cv_folds <- vfold_cv(train_data, v = 5, strata = churn)

  # Define hyperparameter grid
  xgb_grid <- grid_latin_hypercube(
    tree_depth(range = c(3, 10)),
    min_n(range = c(5, 30)),
    loss_reduction(range = c(-2, 1)),
    sample_size = sample_prop(c(0.5, 1.0)),
    mtry(range = c(5, 15)),
    learn_rate(range = c(-2, -0.5)),
    size = 20
  )

  log_info("Starting hyperparameter tuning with {nrow(xgb_grid)} combinations")

  # Tune model (this may take a few minutes)
  xgb_tuned <- tune_grid(
    churn_workflow,
    resamples = cv_folds,
    grid = xgb_grid,
    metrics = metric_set(roc_auc, accuracy, precision, recall, f_meas),
    control = control_grid(
      save_pred = TRUE,
      save_workflow = TRUE,
      parallel_over = "everything"
    )
  )

  # Select best model
  best_params <- xgb_tuned |>
    select_best(metric = "roc_auc")

  log_info("Best ROC AUC: {round(max(collect_metrics(xgb_tuned)$mean), 4)}")

  # Finalize workflow with best parameters
  final_workflow <- churn_workflow |>
    finalize_workflow(best_params)

  # Fit on full training set
  final_fit <- final_workflow |>
    fit(train_data)

  log_info("Model training complete!")

  # Attach test data for later evaluation
  attr(final_fit, "test_data") <- test_data
  attr(final_fit, "tuning_results") <- xgb_tuned

  final_fit
}

#' Evaluate Model Performance
#'
#' Calculate comprehensive metrics
#' @param model Fitted workflow
#' @param data_split Original data split
#' @return Metrics tibble
#' @export
evaluate_model <- function(model, data_split) {
  log_info("Evaluating model performance")

  test_data <- rsample::testing(data_split)

  # Generate predictions
  predictions <- augment(model, test_data)

  # Calculate metrics
  metrics <- predictions |>
    metrics(truth = churn, estimate = .pred_class, .pred_1)

  # Confusion matrix
  conf_mat <- predictions |>
    conf_mat(truth = churn, estimate = .pred_class)

  # ROC curve
  roc_curve_data <- predictions |>
    roc_curve(truth = churn, .pred_1)

  log_info("Model Metrics:")
  log_info("  Accuracy: {round(metrics |> filter(.metric == 'accuracy') |> pull(.estimate), 4)}")
  log_info("  ROC AUC: {round(metrics |> filter(.metric == 'roc_auc') |> pull(.estimate), 4)}")

  # Return comprehensive results
  list(
    metrics = metrics,
    confusion_matrix = conf_mat,
    roc_curve = roc_curve_data,
    predictions = predictions
  )
}

#' Get Feature Importance
#'
#' Extract variable importance from model
#' @param model Fitted workflow
#' @return Importance scores
#' @export
get_feature_importance <- function(model) {
  model |>
    extract_fit_parsnip() |>
    vip::vi() |>
    as_tibble() |>
    arrange(desc(Importance)) |>
    slice_head(n = 20)
}

#' Create Model Card
#'
#' Document model metadata for governance
#' @param model Fitted model
#' @param metrics Performance metrics
#' @return List with model documentation
#' @export
create_model_card <- function(model, metrics) {
  list(
    model_name = "Customer Churn Prediction",
    version = "1.0.0",
    created_at = Sys.time(),
    framework = "tidymodels + xgboost",
    performance = metrics$metrics,
    intended_use = "Predict customer churn risk for proactive retention",
    training_data = "Customer transaction and behavior data",
    features = "Demographics, account activity, satisfaction metrics",
    limitations = "Model trained on historical data; may not capture sudden market changes",
    ethical_considerations = "Ensure fair treatment across demographic groups"
  )
}
