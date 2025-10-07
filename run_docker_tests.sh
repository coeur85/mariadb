#!/bin/bash

# MariaDB Performance Testing Docker Runner
# Usage: ./run_docker_tests.sh [database_name] [test_type]

# Configuration
DEFAULT_DB_NAME="performance_test"
DB_NAME="${1:-$DEFAULT_DB_NAME}"
TEST_TYPE="${2:-all}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}================================================${NC}"
echo -e "${BLUE}  MariaDB Performance Testing with Docker${NC}"
echo -e "${BLUE}================================================${NC}"
echo ""
echo -e "${YELLOW}Database Name: ${DB_NAME}${NC}"
echo -e "${YELLOW}Test Type: ${TEST_TYPE}${NC}"
echo ""

# Function to check if Docker is running
check_docker() {
    if ! docker info >/dev/null 2>&1; then
        echo -e "${RED}✗ Docker is not running. Please start Docker first.${NC}"
        exit 1
    fi
    echo -e "${GREEN}✓ Docker is running${NC}"
}

# Function to build the image
build_image() {
    echo -e "${YELLOW}Building MariaDB performance tester image...${NC}"
    if docker build -t mariadb-performance-tester .; then
        echo -e "${GREEN}✓ Image built successfully${NC}"
    else
        echo -e "${RED}✗ Failed to build image${NC}"
        exit 1
    fi
}

# Function to start MariaDB if using docker-compose
start_mariadb() {
    echo -e "${YELLOW}Starting MariaDB server...${NC}"
    docker-compose up -d mariadb
    
    # Wait for MariaDB to be ready
    echo -e "${YELLOW}Waiting for MariaDB to be ready...${NC}"
    for i in {1..30}; do
        if docker-compose exec mariadb mysql -u root -p123 -e "SELECT 1;" >/dev/null 2>&1; then
            echo -e "${GREEN}✓ MariaDB is ready${NC}"
            return 0
        fi
        echo -ne "${YELLOW}Waiting... ${i}/30\r${NC}"
        sleep 2
    done
    
    echo -e "${RED}✗ MariaDB failed to start within 60 seconds${NC}"
    exit 1
}

# Function to run tests
run_tests() {
    echo -e "${YELLOW}Running performance tests...${NC}"
    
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