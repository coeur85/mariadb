#!/bin/bash

# High-Performance DELETE Test Script
# Performs bulk delete operations with different patterns

# Configuration
DB_NAME="${DB_NAME:-performance_test}"
DB_USER="${DB_USER:-root}"
DB_PASS="${DB_PASS:-123}"
DB_HOST="${DB_HOST:-127.0.0.1}"
DB_PORT="${DB_PORT:-3306}"
DELETE_BATCH_SIZE=500
TOTAL_DELETES=25000
THREADS=4

echo "Starting high-performance DELETE test..."
echo "Target deletes: $TOTAL_DELETES"
echo "Batch size: $DELETE_BATCH_SIZE"
echo "Threads: $THREADS"

# Function to perform batch deletes
perform_batch_delete() {
    local thread_id=$1
    local temp_file="/tmp/delete_batch_${thread_id}.sql"
    
    echo "USE $DB_NAME;" > "$temp_file"
    echo "SET autocommit=0;" >> "$temp_file"
    
    local deletes_done=0
    
    while [ $deletes_done -lt $((TOTAL_DELETES / THREADS)) ]; do
        echo "START TRANSACTION;" >> "$temp_file"
        
        for ((i=1; i<=DELETE_BATCH_SIZE && deletes_done < $((TOTAL_DELETES / THREADS)); i++)); do
            # Different delete patterns
            case $((RANDOM % 5)) in
                0)
                    # Delete old transactions (older than 200 days)
                    echo "DELETE FROM transactions WHERE transaction_date < DATE_SUB(NOW(), INTERVAL 200 DAY) AND MOD(transaction_id, $THREADS) = $((thread_id - 1)) LIMIT 1;" >> "$temp_file"
                    ;;
                1)
                    # Delete low-value transactions
                    echo "DELETE FROM transactions WHERE price < 5.00 AND MOD(transaction_id, $THREADS) = $((thread_id - 1)) LIMIT 1;" >> "$temp_file"
                    ;;
                2)
                    # Delete transactions with very high quantities (suspicious)
                    echo "DELETE FROM transactions WHERE quantity > 95 AND MOD(transaction_id, $THREADS) = $((thread_id - 1)) LIMIT 1;" >> "$temp_file"
                    ;;
                3)
                    # Delete specific product transactions
                    product_to_delete=$((RANDOM % 3))
                    case $product_to_delete in
                        0) product="Scanner" ;;
                        1) product="Cable" ;;
                        2) product="Switch" ;;
                    esac
                    echo "DELETE FROM transactions WHERE product_name = '$product' AND MOD(transaction_id, $THREADS) = $((thread_id - 1)) LIMIT 1;" >> "$temp_file"
                    ;;
                4)
                    # Delete random records by ID range
                    random_start=$((RANDOM % 50000 + 1))
                    random_end=$((random_start + 100))
                    echo "DELETE FROM transactions WHERE transaction_id BETWEEN $random_start AND $random_end AND MOD(transaction_id, $THREADS) = $((thread_id - 1)) LIMIT 1;" >> "$temp_file"
                    ;;
            esac
            
            deletes_done=$((deletes_done + 1))
        done
        
        echo "COMMIT;" >> "$temp_file"
    done
    
    echo "SET autocommit=1;" >> "$temp_file"
}

# Function to execute deletes
execute_delete() {
    local thread_id=$1
    local temp_file="/tmp/delete_batch_${thread_id}.sql"
    
    echo "Thread $thread_id: Starting deletes..."
    start_time=$(date +%s.%N)
    
    mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" < "$temp_file"
    
    end_time=$(date +%s.%N)
    duration=$(echo "$end_time - $start_time" | bc)
    echo "Thread $thread_id: Completed in ${duration}s"
    
    rm -f "$temp_file"
}

# Check current record count
initial_count=$(mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -s -N -e "USE $DB_NAME; SELECT COUNT(*) FROM transactions;")

if [ "$initial_count" -eq 0 ]; then
    echo "Error: No records found in transactions table. Please run insert_test.sh first."
    exit 1
fi

echo "Initial record count: $initial_count"

# Check if we have enough records to delete
if [ "$initial_count" -lt "$TOTAL_DELETES" ]; then
    echo "Warning: Requested $TOTAL_DELETES deletes but only $initial_count records available."
    echo "Adjusting delete count to $((initial_count / 2))"
    TOTAL_DELETES=$((initial_count / 2))
fi

start_time=$(date +%s.%N)

# Generate and execute deletes in parallel
for ((t=1; t<=THREADS; t++)); do
    echo "Preparing delete batch for thread $t..."
    perform_batch_delete $t
    
    # Execute in background
    execute_delete $t &
done

# Wait for all threads to complete
wait

end_time=$(date +%s.%N)
total_duration=$(echo "$end_time - $start_time" | bc)

# Get final count
final_count=$(mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -s -N -e "USE $DB_NAME; SELECT COUNT(*) FROM transactions;")
actual_deletes=$((initial_count - final_count))

echo "DELETE test completed!"
echo "Total time: ${total_duration}s"
echo "Records deleted: $actual_deletes"
echo "Initial count: $initial_count"
echo "Final count: $final_count"
echo "Throughput: $(echo "scale=2; $actual_deletes / $total_duration" | bc) deletes/second"

# Show current table statistics
echo "Current table statistics:"
mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -e "
USE $DB_NAME;
SELECT 
    COUNT(*) as total_records,
    MIN(price) as min_price,
    MAX(price) as max_price,
    AVG(price) as avg_price,
    MIN(transaction_date) as oldest_transaction,
    MAX(transaction_date) as newest_transaction
FROM transactions;"