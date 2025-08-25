# =============================================================================
# ETL_LOG.R - Vehicle Data ETL Process with Execution Logging
# =============================================================================
# Purpose: Extract vehicle data from CLMS, transform it, and load into data lake
#          with comprehensive execution logging and monitoring
# Author: [Your Name]
# Created: [Date]
# =============================================================================

# Load required libraries
library(DBI)
library(RMySQL)
library(dplyr)
library(janitor)
library(jsonlite)
library(digest)

# =============================================================================
# CONFIGURATION SECTION
# =============================================================================

# Database connection configuration to data sources (CLMS)
DB_CONFIG_clms <- list(
  host = Sys.getenv("clms_mysql_host"),
  user = Sys.getenv("clms_mysql_user"), 
  password = Sys.getenv("clms_mysql_pass"),
  dbname = Sys.getenv("clms_mysql_db"),
  port = as.numeric(Sys.getenv("clms_mysql_port"))
)

# Database connection configuration to data lake
DB_CONFIG <- list(
  host = Sys.getenv("DB_HOST"),
  user = Sys.getenv("DB_USER"), 
  password = Sys.getenv("DB_PASSWORD"),
  dbname = Sys.getenv("DB_NAME"),
  port = as.numeric(Sys.getenv("DB_PORT"))
)

# =============================================================================
# UTILITY FUNCTIONS
# =============================================================================

# Logging function with timestamps
log_message <- function(message) {
  cat(paste(Sys.time(), "-", message, "\n"))
}

# Configuration validation function
validate_config <- function(config, name) {
  required_fields <- c("host", "user", "password", "dbname", "port")
  missing <- sapply(required_fields, function(field) {
    is.na(config[[field]]) || config[[field]] == ""
  })
  
  if (any(missing)) {
    stop(paste("Missing", name, "configuration:", paste(names(missing)[missing], collapse = ", ")))
  }
}

# Helper function to get database connection to CLMS
get_db_connection_clms <- function() {
  tryCatch({
    dbConnect(MySQL(), 
              host = DB_CONFIG_clms$host,
              user = DB_CONFIG_clms$user,
              password = DB_CONFIG_clms$password,
              dbname = DB_CONFIG_clms$dbname,
              port = DB_CONFIG_clms$port)
  }, error = function(e) {
    stop("CLMS database connection failed: ", e$message)
  })
}

# Helper function to get database connection to data lake
get_db_connection <- function() {
  tryCatch({
    dbConnect(MySQL(), 
              host = DB_CONFIG$host,
              user = DB_CONFIG$user,
              password = DB_CONFIG$password,
              dbname = DB_CONFIG$dbname,
              port = DB_CONFIG$port)
  }, error = function(e) {
    stop("Data lake database connection failed: ", e$message)
  })
}

# =============================================================================
# DATABASE TABLE SETUP
# =============================================================================

# Function to create/update vehicles table with timestamp fields
create_vehicles_table <- function() {
  log_message("Creating/updating vehicles table with timestamp fields...")
  
  conn <- get_db_connection()
  tryCatch({
    create_table_query <- "
    CREATE TABLE IF NOT EXISTS vehicles (
        id INT AUTO_INCREMENT PRIMARY KEY,
        license_title VARCHAR(255),
        operator_name VARCHAR(255),
        plate_number VARCHAR(50),
        make VARCHAR(100),
        vehicle_type VARCHAR(100),
        manufacture_year INT,
        seating_capacity INT,
        tonnage DECIMAL(10,2),
        fuel_type VARCHAR(50),
        route VARCHAR(255),
        record_hash VARCHAR(32) NOT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        INDEX idx_plate_number (plate_number),
        INDEX idx_created_at (created_at),
        INDEX idx_record_hash (record_hash)
    )"
    
    dbExecute(conn, create_table_query)
    log_message("✓ Vehicles table ready with timestamp fields")
    
  }, error = function(e) {
    log_message(paste("Error creating vehicles table:", e$message))
    stop(e)
  }, finally = {
    dbDisconnect(conn)
  })
}

# Function to create ETL log table if it doesn't exist
create_etl_log_table <- function() {
  log_message("Creating ETL execution log table...")
  
  conn <- get_db_connection()
  tryCatch({
    create_table_query <- "
    CREATE TABLE IF NOT EXISTS etl_execution_log (
        id INT AUTO_INCREMENT PRIMARY KEY,
        job_name VARCHAR(100) NOT NULL,
        start_time DATETIME NOT NULL,
        end_time DATETIME,
        status ENUM('RUNNING', 'SUCCESS', 'FAILED') NOT NULL,
        records_extracted INT,
        records_loaded INT,
        data_quality_issues JSON,
        error_message TEXT,
        execution_duration_seconds INT,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
    )"
    
    dbExecute(conn, create_table_query)
    log_message("ETL execution log table ready")
    
  }, error = function(e) {
    log_message(paste("Error creating ETL log table:", e$message))
    stop(e)
  }, finally = {
    dbDisconnect(conn)
  })
}

# =============================================================================
# MAIN ETL FUNCTION WITH LOGGING
# =============================================================================

# Enhanced ETL function with comprehensive execution logging
transfer_vehicle_data_with_logging <- function() {
  start_time <- Sys.time()
  job_name <- "vehicle_data_transfer"
  execution_id <- NULL
  
  log_message("=== Starting Vehicle Data ETL Process ===")
  
  # Validate configurations
  validate_config(DB_CONFIG_clms, "CLMS")
  validate_config(DB_CONFIG, "Data Lake")
  
  # Record ETL start in the log table
  conn_log <- NULL
  tryCatch({
    conn_log <- get_db_connection()
    
    # Insert initial log entry
    insert_query <- sprintf("
      INSERT INTO etl_execution_log 
      (job_name, start_time, status) 
      VALUES ('%s', '%s', 'RUNNING')",
      job_name, 
      format(start_time, "%Y-%m-%d %H:%M:%S")
    )
    
    dbExecute(conn_log, insert_query)
    
    # Get the execution ID
    execution_id <- dbGetQuery(conn_log, "SELECT LAST_INSERT_ID() as id")$id
    log_message(paste("ETL execution logged with ID:", execution_id))
    
  }, error = function(e) {
    log_message(paste("Warning: Could not log ETL start:", e$message))
  }, finally = {
    if (!is.null(conn_log)) {
      dbDisconnect(conn_log)
    }
  })
  
  # Initialize variables for tracking
  records_extracted <- 0
  records_loaded <- 0
  data_quality <- NULL
  error_occurred <- NULL
  
  tryCatch({
    # EXTRACT: Get data from CLMS
    log_message("Phase 1: EXTRACT - Connecting to CLMS database...")
    conn <- NULL
    result <- NULL
    
    tryCatch({
      conn <- get_db_connection_clms()
      log_message("Extracting vehicle data from CLMS...")
      
      result <- dbGetQuery(conn, "SELECT 
        `License Title`,
        `Operator Name`,
        `Plate Number`,
        `Make`,
        `VehicleType`,
        `Manufacture Year`,
        `Seating Capacity`,
        `Tonnage`,
        `Fuel Type`,
        `Route`
    FROM `vehicles_report`
    WHERE `Valid To` >= CURDATE()
    AND `Application Status` = 'FINAL APPROVAL'
    ORDER BY `License Title`")
      
      records_extracted <- nrow(result)
      log_message(paste("✓ Successfully extracted", records_extracted, "records from CLMS"))
      
    }, error = function(e) {
      log_message(paste("✗ Error extracting data:", e$message))
      stop(e)
    }, finally = {
      if (!is.null(conn)) {
        dbDisconnect(conn)
        log_message("Disconnected from CLMS database")
      }
    })
    
    # Validate extraction
    if (is.null(result) || nrow(result) == 0) {
      stop("No data extracted from CLMS database")
    }
    
    # TRANSFORM: Clean and validate data
    log_message("Phase 2: TRANSFORM - Starting data transformation...")
    
    # Clean column names
    dataset_result <- result %>% janitor::clean_names()
    
    # Data type conversions
    dataset_result <- dataset_result %>%
      mutate(
        tonnage = as.numeric(tonnage),
        manufacture_year = as.integer(manufacture_year)
      )
    
    # Generate hash for each record (hash-based incremental loading)
    log_message("Generating record hashes for incremental loading...")
    
    # Create hash column using vectorized approach
    dataset_result$record_hash <- sapply(1:nrow(dataset_result), function(i) {
      row_data <- dataset_result[i, ]
      record_string <- paste(
        ifelse(is.na(row_data$license_title), "", row_data$license_title),
        ifelse(is.na(row_data$operator_name), "", row_data$operator_name),
        ifelse(is.na(row_data$plate_number), "", row_data$plate_number),
        ifelse(is.na(row_data$make), "", row_data$make),
        ifelse(is.na(row_data$vehicle_type), "", row_data$vehicle_type),
        ifelse(is.na(row_data$manufacture_year), "", row_data$manufacture_year),
        ifelse(is.na(row_data$seating_capacity), "", row_data$seating_capacity),
        ifelse(is.na(row_data$tonnage), "", row_data$tonnage),
        ifelse(is.na(row_data$fuel_type), "", row_data$fuel_type),
        ifelse(is.na(row_data$route), "", row_data$route),
        sep = "|"
      )
      digest(record_string, algo = "md5")
    })
    
    log_message(paste("✓ Generated hashes for", nrow(dataset_result), "records"))
    
    # Data quality checks (including hash-based verification)
    log_message("Performing data quality checks...")
    
    data_quality <- dataset_result %>%
      summarise(
        total_records = n(),
        missing_operators = sum(is.na(operator_name) | operator_name == ""),
        missing_plates = sum(is.na(plate_number) | plate_number == ""),
        duplicate_plates = sum(duplicated(plate_number)),
        duplicate_hashes = sum(duplicated(record_hash)),
        unique_hashes = length(unique(record_hash)),
        hash_integrity = all(!is.na(record_hash) & nchar(record_hash) == 32),
        empty_vehicle_types = sum(vehicle_type == "" | is.na(vehicle_type)),
        invalid_years = sum(manufacture_year < 1900 | manufacture_year > 2030, na.rm = TRUE)
      )
    
    log_message("Data Quality Summary:")
    log_message(paste("  • Total records:", data_quality$total_records))
    log_message(paste("  • Missing operators:", data_quality$missing_operators))
    log_message(paste("  • Missing plates:", data_quality$missing_plates))
    log_message(paste("  • Duplicate plates:", data_quality$duplicate_plates))
    log_message(paste("  • Duplicate hashes:", data_quality$duplicate_hashes))
    log_message(paste("  • Unique hashes:", data_quality$unique_hashes))
    log_message(paste("  • Hash integrity valid:", data_quality$hash_integrity))
    log_message(paste("  • Empty vehicle types:", data_quality$empty_vehicle_types))
    log_message(paste("  • Invalid years:", data_quality$invalid_years))
    
    # Warn about data quality issues
    if (data_quality$duplicate_plates > 0) {
      log_message(paste("⚠ WARNING: Found", data_quality$duplicate_plates, "duplicate plate numbers"))
    }
    
    if (data_quality$duplicate_hashes > 0) {
      log_message(paste("⚠ WARNING: Found", data_quality$duplicate_hashes, "duplicate record hashes - identical records detected"))
    }
    
    if (!data_quality$hash_integrity) {
      log_message("❌ ERROR: Hash integrity check failed - some hashes are invalid")
    }
    
    if (data_quality$unique_hashes != data_quality$total_records) {
      log_message(paste("⚠ WARNING: Hash uniqueness issue -", data_quality$total_records, "records but only", data_quality$unique_hashes, "unique hashes"))
    }
    
    if (data_quality$empty_vehicle_types > 0) {
      log_message(paste("⚠ WARNING: Found", data_quality$empty_vehicle_types, "records with empty vehicle types"))
    }
    
    # LOAD: Incremental data load to data lake
    log_message("Phase 3: LOAD - Starting incremental data load to data lake...")
    conn1 <- NULL
    
    tryCatch({
      conn1 <- get_db_connection()
      log_message("Connected to data lake database")
      
      # Start transaction
      dbBegin(conn1)
      
      # Get existing record hashes from data lake
      log_message("Retrieving existing record hashes for comparison...")
      existing_hashes_query <- "SELECT record_hash FROM vehicles"
      existing_hashes_result <- dbGetQuery(conn1, existing_hashes_query)
      existing_hashes <- existing_hashes_result$record_hash
      
      log_message(paste("Found", length(existing_hashes), "existing record hashes in data lake"))
      
      # Identify new records using hash comparison
      if (length(existing_hashes) > 0) {
        new_records <- dataset_result %>%
          filter(!record_hash %in% existing_hashes)
        
        log_message(paste("Hash comparison complete:", nrow(new_records), "new records identified"))
      } else {
        log_message("No existing records found - loading all records")
        new_records <- dataset_result
      }
      
      # Load only new records (hash-based incremental loading)
      if (nrow(new_records) > 0) {
        dbWriteTable(conn1, "vehicles", new_records, 
                     append = TRUE, row.names = FALSE)
        records_loaded <- nrow(new_records)
        log_message(paste("✓ Successfully loaded", records_loaded, "new records to data lake"))
        
        # Show sample of new record hashes for verification
        sample_hashes <- head(new_records$record_hash, 3)
        log_message(paste("Sample new record hashes:", paste(sample_hashes, collapse = ", ")))
      } else {
        records_loaded <- 0
        log_message("✓ No new records to load - all records already exist in data lake")
      }
      
      # Commit transaction
      dbCommit(conn1)
      
      # Verify the load
      count_check <- dbGetQuery(conn1, "SELECT COUNT(*) as total_rows FROM vehicles")
      log_message(paste("✓ Verification: Found", count_check$total_rows, "total rows in vehicles table"))
      
      # Additional verification for new records
      if (records_loaded > 0) {
        expected_total <- nrow(existing_plates) + records_loaded
        if (count_check$total_rows != expected_total) {
          warning("Row count mismatch after incremental load!")
        }
      }
      
    }, error = function(e) {
      log_message(paste("✗ Error during data load:", e$message))
      if (!is.null(conn1)) {
        dbRollback(conn1)
        log_message("Transaction rolled back due to error")
      }
      stop(e)
    }, finally = {
      if (!is.null(conn1)) {
        dbDisconnect(conn1)
        log_message("Disconnected from data lake database")
      }
    })
    
    log_message("✓ ETL process completed successfully!")
    
  }, error = function(e) {
    error_occurred <- e$message
    log_message(paste("✗ ETL process failed:", error_occurred))
  })
  
  # Calculate execution duration
  end_time <- Sys.time()
  duration_seconds <- as.numeric(difftime(end_time, start_time, units = "secs"))
  
  # Update ETL execution log with final results
  if (!is.null(execution_id)) {
    conn_log <- NULL
    tryCatch({
      conn_log <- get_db_connection()
      
      # Prepare data quality JSON
      quality_json <- if (!is.null(data_quality)) {
        jsonlite::toJSON(data_quality, auto_unbox = TRUE)
      } else {
        "null"
      }
      
      # Determine final status
      final_status <- if (is.null(error_occurred)) "SUCCESS" else "FAILED"
      
      # Update the log entry
      update_query <- sprintf("
        UPDATE etl_execution_log 
        SET 
          end_time = '%s',
          status = '%s',
          records_extracted = %d,
          records_loaded = %d,
          data_quality_issues = '%s',
          error_message = %s,
          execution_duration_seconds = %d
        WHERE id = %d",
        format(end_time, "%Y-%m-%d %H:%M:%S"),
        final_status,
        records_extracted,
        records_loaded,
        quality_json,
        if (is.null(error_occurred)) "NULL" else paste0("'", gsub("'", "''", error_occurred), "'"),
        round(duration_seconds),
        execution_id
      )
      
      dbExecute(conn_log, update_query)
      log_message(paste("✓ ETL execution log updated (ID:", execution_id, ")"))
      
    }, error = function(e) {
      log_message(paste("Warning: Could not update ETL log:", e$message))
    }, finally = {
      if (!is.null(conn_log)) {
        dbDisconnect(conn_log)
      }
    })
  }
  
  log_message("=== ETL Process Complete ===")
  
  # Return comprehensive results
  return(list(
    execution_id = execution_id,
    job_name = job_name,
    start_time = start_time,
    end_time = end_time,
    duration_seconds = duration_seconds,
    status = if (is.null(error_occurred)) "SUCCESS" else "FAILED",
    records_extracted = records_extracted,
    records_loaded = records_loaded,
    data_quality = data_quality,
    error_message = error_occurred
  ))
}

# =============================================================================
# ETL MONITORING AND REPORTING FUNCTIONS
# =============================================================================

# Function to query ETL execution history
get_etl_history <- function(limit = 10) {
  conn <- get_db_connection()
  tryCatch({
    history <- dbGetQuery(conn, sprintf("
      SELECT 
        id,
        job_name,
        start_time,
        end_time,
        status,
        records_extracted,
        records_loaded,
        execution_duration_seconds,
        created_at
      FROM etl_execution_log 
      ORDER BY start_time DESC 
      LIMIT %d", limit))
    
    return(history)
  }, finally = {
    dbDisconnect(conn)
  })
}

# Function to get ETL performance metrics
get_etl_metrics <- function(days = 30) {
  conn <- get_db_connection()
  tryCatch({
    metrics <- dbGetQuery(conn, sprintf("
      SELECT 
        COUNT(*) as total_runs,
        SUM(CASE WHEN status = 'SUCCESS' THEN 1 ELSE 0 END) as successful_runs,
        SUM(CASE WHEN status = 'FAILED' THEN 1 ELSE 0 END) as failed_runs,
        ROUND(AVG(records_loaded), 0) as avg_records_loaded,
        ROUND(AVG(execution_duration_seconds), 0) as avg_duration_seconds,
        MAX(records_loaded) as max_records_loaded,
        MIN(records_loaded) as min_records_loaded
      FROM etl_execution_log 
      WHERE start_time >= DATE_SUB(NOW(), INTERVAL %d DAY)", days))
    
    return(metrics)
  }, finally = {
    dbDisconnect(conn)
  })
}

# Function to get detailed data quality report
get_data_quality_report <- function(limit = 5) {
  conn <- get_db_connection()
  tryCatch({
    report <- dbGetQuery(conn, sprintf("
      SELECT 
        id,
        start_time,
        status,
        records_loaded,
        data_quality_issues
      FROM etl_execution_log 
      WHERE status = 'SUCCESS' 
      ORDER BY start_time DESC 
      LIMIT %d", limit))
    
    return(report)
  }, finally = {
    dbDisconnect(conn)
  })
}

# =============================================================================
# MAIN EXECUTION SECTION
# =============================================================================

# Initialize ETL infrastructure
init_etl_infrastructure <- function() {
  log_message("Initializing ETL infrastructure...")
  create_vehicles_table()
  create_etl_log_table()
  log_message("ETL infrastructure ready!")
}

# Run complete ETL process
run_etl <- function() {
  # Initialize infrastructure if needed
  init_etl_infrastructure()
  
  # Execute ETL with logging
  result <- transfer_vehicle_data_with_logging()
  
  # Print summary
  cat("\n" , rep("=", 60), "\n")
  cat("ETL EXECUTION SUMMARY\n")
  cat(rep("=", 60), "\n")
  cat("Execution ID:     ", result$execution_id, "\n")
  cat("Status:           ", result$status, "\n")
  cat("Records Extracted:", result$records_extracted, "\n")
  cat("Records Loaded:   ", result$records_loaded, "\n")
  cat("Duration:         ", round(result$duration_seconds, 2), "seconds\n")
  cat("Completed at:     ", as.character(result$end_time), "\n")
  cat(rep("=", 60), "\n\n")
  
  return(result)
}

# =============================================================================
# USAGE EXAMPLES (uncomment to run)
# =============================================================================

# # Run the complete ETL process
# etl_result <- run_etl()
# 
# # Check recent ETL history
# print("Recent ETL executions:")
# print(get_etl_history(5))
# 
# # View performance metrics
# print("ETL performance metrics (last 30 days):")
# print(get_etl_metrics(30))
# 
# # View data quality reports
# print("Recent data quality reports:")
# print(get_data_quality_report(3))