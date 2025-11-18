# Getting Started Guide

Welcome to the Advanced Analytics with R and Tableau platform! This guide will help you get up and running quickly.

## Prerequisites

### Required Software
- **R** (>= 4.3.0): [Download R](https://cloud.r-project.org/)
- **RStudio** (recommended): [Download RStudio](https://posit.co/download/rstudio-desktop/)
- **Quarto** (>= 1.3): [Download Quarto](https://quarto.org/docs/get-started/)
- **Tableau Desktop** (2023.3+): [Download Tableau](https://www.tableau.com/products/desktop)

### Optional Software
- **Docker** (for containerized deployment): [Download Docker](https://www.docker.com/get-started)
- **Python** (for Hyper API): `pip install tableauhyperapi`
- **TabPy** (for Tableau-R integration): `pip install tabpy`

## Quick Start (5 minutes)

### Option 1: Using Make (Recommended)

```bash
# Install dependencies
make setup

# Run the pipeline
make pipeline

# Start the API
make api  # In a separate terminal

# Render dashboards
make dashboard
```

### Option 2: Manual Setup

```r
# 1. Install R packages
install.packages(c(
  "tidyverse", "arrow", "duckdb", "targets", "tidymodels",
  "vetiver", "pins", "plumber", "gt", "ggiraph", "plotly",
  "quarto", "pointblank", "logger"
))

# 2. Run the pipeline
source("run_pipeline.R")

# 3. Start the API (in a new R session)
plumber::pr_run(plumber::pr("R/api/plumber.R"), port = 8000)

# 4. Render dashboards
quarto::quarto_render("dashboards/")
```

### Option 3: Using Docker

```bash
# Start all services
docker-compose up -d

# Access services:
# - API: http://localhost:8000
# - TabPy: http://localhost:9004
# - Dashboards: http://localhost:3000
```

## Step-by-Step Walkthrough

### Step 1: Understand the Project Structure

```
├── R/
│   ├── functions/          # Core analytics functions
│   ├── api/                # Plumber API
│   └── tableau/            # Tableau integration
├── data/                   # Data files
├── models/                 # Trained models
├── dashboards/             # Quarto dashboards
├── _targets.R              # Pipeline definition
└── docker-compose.yml      # Docker configuration
```

### Step 2: Run the Pipeline

The `targets` pipeline orchestrates all analytics tasks:

```r
library(targets)

# Visualize the pipeline
tar_visnetwork()

# Run the entire pipeline
tar_make()

# Run specific targets
tar_make(processed_data)
tar_make(churn_model)
```

**What the pipeline does:**
1. ✓ Generates sample customer data
2. ✓ Validates data quality
3. ✓ Engineers features
4. ✓ Trains ML model
5. ✓ Generates predictions
6. ✓ Creates Tableau extracts
7. ✓ Renders dashboards

### Step 3: Explore the API

Start the API:

```r
plumber::pr_run(plumber::pr("R/api/plumber.R"), port = 8000)
```

Test endpoints:

```bash
# Health check
curl http://localhost:8000/health

# Single prediction
curl -X POST "http://localhost:8000/predict" \
  -H "Content-Type: application/json" \
  -d '{
    "customer_id": "CUST001",
    "age": 35,
    "income": 50000,
    "account_balance": 5000,
    "num_products": 2,
    "credit_score": 650,
    "is_active": 1,
    "tenure_months": 24,
    "satisfaction_score": 3,
    "num_complaints": 0
  }'
```

Interactive API docs: http://localhost:8000/__docs__/

### Step 4: View Dashboards

Render Quarto dashboards:

```bash
quarto render dashboards/
```

Open in browser:
- `dashboards/analytics_report.html`
- `dashboards/data_quality.html`

**Features:**
- 📊 Interactive visualizations (ggiraph, plotly)
- 🤖 AI-generated insights
- 📈 Model performance metrics
- ✅ Data quality reports

### Step 5: Tableau Integration

#### Option A: Load Hyper Extract

1. Open Tableau Desktop
2. Connect to Data > Files > Hyper
3. Navigate to `data/extracts/customer_churn.hyper`
4. Start building dashboards!

#### Option B: Use TabPy for Real-time Predictions

1. Start TabPy server:
```bash
tabpy
```

2. In Tableau: Help > Settings > Manage Analytics Extension
   - Server: `localhost`
   - Port: `9004`

3. Use calculated fields with R functions:

```tableau
SCRIPT_REAL(
  "return tabpy.query('predict_churn', _arg1, _arg2)[\'response\']",
  [Age], [Income]
)
```

See `tableau/TABPY_GUIDE.md` for more examples.

### Step 6: Explore the Code

#### Key Files to Understand

**Pipeline Definition** (`_targets.R`):
- Defines the entire workflow
- Modern `targets` package for reproducibility
- Automatic caching and dependency tracking

**Data Processing** (`R/functions/data_processing.R`):
- Uses R 4.3+ native pipe `|>`
- Arrow/Parquet for fast I/O
- DuckDB for in-process analytics

**ML Training** (`R/functions/model_training.R`):
- `tidymodels` framework
- Hyperparameter tuning
- Cross-validation

**Model Deployment** (`R/api/plumber.R`):
- RESTful API with `plumber`
- `vetiver` for model versioning
- Auto-generated documentation

## Common Tasks

### Add New Features

Edit `R/functions/feature_engineering.R`:

```r
engineer_features <- function(data) {
  data |>
    mutate(
      # Add your custom feature
      my_new_feature = some_calculation(existing_column)
    )
}
```

### Retrain the Model

```r
# Modify model parameters in R/functions/model_training.R
# Then re-run pipeline
tar_make(churn_model)
```

### Update Dashboards

Edit `.qmd` files in `dashboards/` and re-render:

```bash
quarto render dashboards/analytics_report.qmd
```

### Deploy to Production

```bash
# Using Docker
docker-compose -f docker-compose.yml up -d

# Or deploy API to cloud platform (AWS, GCP, Azure)
# See deployment guides in docs/
```

## Troubleshooting

### Issue: Package installation fails

**Solution:**
```r
# Use pak for faster, more reliable installs
install.packages("pak")
pak::pkg_install("package_name")
```

### Issue: Pipeline fails

**Solution:**
```r
# Check specific target
tar_make(target_name, callr_function = NULL)  # Run in main session for debugging

# View errors
tar_meta(fields = error)
```

### Issue: API won't start

**Solution:**
- Check port 8000 is not in use: `lsof -i :8000`
- Verify model exists: `pins::board_folder("models") |> pins::pin_list()`

### Issue: Tableau can't connect to TabPy

**Solution:**
- Verify TabPy is running: `curl http://localhost:9004/info`
- Check firewall settings
- Deploy functions: `source("R/tableau/tabpy_functions.R"); deploy_to_tabpy()`

## Next Steps

1. **Customize the data**: Modify `generate_sample_data()` to match your domain
2. **Build Tableau dashboards**: Use the Hyper extract to create visualizations
3. **Extend the API**: Add new endpoints in `R/api/plumber.R`
4. **Schedule the pipeline**: Use cron or Airflow to run `targets::tar_make()` regularly
5. **Deploy to production**: Use Docker or cloud platforms

## Learning Resources

- **Targets**: https://books.ropensci.org/targets/
- **Tidymodels**: https://www.tidymodels.org/
- **Vetiver**: https://vetiver.rstudio.com/
- **Plumber**: https://www.rplumber.io/
- **Quarto**: https://quarto.org/
- **TabPy**: https://tableau.github.io/TabPy/

## Getting Help

- 📖 Check the [documentation](https://docs.example.com)
- 💬 Ask questions in [Discussions](https://github.com/example/repo/discussions)
- 🐛 Report bugs in [Issues](https://github.com/example/repo/issues)

---

Happy analyzing! 🚀
