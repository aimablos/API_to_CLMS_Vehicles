# Vehicle Licensing API Server in R
# Install required packages if not already installed
# install.packages(c("plumber", "DBI", "RMySQL", "dplyr", "jsonlite", "httr"))

library(plumber)
library(DBI)
library(RMySQL)
library(dplyr)
library(jsonlite)

# Load environment variables from .env file
if (file.exists(".env")) {
  env_vars <- readLines(".env")
  env_vars <- env_vars[!grepl("^#", env_vars) & grepl("=", env_vars) & nchar(env_vars) > 0]
  for (var in env_vars) {
    parts <- strsplit(var, "=", fixed = TRUE)[[1]]
    if (length(parts) >= 2) {
      key <- parts[1]
      value <- paste(parts[2:length(parts)], collapse = "=")
      do.call(Sys.setenv, setNames(list(value), key))
    }
  }
}

# Database connection configuration from environment variables
DB_CONFIG <- list(
  host = Sys.getenv("DB_HOST"),
  user = Sys.getenv("DB_USER"), 
  password = Sys.getenv("DB_PASSWORD"),
  dbname = Sys.getenv("DB_NAME"),
  port = as.numeric(Sys.getenv("DB_PORT"))
)

# Helper function to get database connection
get_db_connection <- function() {
  tryCatch({
    dbConnect(MySQL(), 
              host = DB_CONFIG$host,
              user = DB_CONFIG$user,
              password = DB_CONFIG$password,
              dbname = DB_CONFIG$dbname,
              port = DB_CONFIG$port)
  }, error = function(e) {
    stop("Database connection failed: ", e$message)
  })
}

# Helper function to safely execute queries
safe_query <- function(query, params = list()) {
  con <- get_db_connection()
  on.exit(dbDisconnect(con))
  
  tryCatch({
    if(length(params) > 0) {
      # Escape parameters to prevent SQL injection
      escaped_params <- lapply(params, function(p) {
        if(is.character(p)) {
          paste0("'", gsub("'", "''", p), "'")
        } else {
          as.character(p)
        }
      })
      
      # Replace ? with escaped parameters
      final_query <- query
      for(i in seq_along(escaped_params)) {
        final_query <- sub("\\?", escaped_params[[i]], final_query)
      }
      
      result <- dbGetQuery(con, final_query)
    } else {
      result <- dbGetQuery(con, query)
    }
    return(result)
  }, error = function(e) {
    stop("Query execution failed: ", e$message)
  })
}

# Helper function to safely execute non-query statements
safe_execute <- function(query, params = list()) {
  con <- get_db_connection()
  on.exit(dbDisconnect(con))
  
  tryCatch({
    if(length(params) > 0) {
      # Escape parameters to prevent SQL injection
      escaped_params <- lapply(params, function(p) {
        if(is.character(p)) {
          paste0("'", gsub("'", "''", p), "'")
        } else {
          as.character(p)
        }
      })
      
      # Replace ? with escaped parameters
      final_query <- query
      for(i in seq_along(escaped_params)) {
        final_query <- sub("\\?", escaped_params[[i]], final_query)
      }
      
      result <- dbExecute(con, final_query)
    } else {
      result <- dbExecute(con, query)
    }
    return(result)
  }, error = function(e) {
    stop("Query execution failed: ", e$message)
  })
}

#* @apiTitle Vehicle Licensing API
#* @apiDescription REST API for vehicle licensing database built with R and Plumber
#* @apiVersion 1.0.0

#* Enable CORS
#* @filter cors
cors <- function(req, res) {
  res$setHeader("Access-Control-Allow-Origin", "*")
  res$setHeader("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
  res$setHeader("Access-Control-Allow-Headers", "Content-Type, Authorization")
  
  if (req$REQUEST_METHOD == "OPTIONS") {
    res$status <- 200
    return(list())
  } else {
    forward()
  }
}

#* Health check endpoint
#* @get /health
function() {
  tryCatch({
    con <- get_db_connection()
    dbDisconnect(con)
    list(status = "healthy", timestamp = Sys.time())
  }, error = function(e) {
    list(status = "unhealthy", error = e$message)
  })
}

#* Get all vehicles with optional filtering
#* @get /api/vehicles
#* @param license_type:str Filter by license type (optional)
#* @param make:str Filter by vehicle make (optional) 
#* @param vehicle_type:str Filter by vehicle type (optional)
#* @param fuel_type:str Filter by fuel type (optional)
#* @param year_from:int Minimum manufacture year (optional)
#* @param year_to:int Maximum manufacture year (optional)
#* @param operator:str Filter by operator name (optional)
#* @param plate:str Filter by plate number (optional)
#* @param limit:int Number of records per page (default: 50)
#* @param offset:int Number of records to skip (default: 0)
function(license_type = NULL, make = NULL, vehicle_type = NULL, fuel_type = NULL,
         year_from = NULL, year_to = NULL, operator = NULL, plate = NULL,
         limit = 50, offset = 0) {
  
  # Build WHERE clause using parameterized queries
  where_conditions <- c()
  params <- list()
  
  if (!is.null(license_type)) {
    where_conditions <- c(where_conditions, "license_title LIKE ?")
    params <- append(params, paste0("%", license_type, "%"))
  }
  if (!is.null(make)) {
    where_conditions <- c(where_conditions, "make LIKE ?")
    params <- append(params, paste0("%", make, "%"))
  }
  if (!is.null(vehicle_type)) {
    where_conditions <- c(where_conditions, "vehicle_type = ?")
    params <- append(params, vehicle_type)
  }
  if (!is.null(fuel_type)) {
    where_conditions <- c(where_conditions, "fuel_type = ?")
    params <- append(params, fuel_type)
  }
  if (!is.null(year_from)) {
    where_conditions <- c(where_conditions, "manufacture_year >= ?")
    params <- append(params, as.numeric(year_from))
  }
  if (!is.null(year_to)) {
    where_conditions <- c(where_conditions, "manufacture_year <= ?")
    params <- append(params, as.numeric(year_to))
  }
  if (!is.null(operator)) {
    where_conditions <- c(where_conditions, "operator_name LIKE ?")
    params <- append(params, paste0("%", operator, "%"))
  }
  if (!is.null(plate)) {
    where_conditions <- c(where_conditions, "plate_number LIKE ?")
    params <- append(params, paste0("%", plate, "%"))
  }
  
  # Construct query
  where_clause <- if(length(where_conditions) > 0) {
    paste("WHERE", paste(where_conditions, collapse = " AND "))
  } else {
    ""
  }
  
  # Get data with pagination
  query <- paste("SELECT * FROM vehicles", where_clause, 
                 "ORDER BY operator_name LIMIT ? OFFSET ?")
  
  # Get total count
  count_query <- paste("SELECT COUNT(*) as total FROM vehicles", where_clause)
  
  # Add limit and offset to params for main query
  main_query_params <- append(params, list(as.numeric(limit), as.numeric(offset)))
  
  tryCatch({
    data <- safe_query(query, main_query_params)
    total_result <- safe_query(count_query, params)
    total <- total_result$total[1]
    
    list(
      data = data,
      pagination = list(
        total = total,
        limit = as.numeric(limit),
        offset = as.numeric(offset),
        pages = ceiling(total / as.numeric(limit))
      )
    )
  }, error = function(e) {
    list(error = e$message)
  })
}

#* Get vehicle by ID
#* @get /api/vehicles/<id:int>
function(id) {
  query <- "SELECT * FROM vehicles WHERE id = ?"
  
  tryCatch({
    result <- safe_query(query, list(id))
    if(nrow(result) == 0) {
      list(error = "Vehicle not found")
    } else {
      result[1,]  # Return first row as list
    }
  }, error = function(e) {
    list(error = e$message)
  })
}

#* Get vehicle by plate number
#* @get /api/vehicles/plate/<plate>
function(plate) {
  query <- "SELECT * FROM vehicles WHERE plate_number = ?"
  
  tryCatch({
    result <- safe_query(query, list(plate))
    if(nrow(result) == 0) {
      list(error = "Vehicle not found")
    } else {
      result[1,]
    }
  }, error = function(e) {
    list(error = e$message)
  })
}

#* Get all operators with vehicle counts
#* @get /api/operators
function() {
  query <- "
    SELECT 
      operator_name,
      COUNT(*) as vehicle_count,
      GROUP_CONCAT(DISTINCT vehicle_type) as vehicle_types
    FROM vehicles 
    GROUP BY operator_name 
    ORDER BY operator_name
  "
  
  tryCatch({
    safe_query(query)
  }, error = function(e) {
    list(error = e$message)
  })
}

#* Get database statistics
#* @get /api/stats
function() {
  tryCatch({
    # Total vehicles
    total_query <- "SELECT COUNT(*) as total FROM vehicles"
    total_result <- safe_query(total_query)
    
    # By vehicle type
    type_query <- "SELECT vehicle_type, COUNT(*) as count FROM vehicles GROUP BY vehicle_type ORDER BY count DESC"
    type_result <- safe_query(type_query)
    
    # By fuel type
    fuel_query <- "SELECT fuel_type, COUNT(*) as count FROM vehicles WHERE fuel_type IS NOT NULL AND fuel_type != '' GROUP BY fuel_type ORDER BY count DESC"
    fuel_result <- safe_query(fuel_query)
    
    # By manufacture year
    year_query <- "SELECT manufacture_year, COUNT(*) as count FROM vehicles WHERE manufacture_year IS NOT NULL GROUP BY manufacture_year ORDER BY manufacture_year DESC"
    year_result <- safe_query(year_query)
    
    # By make
    make_query <- "SELECT make, COUNT(*) as count FROM vehicles GROUP BY make ORDER BY count DESC"
    make_result <- safe_query(make_query)
    
    list(
      total_vehicles = total_result$total[1],
      by_vehicle_type = type_result,
      by_fuel_type = fuel_result,
      by_year = year_result,
      by_make = make_result
    )
  }, error = function(e) {
    list(error = e$message)
  })
}

#* Get transport routes
#* @get /api/routes
function() {
  query <- "
    SELECT DISTINCT route, COUNT(*) as vehicle_count
    FROM vehicles 
    WHERE route IS NOT NULL AND route != ''
    GROUP BY route
    ORDER BY vehicle_count DESC
  "
  
  tryCatch({
    safe_query(query)
  }, error = function(e) {
    list(error = e$message)
  })
}

#* Get all vehicles data for researchers with limited columns
#* @get /api/research/vehicles
#* @param limit:int Number of records per page (default: 1000, max: 10000)
#* @param offset:int Number of records to skip (default: 0)
#* @param make:str Filter by vehicle make (optional)
#* @param vehicle_type:str Filter by vehicle type (optional)
#* @param fuel_type:str Filter by fuel type (optional)
#* @param year_from:int Minimum manufacture year (optional)
#* @param year_to:int Maximum manufacture year (optional)
function(limit = 1000, offset = 0, make = NULL, vehicle_type = NULL, fuel_type = NULL,
         year_from = NULL, year_to = NULL) {
  
  # Limit maximum records per request for performance
  limit <- min(as.numeric(limit), 10000)
  
  # Build WHERE clause using parameterized queries
  where_conditions <- c()
  params <- list()
  
  if (!is.null(make)) {
    where_conditions <- c(where_conditions, "make LIKE ?")
    params <- append(params, paste0("%", make, "%"))
  }
  if (!is.null(vehicle_type)) {
    where_conditions <- c(where_conditions, "vehicle_type = ?")
    params <- append(params, vehicle_type)
  }
  if (!is.null(fuel_type)) {
    where_conditions <- c(where_conditions, "fuel_type = ?")
    params <- append(params, fuel_type)
  }
  if (!is.null(year_from)) {
    where_conditions <- c(where_conditions, "manufacture_year >= ?")
    params <- append(params, as.numeric(year_from))
  }
  if (!is.null(year_to)) {
    where_conditions <- c(where_conditions, "manufacture_year <= ?")
    params <- append(params, as.numeric(year_to))
  }
  
  # Construct query with only researcher-relevant columns
  where_clause <- if(length(where_conditions) > 0) {
    paste("WHERE", paste(where_conditions, collapse = " AND "))
  } else {
    ""
  }
  
  # Select only the columns researchers need (no sensitive operator info)
  query <- paste("
    SELECT 
      id,
      license_title,
      make,
      vehicle_type,
      manufacture_year,
      seating_capacity,
      tonnage,
      fuel_type,
      route,
      record_hash
    FROM vehicles", 
    where_clause, 
    "ORDER BY id LIMIT ? OFFSET ?")
  
  # Get total count for pagination
  count_query <- paste("SELECT COUNT(*) as total FROM vehicles", where_clause)
  
  # Add limit and offset to params for main query
  main_query_params <- append(params, list(as.numeric(limit), as.numeric(offset)))
  
  tryCatch({
    data <- safe_query(query, main_query_params)
    total_result <- safe_query(count_query, params)
    total <- total_result$total[1]
    
    list(
      data = data,
      pagination = list(
        total = total,
        limit = as.numeric(limit),
        offset = as.numeric(offset),
        pages = ceiling(total / as.numeric(limit))
      ),
      metadata = list(
        description = "Vehicle data for research purposes - limited columns only",
        columns = c("id", "license_title", "make", "vehicle_type", "manufacture_year", 
                   "seating_capacity", "tonnage", "fuel_type", "route", "record_hash"),
        note = "Operator personal information excluded for privacy"
      )
    )
  }, error = function(e) {
    list(error = e$message)
  })
}

#* Add new vehicle
#* @post /api/vehicles
function(req) {
  tryCatch({
    # Parse JSON body
    body <- jsonlite::fromJSON(req$postBody)
    
    # Validate required fields
    required_fields <- c("license_title", "operator_name", "plate_number", "make", "vehicle_type")
    missing_fields <- required_fields[!required_fields %in% names(body)]
    
    if(length(missing_fields) > 0) {
      return(list(error = paste("Missing required fields:", paste(missing_fields, collapse = ", "))))
    }
    
    # Check if plate number already exists
    check_query <- "SELECT id FROM vehicles WHERE plate_number = ?"
    existing <- safe_query(check_query, list(body$plate_number))
    
    if(nrow(existing) > 0) {
      return(list(error = "Vehicle with this plate number already exists"))
    }
    
    # Insert new vehicle
    insert_query <- "
      INSERT INTO vehicles 
      (license_title, operator_name, plate_number, make, vehicle_type, manufacture_year, seating_capacity, tonnage, fuel_type, route)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    "
    
    # Use safe_execute function with proper parameter handling
    result <- safe_execute(insert_query, list(
      body$license_title %||% "",
      body$operator_name %||% "",
      body$plate_number %||% "",
      body$make %||% "",
      body$vehicle_type %||% "",
      body$manufacture_year %||% NULL,
      body$seating_capacity %||% NULL,
      body$tonnage %||% NULL,
      body$fuel_type %||% NULL,
      body$route %||% NULL
    ))
    
    list(message = "Vehicle added successfully")
    
  }, error = function(e) {
    list(error = e$message)
  })
}

#* Update vehicle
#* @put /api/vehicles/<id:int>
function(id, req) {
  tryCatch({
    # Parse JSON body
    body <- jsonlite::fromJSON(req$postBody)
    
    # Check if vehicle exists
    check_query <- "SELECT id FROM vehicles WHERE id = ?"
    existing <- safe_query(check_query, list(id))
    
    if(nrow(existing) == 0) {
      return(list(error = "Vehicle not found"))
    }
    
    # Build update query dynamically
    fields <- names(body)
    if(length(fields) == 0) {
      return(list(error = "No fields to update"))
    }
    
    set_clause <- paste(paste0(fields, " = ?"), collapse = ", ")
    update_query <- paste("UPDATE vehicles SET", set_clause, "WHERE id = ?")
    
    values <- c(unlist(body), id)
    
    safe_execute(update_query, values)
    
    list(message = "Vehicle updated successfully")
    
  }, error = function(e) {
    list(error = e$message)
  })
}

#* Delete vehicle
#* @delete /api/vehicles/<id:int>
function(id) {
  tryCatch({
    result <- safe_execute("DELETE FROM vehicles WHERE id = ?", list(id))
    
    if(result == 0) {
      list(error = "Vehicle not found")
    } else {
      list(message = "Vehicle deleted successfully")
    }
    
  }, error = function(e) {
    list(error = e$message)
  })
}

#* API documentation
#* @get /api/docs
function() {
  list(
    title = "Vehicle Licensing API",
    version = "1.0.0",
    description = "REST API for vehicle licensing database built with R",
    endpoints = list(
      "GET /api/vehicles" = "Get all vehicles with optional filtering",
      "GET /api/vehicles/{id}" = "Get specific vehicle by ID",
      "GET /api/vehicles/plate/{plate}" = "Get vehicle by plate number", 
      "GET /api/operators" = "Get all operators with vehicle counts",
      "GET /api/stats" = "Get database statistics",
      "GET /api/routes" = "Get all transport routes",
      "GET /api/research/vehicles" = "Get vehicles data for researchers (limited columns, no personal info)",
      "POST /api/vehicles" = "Add new vehicle",
      "PUT /api/vehicles/{id}" = "Update vehicle", 
      "DELETE /api/vehicles/{id}" = "Delete vehicle",
      "GET /health" = "Health check"
    ),
    examples = list(
      "Filter motorcycles" = "/api/vehicles?vehicle_type=Motorcycle",
      "Filter electric vehicles" = "/api/vehicles?fuel_type=Electric",
      "Filter by year range" = "/api/vehicles?year_from=2020&year_to=2025",
      "Search by operator" = "/api/vehicles?operator=CITY%20EXPRESS",
      "Pagination" = "/api/vehicles?limit=10&offset=20"
    ),
    research_endpoint = list(
      description = "Special endpoint for researchers and external users",
      endpoint = "/api/research/vehicles",
      columns_included = c("id", "license_title", "make", "vehicle_type", "manufacture_year", 
                          "seating_capacity", "tonnage", "fuel_type", "route", "record_hash"),
      columns_excluded = c("operator_name", "plate_number", "created_at", "updated_at"),
      privacy_note = "Personal operator information excluded for privacy protection",
      examples = list(
        "Get research data" = "/api/research/vehicles?limit=1000",
        "Filter electric motorcycles" = "/api/research/vehicles?vehicle_type=Motorcycle&fuel_type=Electric",
        "Modern vehicles only" = "/api/research/vehicles?year_from=2020&limit=5000",
        "Toyota vehicles" = "/api/research/vehicles?make=TOYOTA&limit=500"
      ),
      limits = list(
        default_limit = 1000,
        maximum_limit = 10000,
        note = "Use pagination for large datasets"
      )
    )
  )
}

# Helper function for null coalescing
`%||%` <- function(x, y) if(is.null(x) || length(x) == 0 || is.na(x)) y else x