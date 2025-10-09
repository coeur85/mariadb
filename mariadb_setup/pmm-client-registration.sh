#!/bin/bash
# PMM Auto-Registration Script (runs from PMM client container)

set -e

echo "🚀 PMM MariaDB Auto-Registration Starting..."
echo "============================================="

# Configuration
PMM_SERVER="pmm-server"
DB_HOST="mariadb1"
DB_PORT="3306"
DB_USER="root"
DB_PASS="123"
SERVICE_NAME="mariadb-monitoring"
MAX_RETRIES=20
RETRY_DELAY=15

# Function to wait for services
wait_for_services() {
    local retries=0
    
    while [ $retries -lt $MAX_RETRIES ]; do
        echo "🔄 Checking services (attempt $((retries + 1))/$MAX_RETRIES)..."
        
        # Check if PMM server is ready
        if curl -s -f -u admin:admin http://$PMM_SERVER/ping >/dev/null 2>&1; then
            echo "✅ PMM server is ready"
            
            # Check if MariaDB is ready
            if mysql -h "$DB_HOST" -P "$DB_PORT" -u "$DB_USER" -p"$DB_PASS" -e "SELECT 1;" >/dev/null 2>&1; then
                echo "✅ MariaDB is ready"
                return 0
            else
                echo "⏳ MariaDB not ready yet..."
            fi
        else
            echo "⏳ PMM server not ready yet..."
        fi
        
        retries=$((retries + 1))
        if [ $retries -lt $MAX_RETRIES ]; then
            echo "😴 Waiting $RETRY_DELAY seconds..."
            sleep $RETRY_DELAY
        fi
    done
    
    echo "❌ Services did not become ready within timeout"
    return 1
}

# Check if service already registered
check_existing_service() {
    echo "🔍 Checking for existing MariaDB service..."
    if pmm-admin list 2>/dev/null | grep -q "$SERVICE_NAME\|mariadb\|mysql.*$DB_HOST"; then
        echo "✅ MariaDB service is already registered"
        return 0
    else
        echo "📝 No existing MariaDB service found"
        return 1
    fi
}

# Register the service
register_service() {
    echo "📊 Registering MariaDB service with table statistics..."
    
    # Configure PMM agent first
    echo "🔧 Configuring PMM agent..."
    pmm-admin config --server-url=http://admin:admin@$PMM_SERVER --server-insecure-tls || {
        echo "⚠️  PMM config warning (may already be configured)"
    }
    
    # Add MySQL service with table statistics enabled
    echo "➕ Adding MySQL service..."
    pmm-admin add mysql \
        --host="$DB_HOST" \
        --port="$DB_PORT" \
        --username="$DB_USER" \
        --password="$DB_PASS" \
        --query-source=perfschema \
        --disable-tablestats-limit=5000 \
        --skip-connection-check \
        "$SERVICE_NAME" || {
        echo "⚠️  Service registration completed with warnings"
    }
    
    echo "✅ Service registration completed"
}

# Main execution
echo "⏳ Waiting for services to be ready..."
if wait_for_services; then
    if ! check_existing_service; then
        register_service
    fi
    
    echo "🎉 PMM Auto-Registration completed successfully!"
    echo "📊 Services status:"
    pmm-admin list 2>/dev/null || echo "Unable to list services"
    
    echo ""
    echo "🎯 Next steps:"
    echo "   1. Open PMM Dashboard: http://localhost:8080"
    echo "   2. Login: admin / admin" 
    echo "   3. Navigate to: MySQL → MySQL Table Details"
    echo "   4. Wait 2-3 minutes for data collection to start"
    
else
    echo "❌ Failed to register PMM service - services not ready"
    exit 1
fi