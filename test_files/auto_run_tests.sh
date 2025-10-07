#!/bin/bash

# Auto-run startup script for Docker container
# Runs all performance tests and exits

echo "=========================================="
echo "  MariaDB Performance Test Auto-Runner"
echo "=========================================="
echo "Database: ${DB_NAME}"
echo "Host: ${DB_HOST}:${DB_PORT}"
echo "User: ${DB_USER}"
echo "Starting automated test suite..."
echo "=========================================="
echo ""

# Wait for database to be ready
echo "Waiting for MariaDB to be ready..."
max_attempts=30
attempt=1

while [ $attempt -le $max_attempts ]; do
    if mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -e "SELECT 1;" &>/dev/null; then
        echo "✓ MariaDB is ready!"
        break
    else
        echo "Attempt $attempt/$max_attempts: MariaDB not ready, waiting 5 seconds..."
        sleep 5
        attempt=$((attempt + 1))
    fi
done

if [ $attempt -gt $max_attempts ]; then
    echo "✗ Failed to connect to MariaDB after $max_attempts attempts"
    echo "Connection details:"
    echo "  Host: $DB_HOST"
    echo "  Port: $DB_PORT"
    echo "  User: $DB_USER"
    echo "  Database: $DB_NAME"
    exit 1
fi

echo ""
echo "Starting complete performance test suite..."
echo "=========================================="

# Record start time
start_time=$(date +%s)

# Run all tests
./run_performance_tests.sh all

# Record end time and calculate duration
end_time=$(date +%s)
total_duration=$((end_time - start_time))
hours=$((total_duration / 3600))
minutes=$(((total_duration % 3600) / 60))
seconds=$((total_duration % 60))

echo ""
echo "=========================================="
echo "  Performance Test Suite Completed!"
echo "=========================================="
echo "Database tested: ${DB_NAME}"
echo "Total duration: ${hours}h ${minutes}m ${seconds}s"
echo "Container will now exit."
echo "=========================================="

# Exit successfully
exit 0