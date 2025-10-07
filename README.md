# MariaDB High-Performance Test Suite

This directory contains a comprehensive set of bash scripts for testing MariaDB database performance with high-volume operations on a `transactions` table.

## Files Overview

- `setup_database.sh` - Creates the database and table with performance optimizations
- `insert_test.sh` - High-volume INSERT operations with parallel processing
- `update_test.sh` - Bulk UPDATE operations with various patterns
- `delete_test.sh` - Bulk DELETE operations with different criteria
- `select_test.sh` - Complex SELECT queries (simple, aggregate, and complex)
- `run_performance_tests.sh` - Main orchestrator script with interactive menu
- `optimize_mariadb.sh` - MariaDB configuration optimizer for maximum performance

## Table Structure

```sql
CREATE TABLE transactions (
    transaction_id INT AUTO_INCREMENT PRIMARY KEY,
    product_name VARCHAR(100),
    quantity INT,
    price DECIMAL(10,2),
    transaction_date DATETIME
);
```

## Prerequisites

1. **MariaDB Server**: Ensure MariaDB is installed and running
2. **Database Access**: Configure database credentials in the scripts
3. **System Resources**: Recommended minimum 4GB RAM, 4 CPU cores
4. **Required Tools**: `bc` calculator for bash arithmetic

### Install Prerequisites on Ubuntu/Debian:
```bash
sudo apt-get update
sudo apt-get install mariadb-server bc
```

### Install Prerequisites on CentOS/RHEL:
```bash
sudo yum install mariadb-server bc
# or
sudo dnf install mariadb-server bc
```

## Configuration

Edit the database configuration variables at the top of each script:

```bash
DB_NAME="performance_test"
DB_USER="root"
DB_PASS=""  # Set your password
DB_HOST="localhost"
DB_PORT="3306"
```

## Usage

### Quick Start (Interactive Mode)
```bash
cd /home/magdi/mariadb
chmod +x *.sh
./run_performance_tests.sh
```

### Command Line Mode
```bash
# Run all tests
./run_performance_tests.sh all

# Run individual tests
./run_performance_tests.sh setup
./run_performance_tests.sh insert
./run_performance_tests.sh update
./run_performance_tests.sh delete
./run_performance_tests.sh select

# Show statistics
./run_performance_tests.sh stats

# Clean database
./run_performance_tests.sh clean
```

### Individual Script Usage
```bash
# Setup database first
./setup_database.sh

# Run performance tests
./insert_test.sh      # Insert 100,000 records
./select_test.sh      # Various SELECT patterns
./update_test.sh      # Update 50,000 records
./delete_test.sh      # Delete 25,000 records

# Optimize MariaDB configuration
./optimize_mariadb.sh
```

## Test Details

### INSERT Test (`insert_test.sh`)
- **Records**: 100,000 (configurable)
- **Batch Size**: 1,000 records per batch
- **Threads**: 4 parallel threads
- **Data**: Realistic product transactions with random data
- **Features**: Bulk inserts with transaction batching for optimal performance

### UPDATE Test (`update_test.sh`)
- **Updates**: 50,000 (configurable)
- **Patterns**: Price adjustments, quantity updates, product name changes, date updates
- **Threads**: 4 parallel threads
- **Features**: Various update patterns to simulate real-world scenarios

### DELETE Test (`delete_test.sh`)
- **Deletes**: 25,000 (configurable)
- **Patterns**: Old records, low-value transactions, high quantities, specific products
- **Threads**: 4 parallel threads
- **Features**: Different deletion criteria to test various index usage

### SELECT Test (`select_test.sh`)
- **Query Types**: Simple, Aggregate, Complex
- **Queries**: 1,000 per type (configurable)
- **Threads**: 4 parallel threads
- **Features**: 
  - Simple: ID ranges, product filters, price ranges
  - Aggregate: COUNT, SUM, AVG, GROUP BY operations
  - Complex: Subqueries, window functions, statistical analysis

## Performance Optimization

### Runtime Optimizations (`optimize_mariadb.sh`)
The optimizer script automatically:
- Detects system resources (RAM, CPU, disk space)
- Calculates optimal buffer pool size (70% of RAM)
- Sets appropriate connection limits
- Optimizes InnoDB settings for bulk operations
- Disables safety features for maximum performance (testing only!)

### Key Optimizations Applied:
- **InnoDB Buffer Pool**: 70% of available RAM
- **Log File Size**: 25% of buffer pool size
- **Flush Settings**: Optimized for performance over durability
- **Thread Pool**: Based on CPU cores
- **Disabled Features**: Binary logging, doublewrite buffer (testing only)

## Expected Performance

### Typical Throughput (4-core system, 8GB RAM):
- **INSERT**: 15,000-25,000 records/second
- **SELECT Simple**: 5,000-10,000 queries/second
- **SELECT Aggregate**: 1,000-3,000 queries/second
- **SELECT Complex**: 500-1,500 queries/second
- **UPDATE**: 5,000-15,000 updates/second
- **DELETE**: 3,000-10,000 deletes/second

*Performance varies significantly based on hardware, MariaDB configuration, and system load.*

## Monitoring and Results

Each test script provides:
- Real-time progress updates
- Execution time measurement
- Throughput calculations (operations/second)
- Error reporting
- Sample result verification

### Example Output:
```
INSERT test completed!
Total time: 6.45s
Records inserted: 100000
Throughput: 15503.88 records/second
Current table count: 100000 records
```

## Safety Considerations

⚠️ **WARNING**: These scripts are designed for performance testing only!

- Scripts disable important safety features (durability, binary logging)
- Use dedicated test systems, not production databases
- High-volume operations may impact system performance
- Ensure adequate disk space before running tests

## Troubleshooting

### Common Issues:

1. **Connection Failed**
   - Check MariaDB service status: `sudo systemctl status mariadb`
   - Verify credentials in script configuration
   - Ensure MariaDB is accepting connections

2. **Low Performance**
   - Run `optimize_mariadb.sh` first
   - Check system resources (RAM, CPU, I/O)
   - Verify InnoDB buffer pool size
   - Monitor system load during tests

3. **Out of Memory Errors**
   - Reduce batch sizes in scripts
   - Decrease thread count
   - Increase system swap space
   - Optimize MariaDB memory settings

4. **Permission Errors**
   - Ensure scripts are executable: `chmod +x *.sh`
   - Check database user privileges
   - Verify file system permissions

## Customization

### Adjusting Test Parameters:
Edit variables in each script:
```bash
TOTAL_RECORDS=100000    # Number of records to insert
BATCH_SIZE=1000         # Records per batch
THREADS=4               # Parallel threads
QUERIES_PER_TYPE=1000   # Queries per test type
```

### Adding Custom Test Patterns:
Modify the test functions in each script to add:
- Different data patterns
- Custom query types
- Additional product categories
- Specific business logic scenarios

## Advanced Usage

### Benchmarking Different Configurations:
1. Run baseline tests with default MariaDB settings
2. Apply optimizations with `optimize_mariadb.sh`
3. Run tests again and compare results
4. Adjust individual parameters and re-test

### Continuous Performance Testing:
```bash
# Create a performance monitoring loop
while true; do
    echo "Starting performance test cycle at $(date)"
    ./run_performance_tests.sh all
    echo "Sleeping for 1 hour..."
    sleep 3600
done
```

## Support

For issues or questions:
1. Check MariaDB error logs: `/var/log/mysql/error.log`
2. Monitor system resources: `htop`, `iotop`, `free -h`
3. Review MariaDB performance schema
4. Adjust script parameters based on your system capabilities

---

**Note**: This test suite is designed for database performance evaluation and should be used in controlled test environments only.