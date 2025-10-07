#!/bin/bash

# MariaDB Performance Test Quick Start
# Sets up everything needed to run the Docker tests

echo "=========================================="
echo "  MariaDB Performance Test Quick Start"
echo "=========================================="
echo ""

# Check if Docker is running
if ! docker info &>/dev/null; then
    echo "❌ Docker is not running or not accessible"
    echo "Please start Docker and try again"
    exit 1
fi

echo "✅ Docker is running"

# Build the performance test image
echo "🔨 Building performance test image..."
if docker build -t mariadb-performance-tester . &>/dev/null; then
    echo "✅ Performance test image built successfully"
else
    echo "❌ Failed to build performance test image"
    exit 1
fi

# Check if MariaDB server is running
if docker ps --format "table {{.Names}}" | grep -q "mariadb-server"; then
    echo "✅ MariaDB server is already running"
else
    echo "🚀 Starting MariaDB server..."
    docker run -d --name mariadb-server \
        -e MYSQL_ROOT_PASSWORD=123 \
        -p 3306:3306 \
        mariadb:10.6 \
        --innodb-buffer-pool-size=1G \
        --innodb-log-file-size=256M \
        --innodb-flush-log-at-trx-commit=2 \
        --sync-binlog=0 \
        --max-connections=200 \
        --query-cache-size=128M \
        --query-cache-type=1 &>/dev/null
    
    if [ $? -eq 0 ]; then
        echo "✅ MariaDB server started successfully"
        echo "⏳ Waiting for MariaDB to initialize..."
        sleep 10
    else
        echo "❌ Failed to start MariaDB server"
        exit 1
    fi
fi

echo ""
echo "=========================================="
echo "  Setup Complete! Ready to run tests"
echo "=========================================="
echo ""
echo "Available commands:"
echo ""
echo "1. Simple test runner:"
echo "   ./run_docker_tests.sh [database_name] [host] [password]"
echo ""
echo "2. Advanced test runner:"
echo "   ./run_advanced_docker_tests.sh [database] [test_type] [host] [password]"
echo ""
echo "3. Examples:"
echo "   ./run_docker_tests.sh                    # Default settings"
echo "   ./run_docker_tests.sh my_test_db         # Custom database"
echo "   ./run_advanced_docker_tests.sh test insert  # Only INSERT test"
echo "   ./run_advanced_docker_tests.sh test all     # All tests"
echo ""
echo "4. Manual Docker command:"
echo "   docker run --rm --add-host host.docker.internal:host-gateway \\"
echo "     -e DB_NAME=test_db mariadb-performance-tester"
echo ""
echo "=========================================="