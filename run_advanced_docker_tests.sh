#!/bin/bash

# Advanced Docker Performance Test Runner
# Supports different test types and database names

show_usage() {
    echo "Usage: $0 [DATABASE_NAME] [TEST_TYPE]"
    echo ""
    echo "DATABASE_NAME: Name of the database to test (default: performance_test)"
    echo "TEST_TYPE:     Type of test to run (default: all)"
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
    echo "  $0                           # Run all tests with default database"
    echo "  $0 my_test_db               # Run all tests with custom database"
    echo "  $0 my_test_db insert        # Run only insert test"
    echo "  $0 benchmark_db all         # Run all tests with benchmark_db"
    echo ""
}

# Parse arguments
DB_NAME=${1:-performance_test}
TEST_TYPE=${2:-all}

if [ "$DB_NAME" = "--help" ] || [ "$DB_NAME" = "-h" ]; then
    show_usage
    exit 0
fi

echo "=========================================="
echo "  MariaDB Performance Test Docker Runner"
echo "=========================================="
echo "Database name: $DB_NAME"
echo "Test type: $TEST_TYPE"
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

# Start MariaDB in background
echo "🚀 Starting MariaDB server..."
docker-compose up -d mariadb

# Wait for MariaDB to be ready
echo "⏳ Waiting for MariaDB to initialize..."
max_wait=60
wait_time=0
while [ $wait_time -lt $max_wait ]; do
    if docker-compose exec -T mariadb mysql -u root -p123 -e "SELECT 1;" &>/dev/null; then
        echo "✅ MariaDB is ready!"
        break
    fi
    sleep 2
    wait_time=$((wait_time + 2))
    echo "   ... still waiting ($wait_time/${max_wait}s)"
done

if [ $wait_time -ge $max_wait ]; then
    echo "❌ MariaDB failed to start within $max_wait seconds"
    docker-compose logs mariadb
    docker-compose down
    exit 1
fi

echo ""

# Run the appropriate test
case $TEST_TYPE in
    all)
        echo "🏃 Running complete performance test suite..."
        DB_NAME=$DB_NAME docker-compose run --rm performance_tester ./auto_run_tests.sh
        ;;
    setup)
        echo "🔧 Setting up database..."
        DB_NAME=$DB_NAME docker-compose run --rm performance_tester ./setup_database.sh
        ;;
    insert)
        echo "📝 Running INSERT performance test..."
        DB_NAME=$DB_NAME docker-compose run --rm performance_tester bash -c "./setup_database.sh && ./insert_test.sh"
        ;;
    select)
        echo "🔍 Running SELECT performance test..."
        DB_NAME=$DB_NAME docker-compose run --rm performance_tester ./select_test.sh
        ;;
    update)
        echo "✏️  Running UPDATE performance test..."
        DB_NAME=$DB_NAME docker-compose run --rm performance_tester ./update_test.sh
        ;;
    delete)
        echo "🗑️  Running DELETE performance test..."
        DB_NAME=$DB_NAME docker-compose run --rm performance_tester ./delete_test.sh
        ;;
    custom)
        echo "🎛️  Starting interactive session..."
        DB_NAME=$DB_NAME docker-compose run --rm -it performance_tester bash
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

# Clean up
echo ""
echo "🧹 Cleaning up containers..."
docker-compose down

echo "✨ Done!"
exit $exit_code