#!/usr/bin/env Rscript

# Vehicle Licensing API - Initialization Script
# This script installs required packages and sets up the environment

cat("Initializing Vehicle Licensing API...\n")

# List of required packages
required_packages <- c(
  "plumber",    # REST API framework
  "DBI",        # Database interface
  "RMySQL",     # MySQL connector
  "dplyr",      # Data manipulation
  "jsonlite",   # JSON parsing
  "httr"        # HTTP requests
)

# Function to install packages if not already installed
install_if_missing <- function(packages) {
  for (package in packages) {
    if (!requireNamespace(package, quietly = TRUE)) {
      cat(paste("Installing package:", package, "\n"))
      install.packages(package, repos = "https://cran.r-project.org", dependencies = TRUE)
    } else {
      cat(paste("Package already installed:", package, "\n"))
    }
  }
}

# Install required packages
cat("Checking and installing required packages...\n")
install_if_missing(required_packages)

# Test package loading
cat("Testing package loading...\n")
success <- TRUE
for (package in required_packages) {
  tryCatch({
    library(package, character.only = TRUE, quietly = TRUE)
    cat(paste("✓ Successfully loaded:", package, "\n"))
  }, error = function(e) {
    cat(paste("✗ Failed to load:", package, "-", e$message, "\n"))
    success <- FALSE
  })
}

if (success) {
  cat("\n✅ All packages installed and loaded successfully!\n")
  cat("Next steps:\n")
  cat("1. Set up your MySQL database using setup_database.sql\n")
  cat("2. Update database credentials in r_api_server.r\n")
  cat("3. Run the server with: Rscript start_server.R\n")
} else {
  cat("\n❌ Some packages failed to load. Please check the error messages above.\n")
}