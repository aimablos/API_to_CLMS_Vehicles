# Vehicle Licensing API

A robust R-based REST API server for vehicle licensing management built with the Plumber framework. This API provides comprehensive CRUD operations for vehicle data with MySQL database integration and systemd service support.

## 🚀 Features

- **RESTful API** - Complete CRUD operations for vehicle licensing
- **MySQL Integration** - Secure database operations with prepared statements
- **System Service** - Automatic startup with systemd service configuration
- **Filtering & Search** - Advanced vehicle filtering and search capabilities
- **Statistics** - Database statistics and analytics endpoints
- **Documentation** - Built-in Swagger/OpenAPI documentation
- **Health Monitoring** - Health check endpoint for monitoring
- **Containerized** - Docker support for easy deployment
- **CI/CD Ready** - GitHub Actions workflows included

## 📋 Table of Contents

- [Installation](#installation)
- [Configuration](#configuration)
- [Usage](#usage)
- [API Endpoints](#api-endpoints)
- [Database Schema](#database-schema)
- [Development](#development)
- [Deployment](#deployment)
- [Contributing](#contributing)

## 🛠 Installation

### Prerequisites

- R (>= 4.0.0)
- MySQL Server
- Git

### Local Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/aimablos/API_to_CLMS_Vehicles.git
   cd API_to_CLMS_Vehicles
   ```

2. **Initialize R dependencies**
   ```bash
   Rscript init.R
   ```

3. **Configure database**
   - Create a `.env` file with your database credentials:
   ```env
   DB_HOST=localhost
   DB_USER=your_username
   DB_NAME=vehicle_licensing
   DB_PORT=3306
   DB_PASSWORD=your_password
   ```

4. **Start the server**
   ```bash
   Rscript start_server.r
   ```

### System Service Installation

1. **Install as systemd service**
   ```bash
   sudo cp vehicle-api.service /etc/systemd/system/
   sudo systemctl daemon-reload
   sudo systemctl enable vehicle-api.service
   sudo systemctl start vehicle-api.service
   ```

2. **Check service status**
   ```bash
   sudo systemctl status vehicle-api.service
   ```

## ⚙️ Configuration

### Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `DB_HOST` | MySQL host address | localhost |
| `DB_USER` | Database username | - |
| `DB_NAME` | Database name | - |
| `DB_PORT` | Database port | 3306 |
| `DB_PASSWORD` | Database password | - |

### Database Setup

```sql
CREATE DATABASE vehicle_licensing;
USE vehicle_licensing;

CREATE TABLE vehicles (
    id INT AUTO_INCREMENT PRIMARY KEY,
    license_title VARCHAR(255),
    operator_name VARCHAR(255),
    plate_number VARCHAR(50) UNIQUE,
    make VARCHAR(100),
    vehicle_type VARCHAR(50),
    manufacture_year INT,
    seating_capacity INT,
    tonnage DECIMAL(10,2),
    fuel_type VARCHAR(30),
    route VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);
```

## 🚀 Usage

### Starting the Server

```bash
# Development mode
Rscript start_server.r

# System service
sudo systemctl start vehicle-api.service
```

The API will be available at:
- **API Server**: http://localhost:8000
- **Documentation**: http://localhost:8000/__docs__/

### Basic API Usage

```bash
# Health check
curl http://localhost:8000/health

# Get all vehicles
curl http://localhost:8000/api/vehicles

# Get vehicle by ID
curl http://localhost:8000/api/vehicles/1

# Search by plate number
curl http://localhost:8000/api/vehicles/plate/ABC123
```

## 📚 API Endpoints

### Core Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| `GET` | `/health` | Health check |
| `GET` | `/api/docs` | API documentation |

### Vehicle Management

| Method | Endpoint | Description | Parameters |
|--------|----------|-------------|------------|
| `GET` | `/api/vehicles` | List all vehicles | `limit`, `offset`, filters |
| `GET` | `/api/vehicles/{id}` | Get vehicle by ID | - |
| `GET` | `/api/vehicles/plate/{plate}` | Get vehicle by plate | - |
| `POST` | `/api/vehicles` | Create new vehicle | JSON body |
| `PUT` | `/api/vehicles/{id}` | Update vehicle | JSON body |
| `DELETE` | `/api/vehicles/{id}` | Delete vehicle | - |

### Analytics & Data

| Method | Endpoint | Description |
|--------|----------|-------------|
| `GET` | `/api/operators` | List all operators with stats |
| `GET` | `/api/stats` | Database statistics |
| `GET` | `/api/routes` | Transport routes |
| `GET` | `/api/research/vehicles` | Research data (limited fields) |

### Filtering Parameters

```bash
# Filter examples
/api/vehicles?vehicle_type=Motorcycle
/api/vehicles?fuel_type=Electric
/api/vehicles?year_from=2020&year_to=2023
/api/vehicles?make=TOYOTA
/api/vehicles?operator=CITY%20EXPRESS
/api/vehicles?limit=10&offset=20
```

### Request/Response Examples

#### Create Vehicle
```bash
curl -X POST http://localhost:8000/api/vehicles \
  -H "Content-Type: application/json" \
  -d '{
    "license_title": "Commercial License",
    "operator_name": "City Express Ltd",
    "plate_number": "ABC123",
    "make": "TOYOTA",
    "vehicle_type": "Bus",
    "manufacture_year": 2022,
    "seating_capacity": 50,
    "fuel_type": "Diesel",
    "route": "City Center - Airport"
  }'
```

#### Response
```json
{
  "message": "Vehicle added successfully"
}
```

## 🗄️ Database Schema

### Vehicles Table

| Column | Type | Description |
|--------|------|-------------|
| `id` | INT PRIMARY KEY | Unique vehicle identifier |
| `license_title` | VARCHAR(255) | License type/title |
| `operator_name` | VARCHAR(255) | Operator company name |
| `plate_number` | VARCHAR(50) UNIQUE | Vehicle plate number |
| `make` | VARCHAR(100) | Vehicle manufacturer |
| `vehicle_type` | VARCHAR(50) | Type of vehicle |
| `manufacture_year` | INT | Year of manufacture |
| `seating_capacity` | INT | Number of seats |
| `tonnage` | DECIMAL(10,2) | Vehicle weight capacity |
| `fuel_type` | VARCHAR(30) | Fuel type |
| `route` | VARCHAR(255) | Operating route |
| `created_at` | TIMESTAMP | Record creation time |
| `updated_at` | TIMESTAMP | Last update time |

## 🔧 Development

### Running Locally

```bash
# Install dependencies
Rscript init.R

# Start development server
Rscript start_server.r
```

### Using Docker

```bash
# Build and run with Docker
docker build -t vehicle-api .
docker run -p 8000:8000 vehicle-api

# Or use Docker Compose (includes MySQL)
docker-compose up -d
```

### Testing

```bash
# Basic syntax check
Rscript -e "source('r_api_server.r')"

# Test endpoints manually
curl http://localhost:8000/health
```

## 🚀 Deployment

### Production Deployment

1. **Server Setup**
   ```bash
   # Install R and dependencies on production server
   sudo apt-get update
   sudo apt-get install r-base libmysqlclient-dev
   
   # Clone and configure
   git clone https://github.com/aimablos/API_to_CLMS_Vehicles.git
   cd API_to_CLMS_Vehicles
   Rscript init.R
   ```

2. **System Service**
   ```bash
   sudo cp vehicle-api.service /etc/systemd/system/
   sudo systemctl enable vehicle-api.service
   sudo systemctl start vehicle-api.service
   ```

3. **Nginx Proxy** (Optional)
   ```nginx
   server {
       listen 80;
       server_name your-domain.com;
       
       location / {
           proxy_pass http://localhost:8000;
           proxy_set_header Host $host;
           proxy_set_header X-Real-IP $remote_addr;
       }
   }
   ```

### Docker Deployment

```bash
# Production with Docker Compose
docker-compose -f docker-compose.prod.yml up -d
```

## 📊 Monitoring

### Health Checks

```bash
# API Health
curl http://localhost:8000/health

# Service Status
sudo systemctl status vehicle-api.service

# Service Logs
sudo journalctl -u vehicle-api.service -f
```

### Performance Monitoring

- Monitor response times through the `/api/stats` endpoint
- Use system monitoring tools for resource usage
- Set up log rotation for production environments

## 🔒 Security

- **Database Security**: Uses prepared statements to prevent SQL injection
- **Input Validation**: Server-side validation for all inputs
- **CORS**: Configured for production environments
- **Environment Variables**: Sensitive data stored in `.env` files

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📝 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Support

- **Issues**: [GitHub Issues](https://github.com/aimablos/API_to_CLMS_Vehicles/issues)
- **Documentation**: Built-in Swagger docs at `/api/docs`
- **Wiki**: [Project Wiki](https://github.com/aimablos/API_to_CLMS_Vehicles/wiki)

## 🏗️ Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Client Apps   │────│   Plumber API   │────│   MySQL DB      │
│                 │    │   (R Server)    │    │                 │
└─────────────────┘    └─────────────────┘    └─────────────────┘
                              │
                       ┌─────────────────┐
                       │   Systemd       │
                       │   Service       │
                       └─────────────────┘
```

---

**Built with ❤️ using R and Plumber Framework**