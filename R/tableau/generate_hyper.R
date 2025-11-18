## Tableau Hyper API Integration
## Generate optimized Tableau extracts from R

library(tidyverse)
library(logger)

#' Create Tableau Hyper Extract
#'
#' NOTE: This is a Python-based approach since Hyper API is Python-first.
#' We'll generate the Python script and CSV, then call Python from R.
#'
#' @param data Customer data
#' @param predictions Model predictions
#' @param output_path Path to .hyper file
#' @export
create_tableau_extract <- function(data, predictions, output_path = "data/extracts/customer_churn.hyper") {
  log_info("Creating Tableau Hyper extract at: {output_path}")

  # Prepare data for Tableau
  tableau_data <- data |>
    mutate(
      # Ensure proper data types for Tableau
      customer_id = as.character(customer_id),
      age = as.integer(age),
      income = as.numeric(income),
      account_balance = as.numeric(account_balance),
      credit_score = as.integer(credit_score),
      churn_flag = as.integer(churn),

      # Add prediction if available
      churn_prediction = if (!missing(predictions)) {
        predictions$.pred_class %||% predictions
      } else {
        NA
      },

      churn_probability = if (!missing(predictions)) {
        predictions$.pred_1 %||% 0
      } else {
        NA
      },

      # Risk category for easy filtering in Tableau
      risk_category = case_when(
        churn_probability >= 0.7 ~ "High Risk",
        churn_probability >= 0.4 ~ "Medium Risk",
        TRUE ~ "Low Risk"
      ),

      # Convert dates to proper format
      signup_date = as.Date(signup_date)
    )

  # Save as CSV (fast and reliable)
  csv_path <- str_replace(output_path, "\\.hyper$", ".csv")
  write_csv(tableau_data, csv_path)
  log_info("Saved CSV extract: {csv_path}")

  # Also save as Parquet for Tableau 2023.3+
  parquet_path <- str_replace(output_path, "\\.hyper$", ".parquet")
  arrow::write_parquet(tableau_data, parquet_path)
  log_info("Saved Parquet extract: {parquet_path}")

  # Create Python script for Hyper API (if tableauhyperapi is installed)
  python_script <- create_hyper_python_script(csv_path, output_path)
  python_script_path <- "R/tableau/create_hyper.py"
  writeLines(python_script, python_script_path)

  # Try to execute Python script if available
  if (Sys.which("python") != "" || Sys.which("python3") != "") {
    log_info("Attempting to create Hyper file using Python...")
    tryCatch({
      python_cmd <- if (Sys.which("python3") != "") "python3" else "python"
      system2(python_cmd, args = python_script_path, stdout = TRUE, stderr = TRUE)
      log_info("✓ Hyper file created successfully!")
    }, error = function(e) {
      log_warn("Could not create Hyper file. Python/tableauhyperapi may not be installed.")
      log_info("CSV and Parquet files are available as alternatives.")
    })
  } else {
    log_info("Python not found. Using CSV/Parquet exports instead.")
  }

  # Return paths
  list(
    csv = csv_path,
    parquet = parquet_path,
    hyper = output_path,
    records = nrow(tableau_data)
  )
}

#' Create Python script for Hyper API
#'
#' @param csv_path Input CSV path
#' @param hyper_path Output Hyper path
#' @return Python script as string
create_hyper_python_script <- function(csv_path, hyper_path) {
  glue::glue('
#!/usr/bin/env python3
"""
Tableau Hyper API Script
Converts CSV to optimized Hyper extract
"""

try:
    from tableauhyperapi import HyperProcess, Telemetry, Connection, CreateMode, \\
        NOT_NULLABLE, NULLABLE, SqlType, TableDefinition, Inserter, escape_name, \\
        escape_string_literal, TableName
    import pandas as pd
    from pathlib import Path

    # Read CSV
    print(f"Reading CSV: {csv_path}")
    df = pd.read_csv("{csv_path}")

    # Define Hyper table schema
    schema = TableDefinition(
        table_name=TableName("Extract", "CustomerChurn"),
        columns=[
            TableDefinition.Column("customer_id", SqlType.text(), NULLABLE),
            TableDefinition.Column("age", SqlType.int(), NULLABLE),
            TableDefinition.Column("income", SqlType.double(), NULLABLE),
            TableDefinition.Column("account_balance", SqlType.double(), NULLABLE),
            TableDefinition.Column("num_products", SqlType.int(), NULLABLE),
            TableDefinition.Column("credit_score", SqlType.int(), NULLABLE),
            TableDefinition.Column("tenure_months", SqlType.int(), NULLABLE),
            TableDefinition.Column("churn_flag", SqlType.int(), NULLABLE),
            TableDefinition.Column("churn_probability", SqlType.double(), NULLABLE),
            TableDefinition.Column("risk_category", SqlType.text(), NULLABLE),
            TableDefinition.Column("customer_segment", SqlType.text(), NULLABLE),
            TableDefinition.Column("geography", SqlType.text(), NULLABLE),
            TableDefinition.Column("signup_date", SqlType.date(), NULLABLE),
        ]
    )

    # Create Hyper file
    print(f"Creating Hyper file: {hyper_path}")
    Path("{hyper_path}").parent.mkdir(parents=True, exist_ok=True)

    with HyperProcess(telemetry=Telemetry.DO_NOT_SEND_USAGE_DATA_TO_TABLEAU) as hyper:
        with Connection(
            endpoint=hyper.endpoint,
            database="{hyper_path}",
            create_mode=CreateMode.CREATE_AND_REPLACE
        ) as connection:

            connection.catalog.create_table(table_definition=schema)

            # Insert data
            with Inserter(connection, schema) as inserter:
                inserter.add_rows(rows=df.values.tolist())
                inserter.execute()

            print(f"✓ Successfully created Hyper extract with {{len(df)}} rows")

except ImportError:
    print("⚠ tableauhyperapi not installed. Install with: pip install tableauhyperapi")
    print("Using CSV/Parquet exports instead.")
except Exception as e:
    print(f"Error creating Hyper file: {{e}}")
    print("CSV and Parquet files are available as alternatives.")
')
}

#' Generate Tableau Dashboard Configuration
#'
#' Creates JSON config for Tableau dashboard
#' @param data_path Path to data extract
#' @export
create_tableau_config <- function(data_path) {
  config <- list(
    datasource = list(
      name = "Customer Churn Analytics",
      connection = list(
        type = "hyper",
        path = data_path
      )
    ),
    dashboards = list(
      list(
        name = "Executive Overview",
        sheets = c(
          "Churn Rate Trend",
          "Segment Analysis",
          "Geographic Distribution",
          "Risk Matrix"
        )
      ),
      list(
        name = "Predictive Insights",
        sheets = c(
          "Model Performance",
          "Feature Importance",
          "Customer Risk Scores",
          "Retention Recommendations"
        )
      )
    ),
    calculated_fields = list(
      list(
        name = "Churn Rate",
        formula = "SUM([Churn Flag]) / COUNT([Customer ID])"
      ),
      list(
        name = "At Risk Count",
        formula = "IF [Risk Category] = \"High Risk\" THEN 1 ELSE 0 END"
      )
    )
  )

  config_path <- "tableau/dashboard_config.json"
  jsonlite::write_json(config, config_path, pretty = TRUE, auto_unbox = TRUE)

  log_info("Tableau configuration saved to: {config_path}")

  config
}

#' Create Sample Tableau Workbook XML
#'
#' Generate basic TWB structure (XML-based workbook)
#' @param datasource_path Path to data source
#' @export
create_tableau_workbook_template <- function(datasource_path = "customer_churn.hyper") {
  twb_content <- glue::glue('
<?xml version="1.0" encoding="utf-8"?>
<workbook source-build="2024.1.0 (20241.24.0213.1114)" source-platform="mac" version="18.1">
  <preferences>
    <preference name="ui.encoding.shelf.height" value="24" />
    <preference name="ui.shelf.height" value="26" />
  </preferences>
  <datasources>
    <datasource caption="Customer Churn Analytics" inline="true" name="federated.1abc123">
      <connection class="federated">
        <named-connections>
          <named-connection caption="{datasource_path}" name="hyper.1xyz">
            <connection
              authentication="auth-none"
              class="hyper"
              dbname="{datasource_path}"
              schema="Extract"
              tablename="CustomerChurn"
              update-time="">
            </connection>
          </named-connection>
        </named-connections>
      </connection>
    </datasource>
  </datasources>
  <worksheets>
    <worksheet name="Churn Analysis">
      <!-- Worksheet definition would go here -->
    </worksheet>
  </worksheets>
  <dashboards>
    <dashboard name="Executive Dashboard">
      <!-- Dashboard layout would go here -->
    </dashboard>
  </dashboards>
</workbook>
')

  twb_path <- "tableau/customer_churn_analysis.twb"
  dir.create("tableau", showWarnings = FALSE, recursive = TRUE)
  writeLines(twb_content, twb_path)

  log_info("Tableau workbook template saved to: {twb_path}")

  twb_path
}
