# MariaDB Performance Testing with Docker

This project provides a containerized MariaDB performance testing suite that can be easily deployed and configured using Docker.

## 🐳 Docker Setup

### Prerequisites
- Docker installed
- Docker Compose installed

### Quick Start with Docker Compose

1. **Auto-run all tests (container exits when done):**
```bash
# Start MariaDB and run all tests automatically
docker-compose up

# Or with custom database name
DB_NAME=my_test_db docker-compose up
```

2. **Using the convenience scripts:**
```bash
# Simple runner - runs all tests and exits
./run_docker_performance_tests.sh my_test_database

# Advanced runner with test type selection
./run_advanced_docker_tests.sh my_test_db all
./run_advanced_docker_tests.sh my_test_db insert
./run_advanced_docker_tests.sh my_test_db select
```

3. **Manual control:**
```bash
# Start MariaDB only
docker-compose up -d mariadb

# Run specific tests manually
DB_NAME=my_test_db docker-compose run --rm performance_tester ./insert_test.sh

# Interactive mode
docker-compose run --rm -it performance_tester bash
```

### Manual Docker Build and Run

1. **Build the image:**
```bash
docker build -t mariadb-performance-tester .
```

2. **Run with external MariaDB:**
```bash
docker run --rm -it \
  -e DB_HOST=your_mariadb_host \
  -e DB_PORT=3306 \
  -e DB_USER=root \
  -e DB_PASS=your_password \
  -e DB_NAME=your_database \
  mariadb-performance-tester
```

3. **Run specific commands:**
```bash
# Setup database
docker run --rm \
  -e DB_NAME=test_performance \
  mariadb-performance-tester ./setup_database.sh

# Run insert test
docker run --rm \
  -e DB_NAME=test_performance \
  mariadb-performance-tester ./insert_test.sh

# Run all tests
docker run --rm \
  -e DB_NAME=test_performance \
  mariadb-performance-tester ./run_performance_tests.sh all
```

## 🔧 Environment Variables

The Docker container supports the following environment variables:

| Variable | Default | Description |
|----------|---------|-------------|
| `DB_HOST` | `127.0.0.1` | MariaDB server hostname |
| `DB_PORT` | `3306` | MariaDB server port |
| `DB_USER` | `root` | Database username |
| `DB_PASS` | `123` | Database password |
| `DB_NAME` | `performance_test` | Database name to use for testing |

## 📊 Usage Examples

### 1. Auto-Run Tests (Recommended)
```bash
# Complete test suite with default database - container exits when done
docker-compose up

# Custom database name - container exits when done
DB_NAME=benchmark_2024 docker-compose up

# Using convenience scripts
./run_docker_performance_tests.sh my_test_database
./run_advanced_docker_tests.sh prod_test all
```

### 2. Test Different Database Names
```bash
# Test with production-like database name
./run_advanced_docker_tests.sh prod_test all

# Test with development database  
./run_advanced_docker_tests.sh dev_test all

# Test specific operations
./run_advanced_docker_tests.sh benchmark_db insert
./run_advanced_docker_tests.sh benchmark_db select
```

### 2. Connect to External MariaDB
```bash
docker run --rm -it \
  -e DB_HOST=192.168.1.100 \
  -e DB_PORT=3306 \
  -e DB_USER=testuser \
  -e DB_PASS=testpassword \
  -e DB_NAME=benchmark_db \
  mariadb-performance-tester ./run_performance_tests.sh all
```

### 3. Run Individual Tests
```bash
# Setup database
docker-compose run --rm performance_tester ./setup_database.sh

# Run insert performance test
docker-compose run --rm performance_tester ./insert_test.sh

# Run select performance test
docker-compose run --rm performance_tester ./select_test.sh

# Run update performance test
docker-compose run --rm performance_tester ./update_test.sh

# Run delete performance test
docker-compose run --rm performance_tester ./delete_test.sh

# Optimize MariaDB settings
docker-compose run --rm performance_tester ./optimize_mariadb.sh
```

### 4. Interactive Mode
```bash
# Run interactive performance test menu
docker-compose run --rm performance_tester ./run_performance_tests.sh

# Get shell access to container
docker-compose run --rm performance_tester bash
```

## 🚀 Performance Optimization

The docker-compose setup includes optimized MariaDB configuration:

- **Buffer Pool**: 1GB for caching
- **Log File Size**: 256MB for better write performance
- **Connection Limit**: 200 concurrent connections
- **Query Cache**: 128MB for read optimization
- **Disabled Features**: Doublewrite buffer, sync binlog (for testing only)

## 📈 Expected Results

### Container Performance (typical 4-core system):
- **INSERT**: 10,000-20,000 records/second
- **SELECT Simple**: 3,000-8,000 queries/second
- **SELECT Aggregate**: 800-2,500 queries/second
- **SELECT Complex**: 300-1,200 queries/second
- **UPDATE**: 3,000-12,000 updates/second
- **DELETE**: 2,000-8,000 deletes/second

*Performance may be lower in containers due to virtualization overhead*

## 🔍 Monitoring and Logs

### View MariaDB logs:
```bash
docker-compose logs mariadb
```

### View test results:
```bash
docker-compose logs performance_tester
```

### Access MariaDB directly:
```bash
docker-compose exec mariadb mysql -u root -p123
```

## 🗂️ File Structure

```
mariadb/
├── Dockerfile                    # Container definition
├── docker-compose.yml           # Full environment setup
├── docker-usage.md             # This file
└── test_files/                  # Test scripts directory
    ├── setup_database.sh        # Database setup
    ├── insert_test.sh           # INSERT performance test
    ├── update_test.sh           # UPDATE performance test
    ├── delete_test.sh           # DELETE performance test
    ├── select_test.sh           # SELECT performance test
    ├── run_performance_tests.sh # Main orchestrator
    ├── optimize_mariadb.sh      # MariaDB optimizer
    └── README.md                # Detailed documentation
```

## 🛠️ Troubleshooting

### Common Issues:

1. **MariaDB not ready:**
   ```bash
   # Wait for MariaDB to start
   docker-compose logs mariadb
   # Look for "ready for connections" message
   ```

2. **Connection refused:**
   ```bash
   # Check if MariaDB is running
   docker-compose ps mariadb
   
   # Check network connectivity
   docker-compose run --rm performance_tester ping mariadb
   ```

3. **Permission denied:**
   ```bash
   # Rebuild with proper permissions
   docker-compose build --no-cache performance_tester
   ```

4. **Low performance:**
   ```bash
   # Allocate more resources to Docker
   # Check Docker Desktop settings for CPU/RAM limits
   
   # Monitor resource usage
   docker stats
   ```

### Database Access Issues:
```bash
# Test connection manually
docker-compose run --rm performance_tester mysql -h mariadb -u root -p123 -e "SELECT 1;"

# Check environment variables
docker-compose run --rm performance_tester env | grep DB_
```

## 🧪 Advanced Testing Scenarios

### 1. Multi-Database Testing:
```bash
# Test multiple databases in sequence
for db in test1 test2 test3; do
  echo "Testing database: $db"
  DB_NAME=$db docker-compose run --rm performance_tester ./run_performance_tests.sh all
done
```

### 2. Stress Testing:
```bash
# Run continuous tests
while true; do
  DB_NAME=stress_test_$(date +%s) docker-compose run --rm performance_tester ./run_performance_tests.sh all
  sleep 300  # Wait 5 minutes between runs
done
```

### 3. Custom Configuration Testing:
```bash
# Test with different MariaDB configurations
# Edit docker-compose.yml to modify MariaDB command parameters
# Then run tests to compare performance
```

## 📋 Cleanup

### Remove containers and volumes:
```bash
docker-compose down -v
```

### Remove images:
```bash
docker rmi mariadb-performance-tester
docker rmi mariadb:10.6
```

### Remove all test data:
```bash
docker-compose down -v --rmi all
```

---

**Note**: This Docker setup is optimized for performance testing and development. For production use, adjust security settings and remove performance-oriented optimizations that compromise data durability.