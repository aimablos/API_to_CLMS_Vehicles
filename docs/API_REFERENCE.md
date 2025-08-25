# API Reference

Complete reference documentation for the Vehicle Licensing API.

## Base URL

```
http://localhost:8000
```

## Authentication

Currently, no authentication is required. For production use, implement proper authentication.

## Content Type

All POST/PUT requests should use:
```
Content-Type: application/json
```

## Response Format

All responses are in JSON format:

### Success Response
```json
{
  "data": [...],
  "message": "Success message"
}
```

### Error Response
```json
{
  "error": "Error description"
}
```

### Paginated Response
```json
{
  "data": [...],
  "pagination": {
    "total": 100,
    "limit": 50,
    "offset": 0,
    "pages": 2
  }
}
```

## Endpoints

### Health Check

#### GET /health

Check API server health status.

**Response:**
```json
{
  "status": "healthy",
  "timestamp": "2024-01-01T12:00:00Z"
}
```

**Error Response:**
```json
{
  "status": "unhealthy",
  "error": "Database connection failed"
}
```

---

### Vehicle Management

#### GET /api/vehicles

Retrieve all vehicles with optional filtering.

**Query Parameters:**

| Parameter | Type | Description | Example |
|-----------|------|-------------|---------|
| `limit` | integer | Number of results (default: 50) | `?limit=10` |
| `offset` | integer | Skip number of results (default: 0) | `?offset=20` |
| `license_type` | string | Filter by license type | `?license_type=Commercial` |
| `make` | string | Filter by vehicle make | `?make=TOYOTA` |
| `vehicle_type` | string | Filter by vehicle type | `?vehicle_type=Bus` |
| `fuel_type` | string | Filter by fuel type | `?fuel_type=Electric` |
| `year_from` | integer | Minimum manufacture year | `?year_from=2020` |
| `year_to` | integer | Maximum manufacture year | `?year_to=2023` |
| `operator` | string | Filter by operator name | `?operator=City%20Express` |
| `plate` | string | Search by plate number | `?plate=ABC` |

**Example Request:**
```bash
GET /api/vehicles?vehicle_type=Bus&fuel_type=Electric&limit=10
```

**Response:**
```json
{
  "data": [
    {
      "id": 1,
      "license_title": "Commercial License",
      "operator_name": "City Express Ltd",
      "plate_number": "ABC123",
      "make": "TOYOTA",
      "vehicle_type": "Bus",
      "manufacture_year": 2022,
      "seating_capacity": 50,
      "tonnage": 12.5,
      "fuel_type": "Electric",
      "route": "City Center - Airport"
    }
  ],
  "pagination": {
    "total": 1,
    "limit": 10,
    "offset": 0,
    "pages": 1
  }
}
```

### cURL Examples

```bash
# Get all electric vehicles
curl "http://localhost:8000/api/vehicles?fuel_type=Electric"

# Create a new vehicle
curl -X POST http://localhost:8000/api/vehicles \
  -H "Content-Type: application/json" \
  -d '{
    "license_title": "Commercial License",
    "operator_name": "Green Transport Co",
    "plate_number": "ECO456",
    "make": "TESLA",
    "vehicle_type": "Bus",
    "manufacture_year": 2023,
    "seating_capacity": 40,
    "fuel_type": "Electric",
    "route": "University - Shopping Mall"
  }'
```