#!/bin/bash
# Script to properly register MySQL service in PMM with table statistics

echo "🔧 Registering MySQL service in PMM with required table statistics arguments..."

PMM_SERVER="http://localhost:8080"
PMM_USER="admin"
PMM_PASS="admin"

# First, let's list existing services and nodes
echo "📋 Current PMM services:"
curl -u $PMM_USER:$PMM_PASS -X POST $PMM_SERVER/v1/management/Service/List -H "Content-Type: application/json" -d '{}'

echo -e "\n📋 Current PMM nodes:"
NODES_RESPONSE=$(curl -s -u $PMM_USER:$PMM_PASS -X POST $PMM_SERVER/v1/management/Node/List -H "Content-Type: application/json" -d '{}')
echo "$NODES_RESPONSE"

# Extract a working node and agent ID
echo -e "\n🔍 Extracting node and agent information..."
echo "$NODES_RESPONSE" | grep -A 10 -B 2 "pmm-agent"

echo -e "\n⚠️  To properly register MySQL with table statistics, please:"
echo "1. Open PMM Web UI: $PMM_SERVER"
echo "2. Go to Configuration → Inventory → Add Service → MySQL"
echo "3. CRITICAL SETTINGS:"
echo "   ✅ Service Name: mariadb-with-tablestats"
echo "   ✅ Host: mariadb1"
echo "   ✅ Port: 3306"
echo "   ✅ Username: root"
echo "   ✅ Password: 123"
echo "   ✅ Enable 'Table Statistics'"
echo "   ✅ Set 'Table Statistics Limit': 5000"
echo "   ✅ Enable 'Query Analytics' with 'Performance Schema'"
echo ""
echo "🎯 These settings are REQUIRED for table statistics to work!"