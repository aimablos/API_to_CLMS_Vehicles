# Claude Instructions for Vehicle Licensing API

## Project Overview
This is an R-based REST API server for vehicle licensing management built with Plumber framework. The API connects to a MySQL database and provides endpoints for CRUD operations on vehicle data.

## Key Files
- `r_api_server.r` - Main API server with all endpoints
- `init.R` - Initialization script for R dependencies
- `API_to_CLMS_Vehicles.Rproj` - RStudio project file

## Database Configuration
The API uses MySQL database with configuration loaded from `.Renviron` environment variables:
- DB_HOST
- DB_USER
- DB_NAME  
- DB_PORT
- DB_PASSWORD

## API Endpoints
- `GET /health` - Health check
- `GET /api/vehicles` - Get all vehicles (with filtering)
- `GET /api/vehicles/{id}` - Get vehicle by ID
- `GET /api/vehicles/plate/{plate}` - Get vehicle by plate number
- `GET /api/operators` - Get all operators
- `GET /api/stats` - Database statistics
- `GET /api/routes` - Transport routes
- `POST /api/vehicles` - Add new vehicle
- `PUT /api/vehicles/{id}` - Update vehicle
- `DELETE /api/vehicles/{id}` - Delete vehicle
- `GET /api/docs` - API documentation

## Development Commands
- Initialize project: `Rscript init.R`
- Start server: `Rscript r_api_server.r` or use RStudio
- Test endpoints: Use browser or curl for GET requests

## Database Schema
The `vehicles` table contains:
- id, license_title, operator_name, plate_number
- make, vehicle_type, manufacture_year
- seating_capacity, tonnage, fuel_type, route

## Security Notes
- CORS is enabled for all origins (*)
- No authentication implemented
- Database credentials are hardcoded (should use environment variables)

## Common Tasks
1. To add new endpoints: Add functions with Plumber annotations in `r_api_server.r`
2. To modify database queries: Update the safe_query() calls
3. To add validation: Modify the request parsing logic
4. To change database config: Update DB_CONFIG list
