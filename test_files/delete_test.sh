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
    local start_range=$2
    local end_range=$3
    local temp_file="/tmp/delete_batch_${thread_id}.sql"
    
    echo "USE $DB_NAME;" > "$temp_file"
    echo "SET autocommit=0;" >> "$temp_file"
    echo "SET SESSION innodb_lock_wait_timeout = 1;" >> "$temp_file"
    
    local deletes_done=0
    local current_id=$start_range
    
    while [ $deletes_done -lt $((TOTAL_DELETES / THREADS)) ] && [ $current_id -le $end_range ]; do
        echo "START TRANSACTION;" >> "$temp_file"
        
        for ((i=1; i<=DELETE_BATCH_SIZE && deletes_done < $((TOTAL_DELETES / THREADS)) && current_id <= end_range; i++)); do
            # Different delete patterns with better isolation
            case $((RANDOM % 5)) in
                0)
                    # Delete old transactions in thread's range
                    echo "DELETE FROM transactions WHERE transaction_id BETWEEN $current_id AND $((current_id + 10)) AND transaction_date < DATE_SUB(NOW(), INTERVAL 200 DAY) LIMIT 1;" >> "$temp_file"
                    ;;
                1)
                    # Delete low-value transactions in thread's range
                    echo "DELETE FROM transactions WHERE transaction_id BETWEEN $current_id AND $((current_id + 10)) AND price < 5.00 LIMIT 1;" >> "$temp_file"
                    ;;
                2)
                    # Delete transactions with very high quantities in thread's range
                    echo "DELETE FROM transactions WHERE transaction_id BETWEEN $current_id AND $((current_id + 10)) AND quantity > 95 LIMIT 1;" >> "$temp_file"
                    ;;
                3)
                    # Delete specific product transactions in thread's range
                    product_to_delete=$((RANDOM % 3))
                    case $product_to_delete in
                        0) product="Scanner" ;;
                        1) product="Cable" ;;
                        2) product="Switch" ;;
                    esac
                    echo "DELETE FROM transactions WHERE transaction_id BETWEEN $current_id AND $((current_id + 10)) AND product_name = '$product' LIMIT 1;" >> "$temp_file"
                    ;;
                4)
                    # Delete by specific ID in thread's range
                    echo "DELETE FROM transactions WHERE transaction_id = $current_id LIMIT 1;" >> "$temp_file"
                    ;;
            esac
            
            deletes_done=$((deletes_done + 1))
            current_id=$((current_id + 1))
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

# Calculate ID ranges for each thread
min_id=$(mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -s -N -e "USE $DB_NAME; SELECT MIN(transaction_id) FROM transactions;")
max_id=$(mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -s -N -e "USE $DB_NAME; SELECT MAX(transaction_id) FROM transactions;")

start_time=$(date +%s.%N)

# Generate and execute deletes in parallel
for ((t=1; t<=THREADS; t++)); do
    thread_start=$((min_id + (t-1) * (max_id - min_id + 1) / THREADS))
    thread_end=$((min_id + t * (max_id - min_id + 1) / THREADS - 1))
    
    if [ $t -eq $THREADS ]; then
        thread_end=$max_id
    fi
    
    echo "Thread $t: Processing ID range $thread_start to $thread_end"
    perform_batch_delete $t $thread_start $thread_end
    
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