# Use official R base image
FROM r-base:4.3.0

# Install system dependencies
RUN apt-get update && apt-get install -y \
    libmysqlclient-dev \
    libssl-dev \
    libcurl4-openssl-dev \
    && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /app

# Copy R files
COPY *.R ./
COPY *.r ./
COPY .env* ./

# Install R packages
RUN Rscript -e "install.packages(c('plumber', 'DBI', 'RMySQL', 'dplyr', 'jsonlite', 'httr'), repos='https://cran.rstudio.com/')"

# Expose port
EXPOSE 8000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:8000/health || exit 1

# Run the API server
CMD ["Rscript", "start_server.r"]