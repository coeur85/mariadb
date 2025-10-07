#!/bin/bash

# Main MariaDB Performance Test Runner
# Orchestrates all database performance tests

# Configuration
DB_NAME="${DB_NAME:-sales_db}"
DB_USER="${DB_USER:-root}"
DB_PASS="${DB_PASS:-123}"
DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-3306}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo -e "${BLUE}================================================${NC}"
echo -e "${BLUE}    MariaDB High-Performance Test Suite${NC}"
echo -e "${BLUE}================================================${NC}"
echo ""

# Function to check if MariaDB is running
check_mariadb() {
    echo -e "${YELLOW}Checking MariaDB connection...${NC}"
    if mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -e "SELECT 1;" &>/dev/null; then
        echo -e "${GREEN}✓ MariaDB connection successful${NC}"
        return 0
    else
        echo -e "${RED}✗ Cannot connect to MariaDB${NC}"
        echo "Please check your MariaDB configuration:"
        echo "  Host: $DB_HOST"
        echo "  Port: $DB_PORT"
        echo "  User: $DB_USER"
        echo "  Password: $DB_PASS"
        echo "  Database: $DB_NAME"
        return 1
    fi
}

# Function to display menu
show_menu() {
    echo ""
    echo -e "${BLUE}Available Tests:${NC}"
    echo "1. Setup Database (required first)"
    echo "2. INSERT Performance Test"
    echo "3. UPDATE Performance Test"
    echo "4. DELETE Performance Test"
    echo "5. SELECT Performance Test"
    echo "6. Run All Tests (Full Suite)"
    echo "7. Clean Database"
    echo "8. Show Database Statistics"
    echo "9. Exit"
    echo ""
}

# Function to setup database
setup_database() {
    echo -e "${YELLOW}Setting up database...${NC}"
    if [ -f "$SCRIPT_DIR/setup_database.sh" ]; then
        chmod +x "$SCRIPT_DIR/setup_database.sh"
        "$SCRIPT_DIR/setup_database.sh"
        echo -e "${GREEN}✓ Database setup completed${NC}"
    else
        echo -e "${RED}✗ Setup script not found${NC}"
        return 1
    fi
}

# Function to run INSERT test
run_insert_test() {
    echo -e "${YELLOW}Running INSERT performance test...${NC}"
    if [ -f "$SCRIPT_DIR/insert_test.sh" ]; then
        chmod +x "$SCRIPT_DIR/insert_test.sh"
        start_time=$(date +%s)
        "$SCRIPT_DIR/insert_test.sh"
        end_time=$(date +%s)
        duration=$((end_time - start_time))
        echo -e "${GREEN}✓ INSERT test completed in ${duration}s${NC}"
    else
        echo -e "${RED}✗ INSERT test script not found${NC}"
        return 1
    fi
}

# Function to run UPDATE test
run_update_test() {
    echo -e "${YELLOW}Running UPDATE performance test...${NC}"
    if [ -f "$SCRIPT_DIR/update_test.sh" ]; then
        chmod +x "$SCRIPT_DIR/update_test.sh"
        start_time=$(date +%s)
        "$SCRIPT_DIR/update_test.sh"
        end_time=$(date +%s)
        duration=$((end_time - start_time))
        echo -e "${GREEN}✓ UPDATE test completed in ${duration}s${NC}"
    else
        echo -e "${RED}✗ UPDATE test script not found${NC}"
        return 1
    fi
}

# Function to run DELETE test
run_delete_test() {
    echo -e "${YELLOW}Running DELETE performance test...${NC}"
    if [ -f "$SCRIPT_DIR/delete_test.sh" ]; then
        chmod +x "$SCRIPT_DIR/delete_test.sh"
        start_time=$(date +%s)
        "$SCRIPT_DIR/delete_test.sh"
        end_time=$(date +%s)
        duration=$((end_time - start_time))
        echo -e "${GREEN}✓ DELETE test completed in ${duration}s${NC}"
    else
        echo -e "${RED}✗ DELETE test script not found${NC}"
        return 1
    fi
}

# Function to run SELECT test
run_select_test() {
    echo -e "${YELLOW}Running SELECT performance test...${NC}"
    if [ -f "$SCRIPT_DIR/select_test.sh" ]; then
        chmod +x "$SCRIPT_DIR/select_test.sh"
        start_time=$(date +%s)
        "$SCRIPT_DIR/select_test.sh"
        end_time=$(date +%s)
        duration=$((end_time - start_time))
        echo -e "${GREEN}✓ SELECT test completed in ${duration}s${NC}"
    else
        echo -e "${RED}✗ SELECT test script not found${NC}"
        return 1
    fi
}

# Function to run all tests
run_all_tests() {
    echo -e "${BLUE}Running complete performance test suite...${NC}"
    total_start=$(date +%s)
    
    setup_database
    if [ $? -ne 0 ]; then
        echo -e "${RED}✗ Database setup failed. Aborting test suite.${NC}"
        return 1
    fi
    
    run_insert_test
    run_select_test  # Run select after insert to test with data
    run_update_test
    run_select_test  # Run select again after updates
    run_delete_test
    run_select_test  # Final select test after deletes
    
    total_end=$(date +%s)
    total_duration=$((total_end - total_start))
    
    echo ""
    echo -e "${GREEN}================================================${NC}"
    echo -e "${GREEN}    Complete Test Suite Finished!${NC}"
    echo -e "${GREEN}    Total Duration: ${total_duration}s${NC}"
    echo -e "${GREEN}================================================${NC}"
}

# Function to clean database
clean_database() {
    echo -e "${YELLOW}Cleaning database...${NC}"
    read -p "Are you sure you want to drop the database? (y/N): " confirm
    if [[ $confirm == [yY] || $confirm == [yY][eE][sS] ]]; then
        mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -e "DROP DATABASE IF EXISTS $DB_NAME;"
        echo -e "${GREEN}✓ Database cleaned${NC}"
    else
        echo "Database cleaning cancelled."
    fi
}

# Function to show database statistics
show_statistics() {
    echo -e "${YELLOW}Database Statistics:${NC}"
    mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -e "
    USE $DB_NAME;
    SELECT 'Table Information' as info_type;
    SHOW TABLE STATUS LIKE 'transactions';
    
    SELECT 'Record Statistics' as info_type;
    SELECT 
        COUNT(*) as total_records,
        MIN(transaction_id) as min_id,
        MAX(transaction_id) as max_id,
        COUNT(DISTINCT product_name) as unique_products,
        MIN(price) as min_price,
        MAX(price) as max_price,
        AVG(price) as avg_price,
        SUM(quantity * price) as total_value,
        MIN(transaction_date) as oldest_transaction,
        MAX(transaction_date) as newest_transaction
    FROM transactions;
    
    SELECT 'Product Distribution' as info_type;
    SELECT 
        product_name, 
        COUNT(*) as count, 
        AVG(price) as avg_price,
        SUM(quantity * price) as total_revenue
    FROM transactions 
    GROUP BY product_name 
    ORDER BY count DESC;
    " 2>/dev/null || echo -e "${RED}✗ Database not found or no data available${NC}"
}

# Main execution
if ! check_mariadb; then
    echo "Please ensure MariaDB is running and credentials are correct."
    echo "Edit the configuration at the top of this script if needed."
    exit 1
fi

# Interactive mode if no arguments provided
if [ $# -eq 0 ]; then
    while true; do
        show_menu
        read -p "Select an option (1-9): " choice
        
        case $choice in
            1) setup_database ;;
            2) run_insert_test ;;
            3) run_update_test ;;
            4) run_delete_test ;;
            5) run_select_test ;;
            6) run_all_tests ;;
            7) clean_database ;;
            8) show_statistics ;;
            9) echo -e "${BLUE}Goodbye!${NC}"; exit 0 ;;
            *) echo -e "${RED}Invalid option. Please try again.${NC}" ;;
        esac
        
        echo ""
        read -p "Press Enter to continue..."
    done
else
    # Command line mode
    case $1 in
        "setup") setup_database ;;
        "insert") run_insert_test ;;
        "update") run_update_test ;;
        "delete") run_delete_test ;;
        "select") run_select_test ;;
        "all") run_all_tests ;;
        "clean") clean_database ;;
        "stats") show_statistics ;;
        *) 
            echo "Usage: $0 [setup|insert|update|delete|select|all|clean|stats]"
            echo "Or run without arguments for interactive mode"
            exit 1
            ;;
    esac
fi