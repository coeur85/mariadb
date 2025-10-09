# MariaDB Performance Testing Suite - AI Coding Agent Instructions

## 🏗️ Architecture Overview

This is a **containerized MariaDB performance testing and monitoring platform** with three core components:
- **MariaDB Server** (`mariadb1`): Database under test with configurable schemas
- **Percona PMM Stack** (`pmm-server`, `pmm-client`): Real-time monitoring and analytics  
- **Test Application** (standalone Docker image): Bash-based performance test suite

**Key Design Principle**: All services run on isolated `app_network` with **manual PMM registration** (no auto-discovery) for controlled monitoring setup.

## 🔧 Developer Workflows

### Core Commands
```bash
# Start infrastructure (MariaDB + PMM)
docker compose up -d

# Build & run performance tests
docker build -t mariadb-tester .
sudo docker run --rm --network mariadb_app_network -e DB_NAME=sales_db --name sales_db_test mariadb-tester

# Interactive test mode
sudo docker run --rm -it --network mariadb_app_network -e DB_NAME=sales_db mariadb-tester ./run_performance_tests.sh

# PMM monitoring at http://localhost:8080 (admin/admin)
```

### Test Execution Pattern
1. **Setup**: `setup_database.sh` creates schema with performance indexes
2. **Load**: `insert_test.sh` generates realistic transaction data (100K records, 4 threads)
3. **Stress**: CRUD operations with configurable batch sizes and thread pools
4. **Monitor**: PMM provides real-time metrics during test execution

## 🎯 Project-Specific Conventions

### Environment Variable Pattern
**ALL scripts use consistent DB_* variables** with fallback defaults:
```bash
DB_NAME="${DB_NAME:-performance_test}"  # Primary configurability point
DB_HOST="${DB_HOST:-mariadb1}"          # Docker service name
DB_USER="${DB_USER:-root}"              # Fixed credentials
DB_PASS="${DB_PASS:-123}"               # Fixed credentials  
```

### Performance Test Architecture
- **Parallel Processing**: All tests use `THREADS=4` with ID range partitioning
- **Batch Operations**: `BATCH_SIZE=1000` for optimal throughput vs memory usage
- **Realistic Data**: Product names array, random quantities/prices, date ranges
- **Progress Tracking**: Real-time throughput reporting (records/second)

### Container Network Strategy
- **Infrastructure**: `docker-compose.yml` manages persistent services
- **Testing**: Standalone containers connect via `--network mariadb_app_network`
- **No Profiles**: Test application removed from compose (run separately for flexibility)

## 🔍 Critical Integration Points

### Docker Compose Dependencies
```yaml
pmm-client:
  depends_on: [pmm-server, mariadb1]  # PMM client waits for both services
```

### Test Script Coordination
- `auto_run_tests.sh`: Container entrypoint with connection retry logic (10 attempts)
- `run_performance_tests.sh`: Interactive orchestrator with colored output and menu system
- Individual test scripts: Independent, can run in any order after `setup_database.sh`

### Performance Optimization Patterns
```bash
# Transaction batching in all CRUD operations
echo "SET autocommit=0;" >> "$temp_file"
echo "START TRANSACTION;" >> "$temp_file"
# ... batch operations ...
echo "COMMIT;" >> "$temp_file"
```

## 📊 Database Schema & Testing Strategy

### Core Schema
```sql
CREATE TABLE transactions (
    transaction_id INT AUTO_INCREMENT PRIMARY KEY,
    product_name VARCHAR(100),
    quantity INT,
    price DECIMAL(10,2), 
    transaction_date DATETIME,
    INDEX idx_product_name (product_name),
    INDEX idx_transaction_date (transaction_date),
    INDEX idx_price (price)
);
```

### Test Data Patterns
- **Products**: Fixed array of 15 realistic items (`PRODUCTS=("Laptop" "Mouse" ...)`)
- **Quantities**: Random 1-100 via `$((RANDOM % 100 + 1))`
- **Prices**: Decimal precision via `bc`: `$(echo "scale=2; $RANDOM/100" | bc)`
- **Dates**: Historical range via `date -d "$((RANDOM % 365)) days ago"`

### Thread Safety & Isolation
- **ID Range Partitioning**: Each thread operates on non-overlapping ID ranges
- **Temp Files**: `/tmp/operation_batch_${thread_id}.sql` prevents conflicts  
- **Lock Timeouts**: `SET SESSION innodb_lock_wait_timeout = 1;` for faster failure detection

## 🚨 Common Pitfalls

1. **Network Timing**: Always use `docker compose up -d` BEFORE running test containers
2. **Permission Pattern**: Test commands require `sudo` prefix due to Docker daemon access
3. **Memory Scaling**: Reduce `BATCH_SIZE` and `THREADS` on resource-constrained systems
4. **PMM Registration**: Must be done manually via Web UI - no automation in codebase

When modifying tests, maintain the established patterns for thread safety, environment variables, and progress reporting to ensure consistency across the performance testing suite.