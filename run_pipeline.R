#!/usr/bin/env Rscript

## Main Pipeline Execution Script
## Run this to execute the entire analytics pipeline

library(targets)
library(logger)
library(cli)

# Setup logging
log_appender(appender_file("pipeline.log"))
log_threshold(INFO)

cli_h1("Advanced Analytics Pipeline")
cli_alert_info("Starting R + Tableau analytics pipeline")

# Check dependencies
cli_h2("Checking Dependencies")
required_pkgs <- c(
  "tidyverse", "arrow", "duckdb", "targets", "tidymodels",
  "vetiver", "pins", "plumber", "pointblank", "quarto"
)

missing_pkgs <- setdiff(required_pkgs, rownames(installed.packages()))
if (length(missing_pkgs) > 0) {
  cli_alert_danger("Missing packages: {paste(missing_pkgs, collapse = ', ')}")
  cli_alert_info("Install with: install.packages(c('{paste(missing_pkgs, collapse = \"', '\"))'))")
  stop("Missing required packages")
} else {
  cli_alert_success("All required packages installed")
}

# Run targets pipeline
cli_h2("Running Targets Pipeline")
tryCatch({
  tar_make()
  cli_alert_success("Pipeline completed successfully!")
}, error = function(e) {
  cli_alert_danger("Pipeline failed: {e$message}")
  stop(e)
})

# Generate summary
cli_h2("Pipeline Summary")
tar_manifest() |>
  dplyr::mutate(
    status = purrr::map_chr(name, ~{
      if (tar_exist_objects(.x)) "✓ Complete" else "⚠ Missing"
    })
  ) |>
  dplyr::select(Target = name, Status = status) |>
  print()

# Show available outputs
cli_h2("Available Outputs")
cli_ul(c(
  "Data: data/processed/customer_data.parquet",
  "Tableau Extract: data/extracts/customer_churn.hyper",
  "Dashboards: Run 'quarto render dashboards/'",
  "API: Run 'plumber::pr_run(plumber::pr(\"R/api/plumber.R\"), port = 8000)'"
))

cli_h2("Next Steps")
cli_ol(c(
  "Start the API: Rscript -e \"plumber::pr_run(plumber::pr('R/api/plumber.R'), port = 8000)\"",
  "Render dashboards: quarto render dashboards/",
  "Open Tableau and connect to data/extracts/customer_churn.hyper",
  "Or use Docker: docker-compose up -d"
))

cli_alert_success("Pipeline execution complete!")
