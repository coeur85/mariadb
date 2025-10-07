#!/bin/bash

# Advanced Docker Performance Test Runner
# Supports diff# Check MariaDB connection with retry policy
echo "🔍 Checking MariaDB connection..."
max_attempts=10
attempt=1

while [ $attempt -le $max_attempts ]; do
    echo "Connection attempt $attempt/$max_attempts to $DB_HOST..."
    if docker run --rm --add-host host.docker.internal:host-gateway \
        -e DB_HOST="$DB_HOST" -e DB_USER=root -e DB_PASS="$DB_PASS" \
        mariadb-performance-tester \
        mysql -h"$DB_HOST" -P3306 -uroot -p"$DB_PASS" -e "SELECT 1;" 2>/dev/null; then
        echo "✅ MariaDB connection successful!"
        break
    else
        echo "✗ Failed to connect to MariaDB at $DB_HOST:3306"
        echo "  Error: Connection refused or authentication failed"
        echo "  User: root"
        echo "  Password: $DB_PASS"
        if [ $attempt -lt $max_attempts ]; then
            echo "  Retrying in 3 seconds..."
            sleep 3
        fi
        attempt=$((attempt + 1))
    fi
done

if [ $attempt -gt $max_attempts ]; then
    echo ""
    echo "❌ FINAL FAILURE: Cannot connect to MariaDB after $max_attempts attempts"
    echo "   Host: $DB_HOST"
    echo "   Please ensure:"
    echo "   1. MariaDB is running: docker ps | grep mariadb"
    echo "   2. Port 3306 is accessible"
    echo "   3. Password is correct: $DB_PASS"
    echo ""
    echo "   To start MariaDB server:"
    echo "   docker run -d --name mariadb-server -e MYSQL_ROOT_PASSWORD=$DB_PASS -p 3306:3306 mariadb:10.6"
    exit 1
fi

echo ""es and database names - Pure Docker (no docker-compose)

show_usage() {
    echo "Usage: $0 [DATABASE_NAME] [TEST_TYPE] [MARIADB_HOST] [MARIADB_PASSWORD]"
    echo ""
    echo "DATABASE_NAME:    Name of the database to test (default: performance_test)"
    echo "TEST_TYPE:        Type of test to run (default: all)"
    echo "MARIADB_HOST:     MariaDB server host (default: host.docker.internal)"
    echo "MARIADB_PASSWORD: MariaDB root password (default: 123)"
    echo ""
    echo "Test Types:"
    echo "  all     - Run complete test suite (setup, insert, select, update, delete)"
    echo "  setup   - Setup database only"
    echo "  insert  - Insert performance test"
    echo "  select  - Select performance test"
    echo "  update  - Update performance test"
    echo "  delete  - Delete performance test"
    echo "  custom  - Run custom command (interactive mode)"
    echo ""
    echo "Examples:"
    echo "  $0                                    # Run all tests with defaults"
    echo "  $0 my_test_db                        # Run all tests with custom database"
    echo "  $0 my_test_db insert                 # Run only insert test"
    echo "  $0 benchmark_db all 192.168.1.100   # Run all tests against remote MariaDB"
    echo "  $0 test_db all localhost mypassword  # Run with custom host and password"
    echo ""
    echo "Prerequisites:"
    echo "  - MariaDB server running and accessible"
    echo "  - Docker image built: docker build -t mariadb-performance-tester ."
    echo ""
}

# Parse arguments
DB_NAME=${1:-performance_test}
TEST_TYPE=${2:-all}
DB_HOST=${3:-host.docker.internal}
DB_PASS=${4:-123}

if [ "$DB_NAME" = "--help" ] || [ "$DB_NAME" = "-h" ]; then
    show_usage
    exit 0
fi

echo "=========================================="
echo "  MariaDB Performance Test Docker Runner"
echo "=========================================="
echo "Database name: $DB_NAME"
echo "Test type: $TEST_TYPE"
echo "MariaDB host: $DB_HOST"
echo "Timestamp: $(date)"
echo ""

# Validate test type
case $TEST_TYPE in
    all|setup|insert|select|update|delete|custom)
        ;;
    *)
        echo "❌ Invalid test type: $TEST_TYPE"
        echo ""
        show_usage
        exit 1
        ;;
esac

# Create results directory
mkdir -p ./test_results

# Check if MariaDB is accessible
echo "� Checking MariaDB connection..."
if ! docker run --rm --add-host host.docker.internal:host-gateway \
    -e DB_HOST="$DB_HOST" -e DB_USER=root -e DB_PASS="$DB_PASS" \
    mariadb-performance-tester \
    mysql -h"$DB_HOST" -P3306 -uroot -p"$DB_PASS" -e "SELECT 1;" &>/dev/null; then
    echo "❌ Cannot connect to MariaDB at $DB_HOST"
    echo "   Please ensure MariaDB is running and accessible"
    echo "   Try: docker run -d --name mariadb-server -e MYSQL_ROOT_PASSWORD=$DB_PASS -p 3306:3306 mariadb:10.6"
    exit 1
fi

echo "✅ MariaDB connection successful!"
echo ""

# Run the appropriate test
case $TEST_TYPE in
    all)
        echo "🏃 Running complete performance test suite..."
        docker run --rm --add-host host.docker.internal:host-gateway \
            -e DB_NAME="$DB_NAME" -e DB_HOST="$DB_HOST" -e DB_USER=root -e DB_PASS="$DB_PASS" \
            mariadb-performance-tester ./auto_run_tests.sh
        ;;
    setup)
        echo "🔧 Setting up database..."
        docker run --rm --add-host host.docker.internal:host-gateway \
            -e DB_NAME="$DB_NAME" -e DB_HOST="$DB_HOST" -e DB_USER=root -e DB_PASS="$DB_PASS" \
            mariadb-performance-tester ./setup_database.sh
        ;;
    insert)
        echo "📝 Running INSERT performance test..."
        docker run --rm --add-host host.docker.internal:host-gateway \
            -e DB_NAME="$DB_NAME" -e DB_HOST="$DB_HOST" -e DB_USER=root -e DB_PASS="$DB_PASS" \
            mariadb-performance-tester bash -c "./setup_database.sh && ./insert_test.sh"
        ;;
    select)
        echo "🔍 Running SELECT performance test..."
        docker run --rm --add-host host.docker.internal:host-gateway \
            -e DB_NAME="$DB_NAME" -e DB_HOST="$DB_HOST" -e DB_USER=root -e DB_PASS="$DB_PASS" \
            mariadb-performance-tester ./select_test.sh
        ;;
    update)
        echo "✏️  Running UPDATE performance test..."
        docker run --rm --add-host host.docker.internal:host-gateway \
            -e DB_NAME="$DB_NAME" -e DB_HOST="$DB_HOST" -e DB_USER=root -e DB_PASS="$DB_PASS" \
            mariadb-performance-tester ./update_test.sh
        ;;
    delete)
        echo "🗑️  Running DELETE performance test..."
        docker run --rm --add-host host.docker.internal:host-gateway \
            -e DB_NAME="$DB_NAME" -e DB_HOST="$DB_HOST" -e DB_USER=root -e DB_PASS="$DB_PASS" \
            mariadb-performance-tester ./delete_test.sh
        ;;
    custom)
        echo "🎛️  Starting interactive session..."
        docker run --rm -it --add-host host.docker.internal:host-gateway \
            -e DB_NAME="$DB_NAME" -e DB_HOST="$DB_HOST" -e DB_USER=root -e DB_PASS="$DB_PASS" \
            mariadb-performance-tester bash
        ;;
esac

# Check the exit code
exit_code=$?

echo ""
echo "=========================================="
if [ $exit_code -eq 0 ]; then
    echo "✅ Performance tests completed successfully!"
    echo "📊 Results saved to ./test_results/ (if configured)"
else
    echo "❌ Performance tests failed with exit code: $exit_code"
    echo "📋 Check the logs above for error details"
fi
echo "🕒 Completed at: $(date)"
echo "=========================================="

echo "✨ Done!"
exit $exit_code