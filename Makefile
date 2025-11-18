.PHONY: help setup pipeline api dashboard tableau docker clean test

# Default target
help:
	@echo "Advanced Analytics R + Tableau Platform"
	@echo ""
	@echo "Available commands:"
	@echo "  make setup      - Install R packages and dependencies"
	@echo "  make pipeline   - Run the targets pipeline"
	@echo "  make api        - Start the Plumber API"
	@echo "  make dashboard  - Render Quarto dashboards"
	@echo "  make tableau    - Generate Tableau extracts"
	@echo "  make docker     - Start Docker containers"
	@echo "  make test       - Run tests"
	@echo "  make clean      - Clean generated files"

# Install dependencies
setup:
	@echo "Installing R packages..."
	Rscript -e "install.packages(c( \
		'tidyverse', 'arrow', 'duckdb', 'targets', 'tarchetypes', \
		'tidymodels', 'vetiver', 'pins', 'plumber', 'gt', 'ggiraph', \
		'plotly', 'quarto', 'httr2', 'pointblank', 'logger', 'cli' \
	), repos = 'https://cloud.r-project.org')"
	@echo "✓ Setup complete!"

# Run pipeline
pipeline:
	@echo "Running analytics pipeline..."
	Rscript run_pipeline.R

# Start API
api:
	@echo "Starting Plumber API on port 8000..."
	Rscript -e "plumber::pr_run(plumber::pr('R/api/plumber.R'), host = '0.0.0.0', port = 8000)"

# Render dashboards
dashboard:
	@echo "Rendering Quarto dashboards..."
	quarto render dashboards/

# Generate Tableau extracts
tableau:
	@echo "Generating Tableau extracts..."
	Rscript -e "targets::tar_make(tableau_extract)"

# Docker operations
docker:
	@echo "Starting Docker containers..."
	docker-compose up -d
	@echo "Services available at:"
	@echo "  API:       http://localhost:8000"
	@echo "  TabPy:     http://localhost:9004"
	@echo "  Dashboard: http://localhost:3000"

docker-stop:
	@echo "Stopping Docker containers..."
	docker-compose down

docker-build:
	@echo "Building Docker images..."
	docker-compose build

# Run tests
test:
	@echo "Running tests..."
	Rscript -e "testthat::test_dir('tests')"

# Clean generated files
clean:
	@echo "Cleaning generated files..."
	rm -rf _targets/
	rm -rf data/processed/*
	rm -rf data/extracts/*
	rm -rf models/*
	rm -rf dashboards/*.html
	rm -rf dashboards/*_files/
	rm -f pipeline.log
	@echo "✓ Clean complete!"

# View pipeline visualization
viz:
	@echo "Generating pipeline visualization..."
	Rscript -e "targets::tar_visnetwork()"
