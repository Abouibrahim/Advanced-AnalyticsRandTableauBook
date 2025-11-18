#!/usr/bin/env Rscript

## Quick Demo Script
## Demonstrates key features without running full pipeline

library(tidyverse)
library(cli)

cli_h1("Advanced Analytics R + Tableau - Quick Demo")

# 1. Modern R Features
cli_h2("1. Modern R Syntax (R 4.3+)")

cli_alert_info("Native pipe operator |> and lambda syntax \\(x)")

demo_data <- tibble(
  customer_id = 1:100,
  age = sample(18:80, 100, replace = TRUE),
  income = rnorm(100, 50000, 15000)
)

# Using native pipe and lambda
result <- demo_data |>
  filter(age > 30) |>
  mutate(
    income_group = cut(income, breaks = 3, labels = c("Low", "Mid", "High")),
    age_squared = map_dbl(age, \(x) x^2)  # Lambda syntax!
  ) |>
  group_by(income_group) |>
  summarise(
    count = n(),
    avg_age = mean(age),
    .groups = "drop"
  )

print(result)
cli_alert_success("✓ Modern R syntax works!")

# 2. Data Processing Demo
cli_h2("2. Fast Data Processing")

cli_alert_info("Generating sample customer data...")

source("R/functions/data_processing.R")
sample_data <- generate_sample_data(n = 1000, seed = 42)

cli_alert_success("✓ Generated {nrow(sample_data)} customer records")
cli_alert_info("Preview:")
print(head(sample_data, 3))

# 3. Feature Engineering
cli_h2("3. Feature Engineering")

source("R/functions/feature_engineering.R")
featured_data <- engineer_features(sample_data)

new_features <- setdiff(names(featured_data), names(sample_data))
cli_alert_success("✓ Created {length(new_features)} new features:")
cli_ul(head(new_features, 10))

# 4. Data Quality
cli_h2("4. Data Quality Validation")

if (requireNamespace("pointblank", quietly = TRUE)) {
  source("R/functions/data_quality.R")
  quality <- calculate_quality_score(sample_data)

  cli_alert_success("✓ Data Quality Score: {quality$overall_score}%")
  cli_ul(c(
    paste("Completeness:", round(quality$component_scores$completeness, 1), "%"),
    paste("Uniqueness:", round(quality$component_scores$uniqueness, 1), "%")
  ))
} else {
  cli_alert_warning("Install 'pointblank' to see data quality features")
}

# 5. Tableau Integration
cli_h2("5. Tableau Integration")

cli_alert_info("Tableau integration features:")
cli_ul(c(
  "Hyper API: Generate optimized .hyper extracts",
  "TabPy: Call R functions from Tableau",
  "Real-time predictions via REST API"
))

cli_alert("Run 'source(\"R/tableau/generate_hyper.R\")' to create Tableau extracts")

# 6. API Preview
cli_h2("6. Prediction API")

cli_alert_info("API Endpoints:")
cli_ul(c(
  "GET  /health - Health check",
  "POST /predict - Single prediction",
  "POST /predict-batch - Batch predictions",
  "GET  /feature-importance - Model features"
))

cli_alert("Start API with: plumber::pr_run(plumber::pr('R/api/plumber.R'), port = 8000)")

# Summary
cli_h2("Summary")

cli_alert_success("Demo complete! Key features demonstrated:")
cli_ol(c(
  "Modern R 4.3+ syntax (native pipe, lambda)",
  "Fast data processing with tidyverse",
  "Advanced feature engineering",
  "Data quality monitoring",
  "Tableau integration (Hyper + TabPy)",
  "REST API for predictions"
))

cli_h3("Next Steps:")
cli_ol(c(
  "Run full pipeline: Rscript run_pipeline.R",
  "Or use Make: make pipeline",
  "Or use Docker: docker-compose up -d",
  "Read GETTING_STARTED.md for detailed guide"
))

cli_rule()
cli_alert_info("🚀 Welcome to modern R + Tableau analytics!")
