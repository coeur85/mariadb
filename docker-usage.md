# MariaDB Performance Testing with Docker

This project provides a containerized MariaDB performance testing suite that can be easily deployed and configured using pure Docker.

## 🐳 Docker Setup

### Prerequisites
- Docker installed
- MariaDB server running (locally or remotely)

### Quick Start with Pure Docker

1. **Build the image:**
```bash
docker build -t mariadb-performance-tester .
```

2. **Start MariaDB server (if needed):**
```bash
docker run -d --name mariadb-server \
  -e MYSQL_ROOT_PASSWORD=123 \
  -p 3306:3306 mariadb:10.6
```

3. **Run tests using convenience scripts:**
```bash
# Simple runner - runs all tests and exits
./run_docker_tests.sh my_test_database

# Advanced runner with test type selection
./run_advanced_docker_tests.sh my_test_db all
./run_advanced_docker_tests.sh my_test_db insert 192.168.1.100
./run_advanced_docker_tests.sh my_test_db select localhost mypassword
```

4. **Manual Docker commands:**
```bash
# Run all tests
docker run --rm --add-host host.docker.internal:host-gateway \
  -e DB_NAME=my_test_db -e DB_HOST=host.docker.internal \
  -e DB_USER=root -e DB_PASS=123 \
  mariadb-performance-tester

# Interactive mode
docker run --rm -it --add-host host.docker.internal:host-gateway \
  -e DB_NAME=my_test_db mariadb-performance-tester bash
```

### Manual Docker Commands

1. **Run with external MariaDB:**
```bash
docker run --rm --add-host host.docker.internal:host-gateway \
  -e DB_HOST=192.168.1.100 \
  -e DB_PORT=3306 \
  -e DB_USER=root \
  -e DB_PASS=your_password \
  -e DB_NAME=your_database \
  mariadb-performance-tester
```

2. **Run specific commands:**
```bash
# Setup database
docker run --rm --add-host host.docker.internal:host-gateway \
  -e DB_NAME=test_performance -e DB_HOST=host.docker.internal \
  mariadb-performance-tester ./setup_database.sh

# Run insert test
docker run --rm --add-host host.docker.internal:host-gateway \
  -e DB_NAME=test_performance -e DB_HOST=host.docker.internal \
  mariadb-performance-tester ./insert_test.sh

# Run all tests
docker run --rm --add-host host.docker.internal:host-gateway \
  -e DB_NAME=test_performance -e DB_HOST=host.docker.internal \
  mariadb-performance-tester ./auto_run_tests.sh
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
./run_docker_tests.sh

# Custom database name and host
./run_docker_tests.sh benchmark_2024 192.168.1.100

# Using advanced script with test selection
./run_advanced_docker_tests.sh prod_test all
./run_advanced_docker_tests.sh my_db insert localhost mypassword
```

### 2. Test Different Database Names and Hosts
```bash
# Test with production-like database name
./run_advanced_docker_tests.sh prod_test all

# Test with development database on remote host
./run_advanced_docker_tests.sh dev_test all 192.168.1.50 dev_password

# Test specific operations
./run_advanced_docker_tests.sh benchmark_db insert
./run_advanced_docker_tests.sh benchmark_db select localhost 123
```

### 2. Connect to External MariaDB
```bash
docker run --rm --add-host host.docker.internal:host-gateway \
  -e DB_HOST=192.168.1.100 \
  -e DB_PORT=3306 \
  -e DB_USER=root \
  -e DB_PASS=testpassword \
  -e DB_NAME=benchmark_db \
  mariadb-performance-tester
```

### 3. Run Individual Tests
```bash
# Setup database
./run_advanced_docker_tests.sh my_test_db setup

# Run insert performance test
./run_advanced_docker_tests.sh my_test_db insert

# Run select performance test
./run_advanced_docker_tests.sh my_test_db select

# Run update performance test
./run_advanced_docker_tests.sh my_test_db update

# Run delete performance test
./run_advanced_docker_tests.sh my_test_db delete

# Interactive mode for custom commands
./run_advanced_docker_tests.sh my_test_db custom
```

### 4. Interactive Mode
```bash
# Get shell access to container for custom testing
./run_advanced_docker_tests.sh my_test_db custom

# Or directly with Docker
docker run --rm -it --add-host host.docker.internal:host-gateway \
  -e DB_NAME=my_test_db -e DB_HOST=host.docker.internal \
  mariadb-performance-tester bash
```

## 🚀 Performance Optimization

For optimal performance, you can run MariaDB with optimized settings:

```bash
docker run -d --name mariadb-server \
  -e MYSQL_ROOT_PASSWORD=123 \
  -p 3306:3306 \
  mariadb:10.6 \
  --innodb-buffer-pool-size=1G \
  --innodb-log-file-size=256M \
  --innodb-flush-log-at-trx-commit=2 \
  --sync-binlog=0 \
  --innodb-doublewrite=0 \
  --max-connections=200 \
  --query-cache-size=128M \
  --query-cache-type=1
```

Or use the built-in optimizer:
```bash
./run_advanced_docker_tests.sh my_db custom
# Then run: ./optimize_mariadb.sh
```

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
docker logs mariadb-server
```

### Access MariaDB directly:
```bash
docker exec -it mariadb-server mysql -u root -p123
```

### Monitor container resources:
```bash
docker stats mariadb-server
```

## 🗂️ File Structure

```
mariadb/
├── Dockerfile                    # Container definition
├── run_docker_tests.sh          # Simple test runner
├── run_advanced_docker_tests.sh # Advanced test runner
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