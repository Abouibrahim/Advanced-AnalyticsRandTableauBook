## Targets Pipeline for Reproducible Analytics
## This uses the modern targets package for workflow orchestration

library(targets)
library(tarchetypes)

# Set target-specific options
tar_option_set(
  packages = c(
    "tidyverse", "arrow", "duckdb", "tidymodels",
    "vetiver", "pins", "pointblank", "gt", "logger"
  ),
  format = "qs",  # Fast serialization
  memory = "transient",
  storage = "worker",
  retrieval = "worker",
  error = "continue"
)

# Source functions
source("R/functions/data_processing.R")
source("R/functions/feature_engineering.R")
source("R/functions/model_training.R")
source("R/functions/data_quality.R")
source("R/functions/insight_generation.R")

# Define the pipeline
list(
  ## 1. Data Ingestion with Arrow/Parquet
  tar_target(
    name = raw_data,
    command = generate_sample_data(),
    description = "Generate sample customer churn dataset"
  ),

  ## 2. Data Quality Validation with pointblank
  tar_target(
    name = data_quality_report,
    command = validate_data_quality(raw_data),
    description = "Run automated data quality checks"
  ),

  ## 3. Data Processing with modern tidyverse
  tar_target(
    name = processed_data,
    command = process_data(raw_data),
    description = "Clean and preprocess data using native pipe |>"
  ),

  ## 4. Save as Parquet for fast I/O
  tar_target(
    name = parquet_file,
    command = {
      path <- "data/processed/customer_data.parquet"
      arrow::write_parquet(processed_data, path)
      path
    },
    format = "file",
    description = "Save to Parquet format for efficiency"
  ),

  ## 5. Feature Engineering with DuckDB
  tar_target(
    name = feature_data,
    command = engineer_features(processed_data),
    description = "Create advanced features using DuckDB"
  ),

  ## 6. Train/Test Split
  tar_target(
    name = data_split,
    command = rsample::initial_split(
      feature_data,
      prop = 0.8,
      strata = churn
    ),
    description = "Split data for model training"
  ),

  ## 7. ML Model Training with tidymodels
  tar_target(
    name = churn_model,
    command = train_churn_model(data_split),
    description = "Train XGBoost model for churn prediction"
  ),

  ## 8. Model Performance Metrics
  tar_target(
    name = model_metrics,
    command = evaluate_model(churn_model, data_split),
    description = "Calculate model performance metrics"
  ),

  ## 9. Version Model with vetiver
  tar_target(
    name = vetiver_model,
    command = {
      v <- vetiver::vetiver_model(
        churn_model,
        "customer_churn_model",
        metadata = list(
          metrics = model_metrics,
          created_at = Sys.time()
        )
      )

      # Save to local pins board
      board <- pins::board_folder("models")
      vetiver::vetiver_pin_write(board, v)
      v
    },
    description = "Version and save model with vetiver"
  ),

  ## 10. Generate AI-Powered Insights
  tar_target(
    name = automated_insights,
    command = generate_insights(
      data = feature_data,
      model = churn_model,
      metrics = model_metrics
    ),
    description = "Generate narrative insights from data patterns"
  ),

  ## 11. Create Interactive Visualizations
  tar_target(
    name = interactive_plots,
    command = create_interactive_plots(feature_data, churn_model),
    description = "Generate ggiraph and plotly visualizations"
  ),

  ## 12. Export for Tableau (Hyper API)
  tar_target(
    name = tableau_extract,
    command = {
      source("R/tableau/generate_hyper.R")
      create_tableau_extract(
        data = feature_data,
        predictions = predict(churn_model, feature_data),
        output_path = "data/extracts/customer_churn.hyper"
      )
    },
    format = "file",
    description = "Generate optimized Tableau Hyper extract"
  ),

  ## 13. Generate Data Quality Dashboard
  tar_quarto(
    name = quality_dashboard,
    path = "dashboards/data_quality.qmd",
    description = "Render data quality Quarto dashboard"
  ),

  ## 14. Generate Analytics Report
  tar_quarto(
    name = analytics_report,
    path = "dashboards/analytics_report.qmd",
    description = "Render main analytics Quarto dashboard"
  )
)
