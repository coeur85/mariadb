#!/bin/bash

# Simple Docker test runner
# Starts MariaDB, runs all performance tests, and cleans up

DB_NAME=${1:-performance_test}

echo "=========================================="
echo "  MariaDB Performance Test Docker Runner"
echo "=========================================="
echo "Database name: $DB_NAME"
echo ""

# Start MariaDB in background
echo "Starting MariaDB server..."
docker-compose up -d mariadb

# Wait a bit for MariaDB to be ready
echo "Waiting for MariaDB to initialize..."
sleep 15

# Run the performance tests (will exit automatically when done)
echo "Running performance tests..."
DB_NAME=$DB_NAME docker-compose up performance_tester

# Check the exit code
exit_code=$?

echo ""
echo "=========================================="
if [ $exit_code -eq 0 ]; then
    echo "✅ Performance tests completed successfully!"
else
    echo "❌ Performance tests failed with exit code: $exit_code"
fi
echo "=========================================="

# Clean up
echo "Cleaning up containers..."
docker-compose down

echo "Done!"
exit $exit_code