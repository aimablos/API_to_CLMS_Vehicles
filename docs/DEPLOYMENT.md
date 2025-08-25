# Deployment Guide

Complete guide for deploying the Vehicle Licensing API in different environments.

## Table of Contents

- [Development Setup](#development-setup)
- [Production Deployment](#production-deployment)
- [Docker Deployment](#docker-deployment)
- [System Service Setup](#system-service-setup)
- [Database Setup](#database-setup)
- [Monitoring & Maintenance](#monitoring--maintenance)

## Development Setup

### Prerequisites

- R (>= 4.0.0)
- MySQL Server (>= 8.0)
- Git

### Quick Start

```bash
# Clone repository
git clone https://github.com/aimablos/API_to_CLMS_Vehicles.git
cd API_to_CLMS_Vehicles

# Install R dependencies
Rscript init.R

# Configure database
cp .env.example .env
# Edit .env with your database credentials

# Start development server
Rscript start_server.r
```

## Production Deployment

### Server Requirements

- **OS**: Ubuntu 20.04+ or CentOS 8+
- **RAM**: 2GB minimum, 4GB recommended
- **CPU**: 2 cores minimum
- **Storage**: 10GB minimum
- **Network**: HTTP/HTTPS access

### Production Installation

1. **System Preparation**
   ```bash
   # Update system
   sudo apt-get update && sudo apt-get upgrade -y
   
   # Install R and dependencies
   sudo apt-get install -y r-base libmysqlclient-dev libssl-dev libcurl4-openssl-dev
   
   # Install MySQL
   sudo apt-get install -y mysql-server
   ```

2. **Application Setup**
   ```bash
   # Create application user
   sudo useradd -m -s /bin/bash vehicleapi
   sudo su - vehicleapi
   
   # Clone and setup
   git clone https://github.com/aimablos/API_to_CLMS_Vehicles.git
   cd API_to_CLMS_Vehicles
   Rscript init.R
   ```

3. **Database Configuration**
   ```bash
   # Create database
   mysql -u root -p
   CREATE DATABASE vehicle_licensing;
   CREATE USER 'api_user'@'localhost' IDENTIFIED BY 'secure_password';
   GRANT ALL PRIVILEGES ON vehicle_licensing.* TO 'api_user'@'localhost';
   FLUSH PRIVILEGES;
   ```

4. **Environment Configuration**
   ```bash
   # Create production .env file
   cat > .env << EOF
   DB_HOST=localhost
   DB_USER=api_user
   DB_NAME=vehicle_licensing
   DB_PORT=3306
   DB_PASSWORD=secure_password
   EOF
   
   # Secure the file
   chmod 600 .env
   ```

5. **System Service Setup**
   ```bash
   # Install service file
   sudo cp vehicle-api.service /etc/systemd/system/
   sudo systemctl daemon-reload
   sudo systemctl enable vehicle-api.service
   sudo systemctl start vehicle-api.service
   ```

## Docker Deployment

### Single Container

```bash
# Build image
docker build -t vehicle-licensing-api:latest .

# Run container
docker run -d \
  --name vehicle-api \
  -p 8000:8000 \
  -e DB_HOST=your_db_host \
  -e DB_USER=your_db_user \
  -e DB_PASSWORD=your_password \
  -e DB_NAME=vehicle_licensing \
  vehicle-licensing-api:latest
```

### Docker Compose (Recommended)

```bash
# Start all services
docker-compose up -d

# View logs
docker-compose logs -f

# Stop services
docker-compose down
```

**Production Docker Compose:**
```yaml
version: '3.8'

services:
  api:
    build: .
    restart: unless-stopped
    ports:
      - "8000:8000"
    environment:
      - DB_HOST=mysql
      - DB_USER=api_user
      - DB_PASSWORD=${DB_PASSWORD}
      - DB_NAME=vehicle_licensing
      - DB_PORT=3306
    depends_on:
      mysql:
        condition: service_healthy
    networks:
      - vehicle_network

  mysql:
    image: mysql:8.0
    restart: unless-stopped
    environment:
      - MYSQL_ROOT_PASSWORD=${MYSQL_ROOT_PASSWORD}
      - MYSQL_DATABASE=vehicle_licensing
      - MYSQL_USER=api_user
      - MYSQL_PASSWORD=${DB_PASSWORD}
    volumes:
      - mysql_data:/var/lib/mysql
      - ./backups:/backups
    networks:
      - vehicle_network
    healthcheck:
      test: ["CMD", "mysqladmin", "ping", "-h", "localhost"]
      timeout: 20s
      retries: 10

  nginx:
    image: nginx:alpine
    restart: unless-stopped
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx.conf:/etc/nginx/nginx.conf
      - ./ssl:/etc/nginx/ssl
    depends_on:
      - api
    networks:
      - vehicle_network

volumes:
  mysql_data:

networks:
  vehicle_network:
    driver: bridge
```

## System Service Setup

### Systemd Service Configuration

The `vehicle-api.service` file:

```ini
[Unit]
Description=Vehicle Licensing API Server
After=network.target mysql.service
Wants=mysql.service

[Service]
Type=simple
User=vehicleapi
Group=vehicleapi
WorkingDirectory=/home/vehicleapi/API_to_CLMS_Vehicles
ExecStart=/usr/bin/Rscript start_server.r
Restart=always
RestartSec=10
Environment=HOME=/home/vehicleapi
Environment=PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
Environment=R_LIBS_USER=/home/vehicleapi/R/x86_64-pc-linux-gnu-library/4.0
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
```

### Service Management

```bash
# Start service
sudo systemctl start vehicle-api.service

# Stop service
sudo systemctl stop vehicle-api.service

# Restart service
sudo systemctl restart vehicle-api.service

# Check status
sudo systemctl status vehicle-api.service

# View logs
sudo journalctl -u vehicle-api.service -f

# Enable auto-start
sudo systemctl enable vehicle-api.service
```

## Database Setup

### MySQL Configuration

1. **Create Database Schema**
   ```sql
   CREATE DATABASE vehicle_licensing CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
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
       record_hash VARCHAR(64),
       created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
       updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
       INDEX idx_plate_number (plate_number),
       INDEX idx_vehicle_type (vehicle_type),
       INDEX idx_make (make),
       INDEX idx_operator (operator_name),
       INDEX idx_fuel_type (fuel_type)
   );
   ```

2. **Database Security**
   ```sql
   # Create dedicated API user
   CREATE USER 'api_user'@'localhost' IDENTIFIED BY 'strong_password_here';
   GRANT SELECT, INSERT, UPDATE, DELETE ON vehicle_licensing.* TO 'api_user'@'localhost';
   FLUSH PRIVILEGES;
   
   # Remove test database and anonymous users
   DROP DATABASE IF EXISTS test;
   DELETE FROM mysql.user WHERE User='';
   FLUSH PRIVILEGES;
   ```

3. **Database Backup**
   ```bash
   # Create backup script
   cat > /home/vehicleapi/backup_db.sh << 'EOF'
   #!/bin/bash
   DATE=$(date +%Y%m%d_%H%M%S)
   mysqldump -u api_user -p vehicle_licensing > /home/vehicleapi/backups/vehicle_licensing_$DATE.sql
   # Keep only last 7 backups
   find /home/vehicleapi/backups -name "*.sql" -mtime +7 -delete
   EOF
   
   chmod +x /home/vehicleapi/backup_db.sh
   
   # Add to crontab (daily backup at 2 AM)
   echo "0 2 * * * /home/vehicleapi/backup_db.sh" | crontab -
   ```

## Load Balancer Configuration

### Nginx Configuration

```nginx
upstream vehicle_api {
    server localhost:8000;
    # Add more servers for load balancing
    # server localhost:8001;
    # server localhost:8002;
}

server {
    listen 80;
    server_name your-domain.com;
    
    # Redirect HTTP to HTTPS
    return 301 https://$server_name$request_uri;
}

server {
    listen 443 ssl http2;
    server_name your-domain.com;
    
    # SSL configuration
    ssl_certificate /etc/nginx/ssl/cert.pem;
    ssl_certificate_key /etc/nginx/ssl/key.pem;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    
    # Security headers
    add_header X-Frame-Options DENY;
    add_header X-Content-Type-Options nosniff;
    add_header X-XSS-Protection "1; mode=block";
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
    
    location / {
        proxy_pass http://vehicle_api;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        
        # Timeouts
        proxy_connect_timeout 60s;
        proxy_send_timeout 60s;
        proxy_read_timeout 60s;
        
        # Buffer settings
        proxy_buffering on;
        proxy_buffer_size 128k;
        proxy_buffers 4 256k;
        proxy_busy_buffers_size 256k;
    }
    
    # Health check endpoint
    location /health {
        access_log off;
        proxy_pass http://vehicle_api;
    }
    
    # Static files (if any)
    location /static {
        alias /home/vehicleapi/API_to_CLMS_Vehicles/static;
        expires 30d;
        add_header Cache-Control "public, immutable";
    }
}
```

## Monitoring & Maintenance

### Health Monitoring

1. **API Health Check**
   ```bash
   # Create monitoring script
   cat > /home/vehicleapi/check_health.sh << 'EOF'
   #!/bin/bash
   
   ENDPOINT="http://localhost:8000/health"
   RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" $ENDPOINT)
   
   if [ $RESPONSE -eq 200 ]; then
       echo "$(date): API is healthy"
   else
       echo "$(date): API is unhealthy (HTTP $RESPONSE)"
       # Send alert or restart service
       sudo systemctl restart vehicle-api.service
   fi
   EOF
   
   chmod +x /home/vehicleapi/check_health.sh
   
   # Run every 5 minutes
   echo "*/5 * * * * /home/vehicleapi/check_health.sh >> /home/vehicleapi/health.log" | crontab -
   ```

2. **Log Rotation**
   ```bash
   # Configure logrotate
   sudo cat > /etc/logrotate.d/vehicle-api << 'EOF'
   /home/vehicleapi/*.log {
       daily
       missingok
       rotate 14
       compress
       delaycompress
       notifempty
       postrotate
           systemctl reload vehicle-api.service > /dev/null 2>&1 || true
       endscript
   }
   EOF
   ```

3. **System Monitoring**
   ```bash
   # Install monitoring tools
   sudo apt-get install htop iotop nethogs
   
   # Monitor system resources
   htop
   
   # Monitor API process
   ps aux | grep Rscript
   
   # Monitor network connections
   netstat -tulpn | grep :8000
   ```

### Performance Tuning

1. **R Configuration**
   ```r
   # Add to ~/.Rprofile
   options(repos = c(CRAN = "https://cloud.r-project.org/"))
   options(timeout = 300)
   options(scipen = 999)
   
   # Memory management
   options(expressions = 5000)
   options(max.print = 1000)
   ```

2. **Database Optimization**
   ```sql
   -- Add indexes for better performance
   CREATE INDEX idx_created_at ON vehicles(created_at);
   CREATE INDEX idx_updated_at ON vehicles(updated_at);
   CREATE INDEX idx_year_type ON vehicles(manufacture_year, vehicle_type);
   
   -- Optimize MySQL configuration in /etc/mysql/mysql.conf.d/mysqld.cnf
   [mysqld]
   innodb_buffer_pool_size = 1G
   innodb_log_file_size = 256M
   max_connections = 200
   query_cache_type = 1
   query_cache_size = 64M
   ```

### Security Considerations

1. **Firewall Configuration**
   ```bash
   # Configure UFW
   sudo ufw default deny incoming
   sudo ufw default allow outgoing
   sudo ufw allow ssh
   sudo ufw allow 80/tcp
   sudo ufw allow 443/tcp
   sudo ufw enable
   ```

2. **Application Security**
   ```bash
   # Restrict file permissions
   chmod 600 .env
   chmod -R 755 /home/vehicleapi/API_to_CLMS_Vehicles
   
   # Regular security updates
   sudo apt-get update && sudo apt-get upgrade -y
   ```

### Backup Strategy

1. **Database Backups** (automated via cron)
2. **Application Code** (version controlled)
3. **Configuration Files** 
   ```bash
   # Backup critical configs
   tar -czf config_backup_$(date +%Y%m%d).tar.gz .env vehicle-api.service
   ```

### Troubleshooting

**Common Issues:**

1. **Service won't start**
   ```bash
   sudo journalctl -u vehicle-api.service -n 50
   ```

2. **Database connection issues**
   ```bash
   mysql -u api_user -p -e "SELECT 1;"
   ```

3. **Port already in use**
   ```bash
   lsof -i :8000
   ```

4. **R package issues**
   ```bash
   Rscript -e "sessionInfo()"
   ```

This deployment guide covers all major scenarios for getting your Vehicle Licensing API running in production environments.