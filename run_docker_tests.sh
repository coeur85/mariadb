#!/bin/bash#!/bin/bash



# Simple Docker Performance Test Runner# MariaDB Performance Testing Docker Runner

# Pure Docker - no docker-compose dependencies# Usage: ./run_docker_tests.sh [database_name] [test_type]



DB_NAME=${1:-performance_test}# Configuration

DB_HOST=${2:-host.docker.internal}DEFAULT_DB_NAME="performance_test"

DB_PASS=${3:-123}DB_NAME="${1:-$DEFAULT_DB_NAME}"

TEST_TYPE="${2:-all}"

echo "=========================================="

echo "  MariaDB Performance Test Runner"# Colors for output

echo "=========================================="RED='\033[0;31m'

echo "Database name: $DB_NAME"GREEN='\033[0;32m'

echo "MariaDB host: $DB_HOST"YELLOW='\033[1;33m'

echo ""BLUE='\033[0;34m'

NC='\033[0m' # No Color

# Check if image exists

if ! docker image inspect mariadb-performance-tester &>/dev/null; thenecho -e "${BLUE}================================================${NC}"

    echo "❌ Docker image 'mariadb-performance-tester' not found"echo -e "${BLUE}  MariaDB Performance Testing with Docker${NC}"

    echo "Please build it first: docker build -t mariadb-performance-tester ."echo -e "${BLUE}================================================${NC}"

    exit 1echo ""

fiecho -e "${YELLOW}Database Name: ${DB_NAME}${NC}"

echo -e "${YELLOW}Test Type: ${TEST_TYPE}${NC}"

# Check MariaDB connectionecho ""

echo "🔍 Checking MariaDB connection..."

if ! docker run --rm --add-host host.docker.internal:host-gateway \# Function to check if Docker is running

    -e DB_HOST="$DB_HOST" -e DB_USER=root -e DB_PASS="$DB_PASS" \check_docker() {

    mariadb-performance-tester \    if ! docker info >/dev/null 2>&1; then

    mysql -h"$DB_HOST" -P3306 -uroot -p"$DB_PASS" -e "SELECT 1;" &>/dev/null; then        echo -e "${RED}✗ Docker is not running. Please start Docker first.${NC}"

    echo "❌ Cannot connect to MariaDB at $DB_HOST"        exit 1

    echo ""    fi

    echo "To start a MariaDB server:"    echo -e "${GREEN}✓ Docker is running${NC}"

    echo "  docker run -d --name mariadb-server \\"}

    echo "    -e MYSQL_ROOT_PASSWORD=$DB_PASS \\"

    echo "    -p 3306:3306 mariadb:10.6"# Function to build the image

    echo ""build_image() {

    exit 1    echo -e "${YELLOW}Building MariaDB performance tester image...${NC}"

fi    if docker build -t mariadb-performance-tester .; then

        echo -e "${GREEN}✓ Image built successfully${NC}"

echo "✅ MariaDB connection successful!"    else

echo ""        echo -e "${RED}✗ Failed to build image${NC}"

        exit 1

# Run all performance tests    fi

echo "🚀 Starting performance tests..."}

start_time=$(date +%s)

# Function to start MariaDB if using docker-compose

docker run --rm --add-host host.docker.internal:host-gateway \start_mariadb() {

    -e DB_NAME="$DB_NAME" \    echo -e "${YELLOW}Starting MariaDB server...${NC}"

    -e DB_HOST="$DB_HOST" \    docker-compose up -d mariadb

    -e DB_USER=root \    

    -e DB_PASS="$DB_PASS" \    # Wait for MariaDB to be ready

    mariadb-performance-tester    echo -e "${YELLOW}Waiting for MariaDB to be ready...${NC}"

    for i in {1..30}; do

exit_code=$?        if docker-compose exec mariadb mysql -u root -p123 -e "SELECT 1;" >/dev/null 2>&1; then

end_time=$(date +%s)            echo -e "${GREEN}✓ MariaDB is ready${NC}"

duration=$((end_time - start_time))            return 0

        fi

echo ""        echo -ne "${YELLOW}Waiting... ${i}/30\r${NC}"

echo "=========================================="        sleep 2

if [ $exit_code -eq 0 ]; then    done

    echo "✅ Performance tests completed successfully!"    

else    echo -e "${RED}✗ MariaDB failed to start within 60 seconds${NC}"

    echo "❌ Performance tests failed with exit code: $exit_code"    exit 1

fi}

echo "Total duration: ${duration} seconds"

echo "=========================================="# Function to run tests

run_tests() {

exit $exit_code    echo -e "${YELLOW}Running performance tests...${NC}"
    
    case $TEST_TYPE in
        "all")
            docker-compose run --rm -e DB_NAME="$DB_NAME" performance_tester ./run_performance_tests.sh all
            ;;
        "setup")
            docker-compose run --rm -e DB_NAME="$DB_NAME" performance_tester ./setup_database.sh
            ;;
        "insert")
            docker-compose run --rm -e DB_NAME="$DB_NAME" performance_tester ./insert_test.sh
            ;;
        "update")
            docker-compose run --rm -e DB_NAME="$DB_NAME" performance_tester ./update_test.sh
            ;;
        "delete")
            docker-compose run --rm -e DB_NAME="$DB_NAME" performance_tester ./delete_test.sh
            ;;
        "select")
            docker-compose run --rm -e DB_NAME="$DB_NAME" performance_tester ./select_test.sh
            ;;
        "optimize")
            docker-compose run --rm -e DB_NAME="$DB_NAME" performance_tester ./optimize_mariadb.sh
            ;;
        "interactive")
            docker-compose run --rm -e DB_NAME="$DB_NAME" performance_tester ./run_performance_tests.sh
            ;;
        "shell")
            docker-compose run --rm -e DB_NAME="$DB_NAME" performance_tester bash
            ;;
        *)
            echo -e "${RED}✗ Unknown test type: $TEST_TYPE${NC}"
            echo "Available test types: all, setup, insert, update, delete, select, optimize, interactive, shell"
            exit 1
            ;;
    esac
}

# Function to show usage
show_usage() {
    echo "Usage: $0 [database_name] [test_type]"
    echo ""
    echo "Parameters:"
    echo "  database_name  - Name of the database to test (default: performance_test)"
    echo "  test_type      - Type of test to run (default: all)"
    echo ""
    echo "Available test types:"
    echo "  all         - Run complete test suite"
    echo "  setup       - Setup database and table"
    echo "  insert      - Run INSERT performance test"
    echo "  update      - Run UPDATE performance test"
    echo "  delete      - Run DELETE performance test"
    echo "  select      - Run SELECT performance test"
    echo "  optimize    - Optimize MariaDB configuration"
    echo "  interactive - Run interactive test menu"
    echo "  shell       - Get shell access to container"
    echo ""
    echo "Examples:"
    echo "  $0                           # Run all tests with default database"
    echo "  $0 my_test_db               # Run all tests with custom database"
    echo "  $0 my_test_db insert        # Run only INSERT test"
    echo "  $0 performance_test shell   # Get shell access"
}

# Handle help request
if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    show_usage
    exit 0
fi

# Main execution
check_docker

# Check if docker-compose.yml exists
if [ ! -f "docker-compose.yml" ]; then
    echo -e "${RED}✗ docker-compose.yml not found. Building standalone image...${NC}"
    build_image
    
    echo -e "${YELLOW}Running standalone container...${NC}"
    docker run --rm -it \
        -e DB_NAME="$DB_NAME" \
        -e DB_HOST="host.docker.internal" \
        mariadb-performance-tester \
        ./run_performance_tests.sh $TEST_TYPE
else
    echo -e "${GREEN}✓ Found docker-compose.yml${NC}"
    
    # Build image if it doesn't exist
    if ! docker images | grep -q mariadb-performance-tester; then
        build_image
    fi
    
    start_mariadb
    run_tests
fi

echo ""
echo -e "${GREEN}================================================${NC}"
echo -e "${GREEN}  Performance testing completed!${NC}"
echo -e "${GREEN}================================================${NC}"