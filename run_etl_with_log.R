#!/usr/bin/env Rscript

# Create log file with timestamp
log_file <- paste0("ETL_OUTPUT_", format(Sys.time(), "%Y%m%d_%H%M%S"), ".log")

# Function to capture all output
cat("Starting ETL with output logging...\n")
cat("Log file:", log_file, "\n\n")

# Run ETL and capture all output to file
sink(log_file, append = FALSE, split = TRUE)  # split = TRUE shows output on console too

cat(rep("=", 80), "\n")
cat("ETL EXECUTION LOG - ", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n")
cat(rep("=", 80), "\n\n")

# Source and run the ETL
source('etl_log.R')
result <- run_etl()

cat("\n", rep("=", 80), "\n")
cat("ETL EXECUTION COMPLETED - ", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n")
cat(rep("=", 80), "\n")

# Stop capturing output
sink()

cat("\n✅ ETL execution completed!")
cat("\n📁 Full output saved to:", log_file)
cat("\n📊 Summary: Extracted", result$records_extracted, "| Loaded", result$records_loaded, "| Duration", round(result$duration_seconds, 2), "sec\n")