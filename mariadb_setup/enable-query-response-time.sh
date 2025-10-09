#!/bin/bash
# Enable Query Response Time Plugin for MariaDB

echo "🔧 Enabling MariaDB Query Response Time Plugin..."

# Check if MariaDB is running
if ! sudo docker exec mariadb1 mariadb -u root -p123 -e "SELECT 1;" &>/dev/null; then
    echo "❌ MariaDB container is not running"
    echo "   Run: sudo docker compose up -d"
    exit 1
fi

echo "✅ MariaDB container is running"

# Install QUERY_RESPONSE_TIME plugin
echo "📦 Installing QUERY_RESPONSE_TIME plugin..."
sudo docker exec mariadb1 mariadb -u root -p123 -e "INSTALL SONAME 'query_response_time';" 2>/dev/null || echo "Plugin already installed"

# Enable query_response_time_stats
echo "⚙️  Enabling query_response_time_stats..."
sudo docker exec mariadb1 mariadb -u root -p123 -e "SET GLOBAL query_response_time_stats = ON;"

# Verify configuration
echo "🔍 Verifying configuration..."
PLUGIN_STATUS=$(sudo docker exec mariadb1 mariadb -u root -p123 -e "SELECT COUNT(*) FROM information_schema.plugins WHERE plugin_name = 'QUERY_RESPONSE_TIME' AND plugin_status = 'ACTIVE';" 2>/dev/null | tail -n1)
STATS_STATUS=$(sudo docker exec mariadb1 mariadb -u root -p123 -e "SELECT @@query_response_time_stats;" 2>/dev/null | tail -n1)

if [ "$PLUGIN_STATUS" = "1" ] && [ "$STATS_STATUS" = "1" ]; then
    echo "✅ Query Response Time plugin is active and stats are enabled"
else
    echo "⚠️  Plugin status: $PLUGIN_STATUS, Stats status: $STATS_STATUS"
fi

echo "🎯 Query Response Time plugin configuration completed!"