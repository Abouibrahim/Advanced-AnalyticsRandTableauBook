## Project .Rprofile
## Modern R development setup

options(
  repos = c(CRAN = "https://cloud.r-project.org"),
  # Use native pipe operator (R >= 4.1)
  usethis.pipe = "|>",
  # Better error messages
  error = rlang::entrace,
  # Parallel processing
  mc.cores = parallel::detectCores(),
  # Arrow optimizations
  arrow.use_threads = TRUE
)

# Load project dependencies
if (interactive()) {
  suppressMessages({
    library(tidyverse)
    library(targets)
    library(logger)
  })

  cat("🚀 Advanced Analytics R+Tableau Platform Loaded\n")
  cat("📊 Use tar_make() to run the ML pipeline\n")
  cat("🔌 Use plumber::pr_run() to start the API\n")
  cat("📈 Use quarto::quarto_render() for dashboards\n")
}
