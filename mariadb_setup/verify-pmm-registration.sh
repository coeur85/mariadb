#!/bin/bash
# Verify PMM Service Registration and Table Statistics

echo "=== PMM Service Registration Verification ==="
echo

PMM_SERVER="http://localhost:8080"
PMM_USER="admin" 
PMM_PASS="admin"

# Check if PMM server is accessible
echo "🔍 Checking PMM server accessibility..."
if curl -s -u $PMM_USER:$PMM_PASS $PMM_SERVER/ping > /dev/null; then
    echo "✅ PMM server is accessible"
else
    echo "❌ PMM server is not accessible"
    exit 1
fi

echo

# Check PMM services via API
echo "📋 Checking registered services..."
SERVICES_RESPONSE=$(curl -s -u $PMM_USER:$PMM_PASS -X POST \
    $PMM_SERVER/v1/management/Service/List \
    -H "Content-Type: application/json" \
    -d '{}' 2>/dev/null)

if echo "$SERVICES_RESPONSE" | grep -q "mariadb"; then
    echo "✅ MariaDB service is registered"
    echo "Service details:"
    echo "$SERVICES_RESPONSE" | grep -A 10 -B 5 "mariadb"
else
    echo "⚠️  MariaDB service not found in registered services"
    echo "Please register manually via web UI as instructed"
fi

echo
echo "🔍 Current MariaDB table statistics:"
/home/magdi/mariadb/mariadb_setup/pmm-table-stats-check.sh

echo
echo "🎯 Next Steps:"
echo "1. If service is registered, wait 2-3 minutes for data collection"
echo "2. Access PMM Dashboard: $PMM_SERVER"
echo "3. Navigate to: MySQL → MySQL Table Details"
echo "4. If still 'No data', ensure:"
echo "   ✅ Table statistics are enabled for the service"
echo "   ✅ Table statistics limit is set to 2000+"
echo "   ✅ Performance Schema is enabled"
echo "   ✅ Wait sufficient time for metrics collection"