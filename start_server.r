#!/usr/bin/env Rscript

# Load the plumber library
library(plumber)

# Create and start the API server
cat("Starting Vehicle Licensing API server on port 8000...\n")
api <- plumb("r_api_server.r")
api$run(host = "0.0.0.0", port = 8000)