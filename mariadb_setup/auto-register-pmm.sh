#!/bin/bash
# Automated PMM MariaDB Service Registration Script
# This script runs automatically when docker-compose starts

set -e

echo "🚀 Starting automated PMM MariaDB service registration..."
echo "================================================"

# Configuration
PMM_SERVER="pmm-server"
PMM_PORT="80"
PMM_USER="admin"
PMM_PASS="admin"
DB_HOST="mariadb1"
DB_PORT="3306"
DB_USER="root"
DB_PASS="123"
SERVICE_NAME="mariadb-monitoring"
MAX_RETRIES=20
RETRY_DELAY=10

# Function to check if service is responding
check_service() {
    local host=$1
    local port=$2
    local service_name=$3
    
    echo "🔍 Checking $service_name at $host:$port..."
    if nc -z "$host" "$port" 2>/dev/null; then
        echo "✅ $service_name is responding"
        return 0
    else
        echo "⏳ $service_name not ready yet..."
        return 1
    fi
}

# Function to check PMM server readiness
check_pmm_ready() {
    echo "🔍 Checking PMM server readiness..."
    if curl -s -f -u "$PMM_USER:$PMM_PASS" "http://$PMM_SERVER:$PMM_PORT/ping" >/dev/null 2>&1; then
        echo "✅ PMM server is ready"
        return 0
    else
        echo "⏳ PMM server not ready yet..."
        return 1
    fi
}

# Function to check MariaDB readiness
check_mariadb_ready() {
    echo "🔍 Checking MariaDB readiness..."
    if mysql -h "$DB_HOST" -P "$DB_PORT" -u "$DB_USER" -p"$DB_PASS" -e "SELECT 1;" >/dev/null 2>&1; then
        echo "✅ MariaDB is ready"
        return 0
    else
        echo "⏳ MariaDB not ready yet..."
        return 1
    fi
}

# Function to check if service is already registered
check_service_registered() {
    echo "🔍 Checking if MariaDB service is already registered..."
    local response=$(curl -s -u "$PMM_USER:$PMM_PASS" \
        -X POST "http://$PMM_SERVER:$PMM_PORT/v1/management/Service/List" \
        -H "Content-Type: application/json" \
        -d '{}' 2>/dev/null)
    
    if echo "$response" | grep -q "mariadb.*$SERVICE_NAME\|$SERVICE_NAME.*mariadb"; then
        echo "✅ MariaDB service '$SERVICE_NAME' is already registered"
        return 0
    else
        echo "📝 MariaDB service '$SERVICE_NAME' not found, will register..."
        return 1
    fi
}

# Wait for services to be ready
echo "⏳ Waiting for services to be ready..."
for i in $(seq 1 $MAX_RETRIES); do
    echo "🔄 Attempt $i/$MAX_RETRIES"
    
    if check_service "$PMM_SERVER" "$PMM_PORT" "PMM Server" && \
       check_service "$DB_HOST" "$DB_PORT" "MariaDB" && \
       check_pmm_ready && \
       check_mariadb_ready; then
        echo "🎉 All services are ready!"
        break
    fi
    
    if [ $i -eq $MAX_RETRIES ]; then
        echo "❌ Services did not become ready within expected time"
        exit 1
    fi
    
    echo "😴 Waiting $RETRY_DELAY seconds before retry..."
    sleep $RETRY_DELAY
done

# Check if already registered
if check_service_registered; then
    echo "✅ Service already registered, skipping registration"
    exit 0
fi

# Register node and get agent ID
echo "📋 Registering PMM node..."
NODE_RESPONSE=$(curl -s -u "$PMM_USER:$PMM_PASS" \
    -X POST "http://$PMM_SERVER:$PMM_PORT/v1/management/Node/Register" \
    -H "Content-Type: application/json" \
    -d '{
        "node_type": "GENERIC_NODE",
        "node_name": "mariadb-auto-node",
        "address": "'$DB_HOST'"
    }' 2>/dev/null)

if echo "$NODE_RESPONSE" | grep -q "error"; then
    echo "⚠️  Node registration response: $NODE_RESPONSE"
    echo "📝 Node might already exist, continuing..."
fi

# Register the MySQL service using PMM API
echo "📊 Registering MariaDB service with table statistics enabled..."

# Get node list to find or create a node
echo "🔍 Finding available PMM node..."
NODE_LIST=$(curl -s -u "$PMM_USER:$PMM_PASS" \
    -X POST "http://$PMM_SERVER:$PMM_PORT/v1/management/Node/List" \
    -H "Content-Type: application/json" \
    -d '{}' 2>/dev/null)

# Extract node ID and agent ID from response
NODE_ID=$(echo "$NODE_RESPONSE" | sed -n 's/.*"node_id": *"\([^"]*\)".*/\1/p')
AGENT_ID=$(echo "$NODE_RESPONSE" | sed -n 's/.*"agent_id": *"\([^"]*\)".*/\1/p')

if [ -n "$NODE_ID" ] && [ -n "$AGENT_ID" ]; then
    echo "📋 Using Node ID: $NODE_ID"
    echo "🤖 Using Agent ID: $AGENT_ID"
    
    # Try to register MySQL service via API
    echo "➕ Adding MySQL service via PMM API..."
    SERVICE_RESPONSE=$(curl -s -u "$PMM_USER:$PMM_PASS" \
        -X POST "http://$PMM_SERVER:$PMM_PORT/v1/management/MySQL/Add" \
        -H "Content-Type: application/json" \
        -d '{
            "node_id": "'$NODE_ID'",
            "pmm_agent_id": "'$AGENT_ID'",
            "service_name": "'$SERVICE_NAME'",
            "address": "'$DB_HOST'",
            "port": '$DB_PORT',
            "username": "'$DB_USER'",
            "password": "'$DB_PASS'",
            "qan_mysql_perfschema": true,
            "tablestats": true,
            "disable_tablestats_limit": 5000,
            "skip_connection_check": true
        }' 2>/dev/null)
    
    if echo "$SERVICE_RESPONSE" | grep -q "error"; then
        echo "⚠️  Service registration response: $SERVICE_RESPONSE"
        echo "📝 Service might already exist or need manual setup"
    else
        echo "✅ MySQL service registered successfully!"
    fi
else
    echo "⚠️  Could not extract node/agent IDs from response"
    echo "📝 Response: $NODE_RESPONSE"
fi

echo ""
echo "📋 Registration Summary:"
echo "   Service Name: $SERVICE_NAME"
echo "   MariaDB Host: $DB_HOST:$DB_PORT"
echo "   Table Stats: Enabled (limit: 5000)"
echo "   Query Analytics: Performance Schema"

echo ""
echo "✅ PMM auto-registration script completed!"
echo "🎯 Access PMM Dashboard: http://localhost:8080 (admin/admin)"
echo "📊 Navigate to: MySQL → MySQL Table Details"
echo "⏰ Allow 2-3 minutes for metrics collection to start"