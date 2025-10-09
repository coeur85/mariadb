#!/bin/bash
# Complete PMM Setup with Auto-Registration
# This script sets up everything needed for PMM table statistics

echo "🚀 Complete PMM Setup for MariaDB Table Statistics"
echo "================================================="

# Configuration
PMM_UI="http://localhost:8080"
PMM_USER="admin"
PMM_PASS="admin"

echo "📋 Checking services status..."
if ! sudo docker compose ps | grep -q "Up"; then
    echo "⚠️  Starting services..."
    sudo docker compose up -d
fi

echo "⏳ Waiting for services to be fully ready..."
sleep 30

# Check if services are healthy
echo "🔍 Verifying service health..."
PMM_HEALTHY=$(sudo docker inspect pmm-server --format='{{.State.Health.Status}}' 2>/dev/null || echo "unknown")
MARIADB_HEALTHY=$(sudo docker exec mariadb1 mariadb -u root -p123 -e "SELECT 1;" &>/dev/null && echo "healthy" || echo "unhealthy")

echo "   PMM Server: $PMM_HEALTHY"
echo "   MariaDB: $MARIADB_HEALTHY"

if [ "$PMM_HEALTHY" = "healthy" ] && [ "$MARIADB_HEALTHY" = "healthy" ]; then
    echo "✅ All services are healthy"
else
    echo "⚠️  Some services may need more time to start"
fi

echo ""
echo "🎯 PMM MariaDB Registration Instructions"
echo "========================================"
echo ""
echo "1. 🌐 Open PMM Web UI: $PMM_UI"
echo "   Username: $PMM_USER"
echo "   Password: $PMM_PASS"
echo ""
echo "2. 📝 Navigate to: Configuration → Inventory"
echo ""
echo "3. ➕ Click: 'Add Service' → 'MySQL'"
echo ""
echo "4. 🔧 Fill in the connection details:"
echo "   - Service Name: mariadb-monitoring"
echo "   - Host: mariadb1" 
echo "   - Port: 3306"
echo "   - Username: root"
echo "   - Password: 123"
echo ""
echo "5. ⚙️ CRITICAL - Advanced Settings:"
echo "   ✅ Enable 'Query Analytics'"
echo "   ✅ Select 'Performance Schema' as source"
echo "   ✅ Enable 'Table Statistics'"
echo "   ✅ Set 'Table Statistics Limit' to: 5000"
echo "   ✅ Enable 'User Statistics'"
echo ""
echo "6. 💾 Click 'Add Service'"
echo ""

# Verify MariaDB configuration
echo "🔧 MariaDB Configuration Status:"
/home/magdi/mariadb/mariadb_setup/pmm-table-stats-check.sh | tail -n +3

echo ""
echo "📊 Current Database Activity:"
sudo docker exec mariadb1 mariadb -u root -p123 -e "
SELECT 
    t.table_schema as 'Database',
    t.table_name as 'Table',
    ROUND(((t.data_length + t.index_length) / 1024 / 1024), 2) as 'Size_MB',
    t.table_rows as 'Rows'
FROM information_schema.tables t 
WHERE t.table_schema NOT IN ('information_schema', 'performance_schema', 'mysql', 'sys')
    AND (t.data_length + t.index_length) > 0
ORDER BY (t.data_length + t.index_length) DESC;
" 2>/dev/null

echo ""
echo "⏰ After Registration:"
echo "   1. Wait 2-3 minutes for data collection"
echo "   2. Navigate to: MySQL → MySQL Table Details"
echo "   3. Verify data appears in all panels"
echo ""
echo "🎮 Generate Test Data:"
echo "   sudo docker run --rm -e DB_NAME=sales_db --name sales_test --network mariadb_app_network mariadb-tester"
echo ""
echo "🔍 Troubleshooting Scripts:"
echo "   ./mariadb_setup/verify-query-response-time.sh"
echo "   ./mariadb_setup/pmm-table-stats-check.sh"
echo ""
echo "✅ Setup complete! Follow the registration steps above."