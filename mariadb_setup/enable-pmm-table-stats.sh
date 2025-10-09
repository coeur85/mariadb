#!/bin/bash
# Enable PMM Table Statistics for MariaDB

echo "📊 Enabling PMM Table Statistics for MariaDB..."

PMM_SERVER="http://localhost:8080"
PMM_USER="admin"
PMM_PASS="admin"

# Check if PMM server is accessible
if ! curl -s -u $PMM_USER:$PMM_PASS $PMM_SERVER/ping > /dev/null; then
    echo "❌ PMM server is not accessible at $PMM_SERVER"
    echo "   Run: sudo docker compose up -d"
    exit 1
fi

echo "✅ PMM server is accessible"

echo ""
echo "📝 PMM Table Statistics Setup Instructions:"
echo "=========================================="
echo ""
echo "1. Open PMM Web UI: $PMM_SERVER"
echo "   Username: $PMM_USER"  
echo "   Password: $PMM_PASS"
echo ""
echo "2. Navigate to: Configuration → Inventory"
echo ""
echo "3. Click: 'Add Service' → 'MySQL'"
echo ""
echo "4. Fill in connection details:"
echo "   - Service name: mariadb-monitoring"
echo "   - Host: mariadb1"
echo "   - Port: 3306"
echo "   - Username: root"
echo "   - Password: 123"
echo ""
echo "5. ⚠️ CRITICAL - Advanced Settings:"
echo "   ✅ Enable 'Query Analytics' with 'Performance Schema'"
echo "   ✅ Enable 'Table Statistics'"
echo "   ✅ Set 'Table Statistics Limit' to: 5000"
echo "   ✅ Enable 'User Statistics'"
echo ""
echo "6. Click 'Add Service'"
echo ""
echo "🎯 After registration:"
echo "   - Wait 2-3 minutes for data collection"
echo "   - Navigate to: MySQL → MySQL Table Details"
echo "   - Verify data appears in table statistics panels"
echo ""
echo "✅ PMM Table Statistics setup instructions provided!"