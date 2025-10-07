#!/bin/bash

# High-Performance SELECT Test Script
# Performs various types of SELECT queries to test read performance

# Configuration
DB_NAME="${DB_NAME:-performance_test}"
DB_USER="${DB_USER:-root}"
DB_PASS="${DB_PASS:-123}"
DB_HOST="${DB_HOST:-127.0.0.1}"
DB_PORT="${DB_PORT:-3306}"
QUERIES_PER_TYPE=1000
THREADS=4

echo "Starting high-performance SELECT test..."
echo "Queries per type: $QUERIES_PER_TYPE"
echo "Threads: $THREADS"

# Function to perform simple SELECT queries
perform_simple_selects() {
    local thread_id=$1
    local temp_file="/tmp/select_simple_${thread_id}.sql"
    
    echo "USE $DB_NAME;" > "$temp_file"
    
    for ((i=1; i<=$((QUERIES_PER_TYPE / THREADS)); i++)); do
        # Random simple selects
        case $((RANDOM % 5)) in
            0)
                # Select by ID range
                start_id=$((RANDOM % 10000 + 1))
                end_id=$((start_id + 100))
                echo "SELECT * FROM transactions WHERE transaction_id BETWEEN $start_id AND $end_id;" >> "$temp_file"
                ;;
            1)
                # Select by product name
                products=("Laptop" "Mouse" "Keyboard" "Monitor" "Headphones")
                product_index=$((RANDOM % ${#products[@]}))
                product="${products[$product_index]}"
                echo "SELECT * FROM transactions WHERE product_name = '$product';" >> "$temp_file"
                ;;
            2)
                # Select by price range
                min_price=$(echo "scale=2; $RANDOM/100" | bc)
                max_price=$(echo "scale=2; $min_price + 50" | bc)
                echo "SELECT * FROM transactions WHERE price BETWEEN $min_price AND $max_price;" >> "$temp_file"
                ;;
            3)
                # Select by quantity
                quantity=$((RANDOM % 50 + 1))
                echo "SELECT * FROM transactions WHERE quantity >= $quantity;" >> "$temp_file"
                ;;
            4)
                # Select recent transactions
                days_back=$((RANDOM % 30 + 1))
                echo "SELECT * FROM transactions WHERE transaction_date >= DATE_SUB(NOW(), INTERVAL $days_back DAY);" >> "$temp_file"
                ;;
        esac
    done
}

# Function to perform aggregate SELECT queries
perform_aggregate_selects() {
    local thread_id=$1
    local temp_file="/tmp/select_aggregate_${thread_id}.sql"
    
    echo "USE $DB_NAME;" > "$temp_file"
    
    for ((i=1; i<=$((QUERIES_PER_TYPE / THREADS)); i++)); do
        # Random aggregate queries
        case $((RANDOM % 8)) in
            0)
                echo "SELECT COUNT(*) FROM transactions WHERE price > 10.00;" >> "$temp_file"
                ;;
            1)
                echo "SELECT AVG(price) FROM transactions;" >> "$temp_file"
                ;;
            2)
                echo "SELECT SUM(quantity * price) as total_value FROM transactions;" >> "$temp_file"
                ;;
            3)
                echo "SELECT product_name, COUNT(*) as count FROM transactions GROUP BY product_name;" >> "$temp_file"
                ;;
            4)
                echo "SELECT DATE(transaction_date) as date, COUNT(*) as daily_count FROM transactions GROUP BY DATE(transaction_date);" >> "$temp_file"
                ;;
            5)
                echo "SELECT MIN(price), MAX(price), AVG(price) FROM transactions;" >> "$temp_file"
                ;;
            6)
                echo "SELECT product_name, SUM(quantity * price) as revenue FROM transactions GROUP BY product_name ORDER BY revenue DESC;" >> "$temp_file"
                ;;
            7)
                echo "SELECT YEAR(transaction_date) as year, MONTH(transaction_date) as month, COUNT(*) as monthly_count FROM transactions GROUP BY YEAR(transaction_date), MONTH(transaction_date);" >> "$temp_file"
                ;;
        esac
    done
}

# Function to perform complex SELECT queries
perform_complex_selects() {
    local thread_id=$1
    local temp_file="/tmp/select_complex_${thread_id}.sql"
    
    echo "USE $DB_NAME;" > "$temp_file"
    
    for ((i=1; i<=$((QUERIES_PER_TYPE / THREADS)); i++)); do
        # Random complex queries
        case $((RANDOM % 6)) in
            0)
                # Subquery with aggregation
                echo "SELECT * FROM transactions WHERE price > (SELECT AVG(price) FROM transactions);" >> "$temp_file"
                ;;
            1)
                # Window functions
                echo "SELECT transaction_id, product_name, price, ROW_NUMBER() OVER (PARTITION BY product_name ORDER BY price DESC) as price_rank FROM transactions;" >> "$temp_file"
                ;;
            2)
                # Complex WHERE conditions
                echo "SELECT * FROM transactions WHERE (price > 20.00 AND quantity < 10) OR (price < 5.00 AND quantity > 50);" >> "$temp_file"
                ;;
            3)
                # Date-based analysis
                echo "SELECT product_name, COUNT(*) as count, AVG(price) as avg_price FROM transactions WHERE transaction_date >= DATE_SUB(NOW(), INTERVAL 90 DAY) GROUP BY product_name HAVING COUNT(*) > 5;" >> "$temp_file"
                ;;
            4)
                # Top N queries
                echo "SELECT product_name, quantity, price FROM transactions ORDER BY (quantity * price) DESC LIMIT 10;" >> "$temp_file"
                ;;
            5)
                # Statistical queries
                echo "SELECT product_name, COUNT(*) as count, MIN(price) as min_price, MAX(price) as max_price, AVG(price) as avg_price, STD(price) as price_std FROM transactions GROUP BY product_name;" >> "$temp_file"
                ;;
        esac
    done
}

# Function to execute SELECT queries
execute_selects() {
    local thread_id=$1
    local query_type=$2
    local temp_file="/tmp/select_${query_type}_${thread_id}.sql"
    
    echo "Thread $thread_id ($query_type): Starting queries..."
    start_time=$(date +%s.%N)
    
    mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" < "$temp_file" > "/tmp/results_${query_type}_${thread_id}.out" 2>&1
    
    end_time=$(date +%s.%N)
    duration=$(echo "$end_time - $start_time" | bc)
    echo "Thread $thread_id ($query_type): Completed in ${duration}s"
    
    rm -f "$temp_file"
    rm -f "/tmp/results_${query_type}_${thread_id}.out"
}

# Check if we have data to query
record_count=$(mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -s -N -e "USE $DB_NAME; SELECT COUNT(*) FROM transactions;")

if [ "$record_count" -eq 0 ]; then
    echo "Error: No records found in transactions table. Please run insert_test.sh first."
    exit 1
fi

echo "Found $record_count records to query"

# Test 1: Simple SELECT queries
echo "=== Running Simple SELECT Test ==="
start_time=$(date +%s.%N)

for ((t=1; t<=THREADS; t++)); do
    perform_simple_selects $t
    execute_selects $t "simple" &
done
wait

end_time=$(date +%s.%N)
simple_duration=$(echo "$end_time - $start_time" | bc)
simple_throughput=$(echo "scale=2; $QUERIES_PER_TYPE / $simple_duration" | bc)

echo "Simple SELECT test completed in ${simple_duration}s"
echo "Throughput: $simple_throughput queries/second"

# Test 2: Aggregate SELECT queries
echo "=== Running Aggregate SELECT Test ==="
start_time=$(date +%s.%N)

for ((t=1; t<=THREADS; t++)); do
    perform_aggregate_selects $t
    execute_selects $t "aggregate" &
done
wait

end_time=$(date +%s.%N)
aggregate_duration=$(echo "$end_time - $start_time" | bc)
aggregate_throughput=$(echo "scale=2; $QUERIES_PER_TYPE / $aggregate_duration" | bc)

echo "Aggregate SELECT test completed in ${aggregate_duration}s"
echo "Throughput: $aggregate_throughput queries/second"

# Test 3: Complex SELECT queries
echo "=== Running Complex SELECT Test ==="
start_time=$(date +%s.%N)

for ((t=1; t<=THREADS; t++)); do
    perform_complex_selects $t
    execute_selects $t "complex" &
done
wait

end_time=$(date +%s.%N)
complex_duration=$(echo "$end_time - $start_time" | bc)
complex_throughput=$(echo "scale=2; $QUERIES_PER_TYPE / $complex_duration" | bc)

echo "Complex SELECT test completed in ${complex_duration}s"
echo "Throughput: $complex_throughput queries/second"

# Summary
total_duration=$(echo "$simple_duration + $aggregate_duration + $complex_duration" | bc)
total_queries=$((QUERIES_PER_TYPE * 3))
overall_throughput=$(echo "scale=2; $total_queries / $total_duration" | bc)

echo "=== SELECT Test Summary ==="
echo "Simple queries: $simple_throughput queries/second"
echo "Aggregate queries: $aggregate_throughput queries/second"
echo "Complex queries: $complex_throughput queries/second"
echo "Overall throughput: $overall_throughput queries/second"
echo "Total queries executed: $total_queries"
echo "Total time: ${total_duration}s"

# Show some sample results
echo "=== Sample Query Results ==="
mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -e "
USE $DB_NAME;
SELECT 'Product Sales Summary' as report_type;
SELECT product_name, COUNT(*) as transactions, SUM(quantity) as total_quantity, SUM(quantity * price) as total_revenue
FROM transactions 
GROUP BY product_name 
ORDER BY total_revenue DESC 
LIMIT 10;"