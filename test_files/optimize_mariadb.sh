#!/bin/bash

# MariaDB Configuration Optimizer
# Optimizes MariaDB settings for high-performance testing

# Configuration
DB_USER="${DB_USER:-root}"
DB_PASS="${DB_PASS:-123}"
DB_HOST="${DB_HOST:-127.0.0.1}"
DB_PORT="${DB_PORT:-3306}"

echo "MariaDB Performance Configuration Optimizer"
echo "=========================================="

# Function to get current system resources
get_system_info() {
    echo "Detecting system resources..."
    
    # Get total RAM in GB
    total_ram_kb=$(grep MemTotal /proc/meminfo | awk '{print $2}')
    total_ram_gb=$((total_ram_kb / 1024 / 1024))
    
    # Get CPU cores
    cpu_cores=$(nproc)
    
    # Get available disk space for MariaDB data directory
    data_dir=$(mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -s -N -e "SHOW VARIABLES LIKE 'datadir';" | awk '{print $2}')
    disk_space_gb=$(df -BG "$data_dir" | tail -1 | awk '{print $4}' | sed 's/G//')
    
    echo "System Information:"
    echo "  Total RAM: ${total_ram_gb}GB"
    echo "  CPU Cores: $cpu_cores"
    echo "  Available Disk Space: ${disk_space_gb}GB"
    echo "  MariaDB Data Directory: $data_dir"
    
    # Export for use in optimization
    export TOTAL_RAM_GB=$total_ram_gb
    export CPU_CORES=$cpu_cores
    export DISK_SPACE_GB=$disk_space_gb
}

# Function to apply performance optimizations
apply_optimizations() {
    echo ""
    echo "Applying performance optimizations..."
    
    # Calculate optimal values based on system resources
    innodb_buffer_pool_size=$((TOTAL_RAM_GB * 1024 * 1024 * 1024 * 70 / 100))  # 70% of RAM
    innodb_log_file_size=$((innodb_buffer_pool_size / 4))  # 25% of buffer pool
    max_connections=$((CPU_CORES * 50))  # 50 connections per core
    
    # Apply optimizations
    mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" << EOF
-- InnoDB Buffer Pool (most important for performance)
SET GLOBAL innodb_buffer_pool_size = $innodb_buffer_pool_size;

-- InnoDB Log Settings
SET GLOBAL innodb_log_file_size = $innodb_log_file_size;
SET GLOBAL innodb_log_buffer_size = 67108864; -- 64MB
SET GLOBAL innodb_flush_log_at_trx_commit = 2; -- Better performance, slight durability trade-off

-- Connection Settings
SET GLOBAL max_connections = $max_connections;
SET GLOBAL max_connect_errors = 100000;

-- Query Cache (if available)
SET GLOBAL query_cache_size = 134217728; -- 128MB
SET GLOBAL query_cache_type = ON;

-- Thread Settings
SET GLOBAL thread_cache_size = $CPU_CORES;
SET GLOBAL thread_handling = 'pool-of-threads';

-- InnoDB Performance Settings
SET GLOBAL innodb_flush_method = 'O_DIRECT';
SET GLOBAL innodb_file_per_table = ON;
SET GLOBAL innodb_read_io_threads = $CPU_CORES;
SET GLOBAL innodb_write_io_threads = $CPU_CORES;

-- Temporary Table Settings
SET GLOBAL tmp_table_size = 134217728; -- 128MB
SET GLOBAL max_heap_table_size = 134217728; -- 128MB

-- MyISAM Settings (if used)
SET GLOBAL key_buffer_size = 67108864; -- 64MB

-- Disable binary logging for testing (better performance)
SET GLOBAL sql_log_bin = OFF;

-- Optimize for bulk operations
SET GLOBAL innodb_autoinc_lock_mode = 2;
SET GLOBAL innodb_doublewrite = OFF; -- Disable for testing only
SET GLOBAL sync_binlog = 0; -- Disable for testing only

-- Sort and join buffer sizes
SET GLOBAL sort_buffer_size = 2097152; -- 2MB
SET GLOBAL join_buffer_size = 2097152; -- 2MB
SET GLOBAL read_buffer_size = 131072; -- 128KB
SET GLOBAL read_rnd_buffer_size = 262144; -- 256KB

SHOW VARIABLES LIKE 'innodb_buffer_pool_size';
SHOW VARIABLES LIKE 'max_connections';
SHOW VARIABLES LIKE 'innodb_log_file_size';
EOF

    if [ $? -eq 0 ]; then
        echo "✓ Performance optimizations applied successfully"
    else
        echo "✗ Some optimizations may have failed (check MariaDB version compatibility)"
    fi
}

# Function to create optimized my.cnf configuration
create_mycnf_config() {
    echo ""
    echo "Creating optimized my.cnf configuration..."
    
    config_file="/tmp/mariadb_performance.cnf"
    
    cat > "$config_file" << EOF
[mysqld]
# Basic Settings
user = mysql
pid-file = /var/run/mysqld/mysqld.pid
socket = /var/run/mysqld/mysqld.sock
port = 3306
basedir = /usr
datadir = /var/lib/mysql
tmpdir = /tmp
lc-messages-dir = /usr/share/mysql

# Network Settings
bind-address = 127.0.0.1
max_connections = $((CPU_CORES * 50))
max_connect_errors = 100000
max_allowed_packet = 1073741824

# InnoDB Settings (Primary Storage Engine)
default-storage-engine = InnoDB
innodb_buffer_pool_size = $((TOTAL_RAM_GB * 1024 * 1024 * 1024 * 70 / 100))
innodb_log_file_size = 268435456
innodb_log_buffer_size = 67108864
innodb_flush_log_at_trx_commit = 2
innodb_flush_method = O_DIRECT
innodb_file_per_table = 1
innodb_read_io_threads = $CPU_CORES
innodb_write_io_threads = $CPU_CORES
innodb_io_capacity = 2000
innodb_io_capacity_max = 4000
innodb_autoinc_lock_mode = 2

# Performance Settings for Testing (NOT for production)
innodb_doublewrite = 0
sync_binlog = 0
innodb_checksums = 0
innodb_support_xa = 0

# Query Cache
query_cache_type = 1
query_cache_size = 134217728
query_cache_limit = 2097152

# Thread Settings
thread_cache_size = $CPU_CORES
thread_handling = pool-of-threads

# Memory Settings
tmp_table_size = 134217728
max_heap_table_size = 134217728
sort_buffer_size = 2097152
join_buffer_size = 2097152
read_buffer_size = 131072
read_rnd_buffer_size = 262144

# MyISAM Settings
key_buffer_size = 67108864
myisam_sort_buffer_size = 67108864

# Logging (disable for performance testing)
log_error = /var/log/mysql/error.log
slow_query_log = 0
general_log = 0

# Binary Logging (disable for performance testing)
log_bin = 
binlog_format = row
expire_logs_days = 0

[mysql]
default-character-set = utf8mb4

[client]
default-character-set = utf8mb4
EOF

    echo "Optimized configuration saved to: $config_file"
    echo ""
    echo "To apply this configuration:"
    echo "1. Stop MariaDB: sudo systemctl stop mariadb"
    echo "2. Backup current config: sudo cp /etc/mysql/my.cnf /etc/mysql/my.cnf.backup"
    echo "3. Copy new config: sudo cp $config_file /etc/mysql/my.cnf"
    echo "4. Start MariaDB: sudo systemctl start mariadb"
    echo ""
    echo "WARNING: This configuration is optimized for performance testing only!"
    echo "Do NOT use in production as it disables important safety features."
}

# Function to show current MariaDB status
show_current_status() {
    echo ""
    echo "Current MariaDB Configuration:"
    echo "=============================="
    
    mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -e "
    SELECT 'Buffer Pool Size' as setting, @@innodb_buffer_pool_size / 1024 / 1024 as 'Value (MB)';
    SELECT 'Max Connections' as setting, @@max_connections as 'Value (MB)';
    SELECT 'Log File Size' as setting, @@innodb_log_file_size / 1024 / 1024 as 'Value (MB)';
    SELECT 'Query Cache Size' as setting, @@query_cache_size / 1024 / 1024 as 'Value (MB)';
    SELECT 'Thread Cache Size' as setting, @@thread_cache_size as 'Value (MB)';
    
    SHOW GLOBAL STATUS LIKE 'Uptime';
    SHOW GLOBAL STATUS LIKE 'Threads_connected';
    SHOW GLOBAL STATUS LIKE 'Threads_running';
    SHOW GLOBAL STATUS LIKE 'Qcache_hits';
    SHOW GLOBAL STATUS LIKE 'Qcache_inserts';
    "
}

# Main execution
echo "Checking MariaDB connection..."
if ! mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" -e "SELECT 1;" &>/dev/null; then
    echo "✗ Cannot connect to MariaDB. Please check your configuration."
    exit 1
fi

echo "✓ MariaDB connection successful"

get_system_info
show_current_status

echo ""
echo "Optimization Options:"
echo "1. Apply runtime optimizations (temporary)"
echo "2. Generate optimized my.cnf file"
echo "3. Both"
echo "4. Show current status only"

read -p "Select option (1-4): " choice

case $choice in
    1)
        apply_optimizations
        ;;
    2)
        create_mycnf_config
        ;;
    3)
        apply_optimizations
        create_mycnf_config
        ;;
    4)
        echo "Current status displayed above."
        ;;
    *)
        echo "Invalid option selected."
        exit 1
        ;;
esac

echo ""
echo "Optimization complete! You can now run the performance tests."