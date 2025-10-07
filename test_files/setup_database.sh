#!/bin/bash

# MariaDB Database Setup Script
# This script creates the database and table for performance testing

# Database configuration
DB_NAME="${DB_NAME:-performance_test}"
DB_USER="${DB_USER:-root}"
DB_PASS="${DB_PASS:-123}"
DB_HOST="${DB_HOST:-127.0.0.1}"
DB_PORT="${DB_PORT:-3306}"

echo "Setting up MariaDB database for performance testing..."

# Create database and table
mysql -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" << EOF
CREATE DATABASE IF NOT EXISTS $DB_NAME;
USE $DB_NAME;

CREATE TABLE IF NOT EXISTS transactions (
    transaction_id INT AUTO_INCREMENT PRIMARY KEY,
    product_name VARCHAR(100),
    quantity INT,
    price DECIMAL(10,2),
    transaction_date DATETIME,
    INDEX idx_product_name (product_name),
    INDEX idx_transaction_date (transaction_date),
    INDEX idx_price (price)
);

-- Enable performance optimizations
SET GLOBAL innodb_buffer_pool_size = 1073741824; -- 1GB
SET GLOBAL innodb_log_file_size = 268435456; -- 256MB
SET GLOBAL innodb_flush_log_at_trx_commit = 2;
SET GLOBAL sync_binlog = 0;
SET GLOBAL innodb_doublewrite = 0;

SHOW TABLES;
DESCRIBE transactions;
EOF

echo "Database setup completed!"
echo "Database: $DB_NAME"
echo "Table: transactions created with indexes for better performance"