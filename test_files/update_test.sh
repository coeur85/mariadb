#!/bin/bash

# High-Performance UPDATE Test Script
# Performs bulk update operations with various patterns

# Configuration
DB_NAME="${DB_NAME:-performance_test}"
DB_USER="${DB_USER:-root}"
DB_PASS="${DB_PASS:-123}"
DB_HOST="${DB_HOST:-127.0.0.1}"
DB_PORT="${DB_PORT:-3306}"
UPDATE_BATCH_SIZE=1000
TOTAL_UPDATES=50000
THREADS=4

echo "Starting high-performance UPDATE test..."
echo "Target updates: $TOTAL_UPDATES"
echo "Batch size: $UPDATE_BATCH_SIZE"
echo "Threads: $THREADS"

# Function to perform batch updates
perform_batch_update() {
    local thread_id=$1
    local start_range=$2
    local end_range=$3
    local temp_file="/tmp/update_batch_${thread_id}.sql"
    
    echo "USE $DB_NAME;" > "$temp_file"
    echo "SET autocommit=0;" >> "$temp_file"
    
    local updates_done=0
    local batch_count=0
    
    while [ $updates_done -lt $((TOTAL_UPDATES / THREADS)) ]; do
        echo "START TRANSACTION;" >> "$temp_file"
        
        for ((i=1; i<=UPDATE_BATCH_SIZE && updates_done < $((TOTAL_UPDATES / THREADS)); i++)); do
            # Generate random update patterns
            case $((RANDOM % 4)) in
                0)
                    # Update price by percentage
                    percentage=$(echo "scale=2; 1 + ($RANDOM % 50 - 25) / 100" | bc)
                    echo "UPDATE transactions SET price = price * $percentage WHERE transaction_id BETWEEN $start_range AND $end_range AND MOD(transaction_id, $THREADS) = $((thread_id - 1)) LIMIT 1;" >> "$temp_file"
                    ;;
                1)
                    # Update quantity
                    new_quantity=$((RANDOM % 100 + 1))
                    echo "UPDATE transactions SET quantity = $new_quantity WHERE transaction_id BETWEEN $start_range AND $end_range AND MOD(transaction_id, $THREADS) = $((thread_id - 1)) LIMIT 1;" >> "$temp_file"
                    ;;
                2)
                    # Update product name to a premium version
                    echo "UPDATE transactions SET product_name = CONCAT(product_name, ' Pro') WHERE transaction_id BETWEEN $start_range AND $end_range AND MOD(transaction_id, $THREADS) = $((thread_id - 1)) AND product_name NOT LIKE '% Pro%' LIMIT 1;" >> "$temp_file"
                    ;;
                3)
                    # Update transaction date to current time
                    echo "UPDATE transactions SET transaction_date = NOW() WHERE transaction_id BETWEEN $start_range AND $end_range AND MOD(transaction_id, $THREADS) = $((thread_id - 1)) LIMIT 1;" >> "$temp_file"
                    ;;
            esac
            
            updates_done=$((updates_done + 1))
        done
        
        echo "COMMIT;" >> "$temp_file"
        batch_count=$((batch_count + 1))
        
        # Adjust range for next batch
        start_range=$((start_range + THREADS * UPDATE_BATCH_SIZE))
        end_range=$((end_range + THREADS * UPDATE_BATCH_SIZE))
    done
    
    echo "SET autocommit=1;" >> "$temp_file"
}

# Function to execute updates
execute_update() {
    local thread_id=$1
    local temp_file="/tmp/update_batch_${thread_id}.sql"
    
    echo "Thread $thread_id: Starting updates..."
    start_time=$(date +%s.%N)
    
    mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" < "$temp_file"
    
    end_time=$(date +%s.%N)
    duration=$(echo "$end_time - $start_time" | bc)
    echo "Thread $thread_id: Completed in ${duration}s"
    
    rm -f "$temp_file"
}

# Get current record count and calculate ranges
total_records=$(mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -s -N -e "USE $DB_NAME; SELECT COUNT(*) FROM transactions;")

if [ "$total_records" -eq 0 ]; then
    echo "Error: No records found in transactions table. Please run insert_test.sh first."
    exit 1
fi

echo "Found $total_records records in database"

# Calculate ID ranges for each thread
min_id=$(mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -s -N -e "USE $DB_NAME; SELECT MIN(transaction_id) FROM transactions;")
max_id=$(mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -s -N -e "USE $DB_NAME; SELECT MAX(transaction_id) FROM transactions;")

start_time=$(date +%s.%N)

# Generate and execute updates in parallel
for ((t=1; t<=THREADS; t++)); do
    thread_start=$((min_id + (t-1) * (max_id - min_id + 1) / THREADS))
    thread_end=$((min_id + t * (max_id - min_id + 1) / THREADS - 1))
    
    if [ $t -eq $THREADS ]; then
        thread_end=$max_id
    fi
    
    echo "Thread $t: Processing ID range $thread_start to $thread_end"
    perform_batch_update $t $thread_start $thread_end
    
    # Execute in background
    execute_update $t &
done

# Wait for all threads to complete
wait

end_time=$(date +%s.%N)
total_duration=$(echo "$end_time - $start_time" | bc)

echo "UPDATE test completed!"
echo "Total time: ${total_duration}s"
echo "Updates performed: $TOTAL_UPDATES"
echo "Throughput: $(echo "scale=2; $TOTAL_UPDATES / $total_duration" | bc) updates/second"

# Show some statistics
echo "Showing sample updated records:"
mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -e "USE $DB_NAME; SELECT * FROM transactions WHERE product_name LIKE '% Pro%' LIMIT 5;"