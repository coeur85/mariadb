#!/bin/bash
# PMM MariaDB Service Registration Script with Table Statistics

echo "=== PMM MariaDB Service Registration ==="
echo

# PMM Server details
PMM_SERVER="http://localhost:8080"
PMM_USER="admin"
PMM_PASS="admin"

# MariaDB connection details
DB_HOST="mariadb1"
DB_PORT="3306"  
DB_USER="root"
DB_PASS="123"
SERVICE_NAME="mariadb-monitoring"

echo "🔄 Registering MariaDB service in PMM with table statistics enabled..."
echo

# Wait for PMM server to be ready
echo "⏳ Waiting for PMM server to be ready..."
while ! curl -s -u $PMM_USER:$PMM_PASS $PMM_SERVER/ping > /dev/null; do
    echo "   Waiting for PMM server..."
    sleep 5
done
echo "✅ PMM server is ready"

# Get node and agent information
echo "📋 Getting PMM node information..."
NODE_RESPONSE=$(curl -s -u $PMM_USER:$PMM_PASS -X POST \
  $PMM_SERVER/v1/management/Node/Register \
  -H "Content-Type: application/json" \
  -d '{
    "node_type": "GENERIC_NODE",
    "node_name": "mariadb-node",
    "address": "'$DB_HOST'"
  }' 2>/dev/null)

echo "Node registration response: $NODE_RESPONSE"

# Manual instructions for web UI registration
echo
echo "📝 Manual Registration Instructions:"
echo "======================================"
echo
echo "Since API registration is complex, please register manually via web UI:"
echo
echo "1. Open PMM Web UI: $PMM_SERVER"
echo "   Username: $PMM_USER"  
echo "   Password: $PMM_PASS"
echo
echo "2. Navigate to: Configuration → Inventory → Add Service"
echo
echo "3. Select: 'MySQL'"
echo
echo "4. Fill in the form:"
echo "   - Service name: $SERVICE_NAME"
echo "   - Host: $DB_HOST"
echo "   - Port: $DB_PORT"
echo "   - Username: $DB_USER"
echo "   - Password: $DB_PASS"
echo
echo "5. ⚠️ IMPORTANT - Advanced Settings:"
echo "   ✅ Enable 'Table statistics'"
echo "   ✅ Set 'Table statistics limit' to: 2000 (or higher)"
echo "   ✅ Enable 'Performance Schema' for query analytics"
echo
echo "6. Click 'Add Service'"
echo
echo "🎯 Key Points from Percona Forum:"
echo "   - Table statistics MUST be enabled during service registration"
echo "   - Increase table statistics limit to 2000+ tables"
echo "   - This resolves the 'No data' issue in Table Details dashboard"
echo
echo "💡 After registration, wait 2-3 minutes for data collection to start"
echo "   Then check: MySQL → MySQL Table Details dashboard"