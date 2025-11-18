# 🚀 Advanced Analytics with R and Tableau - Modern Edition

> A cutting-edge analytics platform showcasing the latest features of R 4.3+ and Tableau 2024+

## ✨ Innovative Features

### 🎯 What Makes This Different

1. **Bidirectional R-Tableau Pipeline**
   - R generates optimized Tableau Hyper extracts
   - Tableau calls R models via TabPy for real-time predictions
   - Automated workflow orchestration with `targets`

2. **AI-Powered Insight Generation**
   - Automated narrative insights from data patterns
   - Anomaly detection with statistical rigor
   - Natural language summaries of complex analytics

3. **MLOps-Ready Architecture**
   - Model versioning with `vetiver`
   - API deployment with `plumber`
   - Reproducible pipelines with `targets`
   - Data versioning with `pins`

4. **Next-Gen Data Processing**
   - Apache Arrow for columnar data (100x faster I/O)
   - DuckDB for in-process analytics (no database needed)
   - Parquet for efficient storage

5. **Interactive Dashboards**
   - Quarto dashboards (next-gen R Markdown)
   - Interactive plots with `ggiraph` and `plotly`
   - Beautiful tables with `gt`

6. **Enterprise Data Quality**
   - Automated data validation with `pointblank`
   - Quality metrics dashboard
   - Alerting system for data issues

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     Data Sources                             │
│              (CSV, Parquet, Databases, APIs)                 │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│              R Analytics Engine (targets)                    │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐      │
│  │ Data Quality │  │  Feature Eng │  │  ML Training │      │
│  │  (pointblank)│→ │   (tidyverse)│→ │ (tidymodels) │      │
│  └──────────────┘  └──────────────┘  └──────────────┘      │
└────────────┬───────────────────────────────┬────────────────┘
             │                               │
             │                               ▼
             │                    ┌──────────────────────┐
             │                    │   Model Registry     │
             │                    │  (vetiver + pins)    │
             │                    └──────────┬───────────┘
             │                               │
             ▼                               ▼
┌──────────────────────┐         ┌──────────────────────┐
│  Tableau Hyper API   │         │   Plumber REST API   │
│  (Optimized Extracts)│         │ (Real-time Scoring)  │
└──────────┬───────────┘         └──────────┬───────────┘
           │                                │
           ▼                                ▼
┌──────────────────────────────────────────────────────────┐
│                   Tableau Dashboards                      │
│    (Interactive Viz + TabPy R Integration)                │
└──────────────────────────────────────────────────────────┘
           │                                │
           └────────────┬───────────────────┘
                        ▼
            ┌──────────────────────┐
            │  Quarto Dashboards   │
            │ (Embedded Analytics) │
            └──────────────────────┘
```

## 🚦 Quick Start

### Prerequisites

```r
# Install required packages
install.packages(c(
  "tidyverse", "arrow", "duckdb", "targets", "tarchetypes",
  "tidymodels", "vetiver", "pins", "plumber", "gt", "ggiraph",
  "plotly", "quarto", "httr2", "pointblank", "future", "furrr"
))
```

### Running the Pipeline

```r
# 1. Run the ML pipeline
targets::tar_make()

# 2. Start the prediction API
plumber::pr_run(plumber::pr("R/api/plumber.R"), port = 8000)

# 3. Generate Tableau extract
source("R/tableau/generate_hyper.R")

# 4. Render dashboards
quarto::quarto_render("dashboards/")
```

## 📁 Project Structure

```
├── R/
│   ├── functions/          # Core analytics functions
│   ├── api/                # Plumber API endpoints
│   ├── tableau/            # Tableau integration scripts
│   └── models/             # Model training scripts
├── data/
│   ├── raw/                # Raw data files
│   ├── processed/          # Cleaned data (Parquet)
│   └── extracts/           # Tableau Hyper files
├── models/                 # Trained models (vetiver)
├── dashboards/             # Quarto dashboards
├── tableau/                # Tableau workbooks
├── tests/                  # Unit tests
├── _targets/               # Pipeline cache
├── _targets.R              # Pipeline definition
└── docker-compose.yml      # Deployment config
```

## 🎓 Key Concepts Demonstrated

### Modern R Features (4.3+)
- ✅ Native pipe operator `|>`
- ✅ Lambda function syntax `\(x)`
- ✅ `targets` for reproducible workflows
- ✅ `vetiver` for MLOps
- ✅ Arrow/Parquet for performance
- ✅ Quarto for dashboards

### Tableau Advanced Features
- ✅ TabPy integration for R models
- ✅ Hyper API for data extracts
- ✅ Parameter actions
- ✅ Dashboard actions
- ✅ Analytics extensions

### Innovation Highlights
- 🔥 Real-time ML predictions in Tableau
- 🔥 Automated insight narratives
- 🔥 Data quality monitoring
- 🔥 Reproducible analytics pipeline
- 🔥 API-first architecture

## 📚 Learning Path

1. **Chapter 1-3**: Modern R fundamentals & data pipeline
2. **Chapter 4-6**: ML with tidymodels & vetiver
3. **Chapter 7-9**: Tableau integration (TabPy & Hyper)
4. **Chapter 10-12**: Production deployment & MLOps

## 🐳 Deployment

```bash
# Build and run with Docker
docker-compose up -d

# API available at: http://localhost:8000
# Dashboards at: http://localhost:3000
```

## 🤝 Contributing

This is a demonstration project for the book. Feel free to extend it!

## 📄 License

MIT License - See LICENSE file for details

---

**Built with ❤️ using R 4.3+ and Tableau 2024+**
