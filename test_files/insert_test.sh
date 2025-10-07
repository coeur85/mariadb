#!/bin/bash

# High-Performance INSERT Test Script
# Performs bulk insert operations with optimizations

# Configuration
DB_NAME="${DB_NAME:-performance_test}"
DB_USER="${DB_USER:-root}"
DB_PASS="${DB_PASS:-123}"
DB_HOST="${DB_HOST:-127.0.0.1}"
DB_PORT="${DB_PORT:-3306}"
BATCH_SIZE=1000
TOTAL_RECORDS=100000
THREADS=4

# Product names array for realistic data
PRODUCTS=("Laptop" "Mouse" "Keyboard" "Monitor" "Headphones" "Webcam" "Speaker" "Tablet" "Phone" "Charger" "Cable" "Router" "Switch" "Printer" "Scanner")

echo "Starting high-performance INSERT test..."
echo "Target records: $TOTAL_RECORDS"
echo "Batch size: $BATCH_SIZE"
echo "Threads: $THREADS"

# Function to generate batch insert
generate_batch_insert() {
    local thread_id=$1
    local start_id=$2
    local end_id=$3
    local temp_file="/tmp/insert_batch_${thread_id}.sql"
    
    echo "USE $DB_NAME;" > "$temp_file"
    echo "SET autocommit=0;" >> "$temp_file"
    echo "START TRANSACTION;" >> "$temp_file"
    
    for ((i=start_id; i<=end_id; i++)); do
        if [ $((i % BATCH_SIZE)) -eq 1 ]; then
            echo "INSERT INTO transactions (product_name, quantity, price, transaction_date) VALUES" >> "$temp_file"
        fi
        
        # Generate random data
        product_index=$((RANDOM % ${#PRODUCTS[@]}))
        product_name="${PRODUCTS[$product_index]}"
        quantity=$((RANDOM % 100 + 1))
        price=$(echo "scale=2; $RANDOM/100" | bc)
        date=$(date -d "$((RANDOM % 365)) days ago" '+%Y-%m-%d %H:%M:%S')
        
        if [ $((i % BATCH_SIZE)) -eq 0 ] || [ $i -eq $end_id ]; then
            echo "('$product_name', $quantity, $price, '$date');" >> "$temp_file"
            echo "COMMIT;" >> "$temp_file"
            if [ $i -ne $end_id ]; then
                echo "START TRANSACTION;" >> "$temp_file"
            fi
        else
            echo "('$product_name', $quantity, $price, '$date')," >> "$temp_file"
        fi
    done
    
    echo "SET autocommit=1;" >> "$temp_file"
}

# Function to execute insert in parallel
execute_insert() {
    local thread_id=$1
    local temp_file="/tmp/insert_batch_${thread_id}.sql"
    
    echo "Thread $thread_id: Starting insert..."
    start_time=$(date +%s.%N)
    
    mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" < "$temp_file"
    
    end_time=$(date +%s.%N)
    duration=$(echo "$end_time - $start_time" | bc)
    echo "Thread $thread_id: Completed in ${duration}s"
    
    rm -f "$temp_file"
}

# Main execution
start_time=$(date +%s.%N)

# Calculate records per thread
records_per_thread=$((TOTAL_RECORDS / THREADS))

# Generate and execute inserts in parallel
for ((t=1; t<=THREADS; t++)); do
    start_id=$(((t-1) * records_per_thread + 1))
    if [ $t -eq $THREADS ]; then
        end_id=$TOTAL_RECORDS
    else
        end_id=$((t * records_per_thread))
    fi
    
    echo "Generating batch for thread $t (records $start_id to $end_id)..."
    generate_batch_insert $t $start_id $end_id
    
    # Execute in background
    execute_insert $t &
done

# Wait for all threads to complete
wait

end_time=$(date +%s.%N)
total_duration=$(echo "$end_time - $start_time" | bc)

echo "INSERT test completed!"
echo "Total time: ${total_duration}s"
echo "Records inserted: $TOTAL_RECORDS"
echo "Throughput: $(echo "scale=2; $TOTAL_RECORDS / $total_duration" | bc) records/second"

# Verify insertion
count=$(mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -s -N -e "USE $DB_NAME; SELECT COUNT(*) FROM transactions;")
echo "Current table count: $count records"