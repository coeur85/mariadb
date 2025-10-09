#!/bin/bash
# Script to verify Query Response Time plugin configuration in MariaDB

echo "=== MariaDB Query Response Time Configuration Verification ==="
echo

# Check if MariaDB is running
if ! sudo docker exec mariadb1 mariadb -u root -p123 -e "SELECT 1;" &>/dev/null; then
    echo "❌ MariaDB container is not running or not accessible"
    echo "   Run: sudo docker compose up -d"
    exit 1
fi

echo "✅ MariaDB container is running"
echo

# Check plugin status
echo "📊 Query Response Time Plugin Status:"
sudo docker exec mariadb1 mariadb -u root -p123 -e "
SELECT 
    CASE 
        WHEN COUNT(*) > 0 THEN '✅ INSTALLED' 
        ELSE '❌ NOT INSTALLED' 
    END AS 'Plugin Status'
FROM information_schema.plugins 
WHERE plugin_name = 'QUERY_RESPONSE_TIME' AND plugin_status = 'ACTIVE';
" 2>/dev/null

echo

# Check configuration variables
echo "⚙️  Configuration Variables:"
sudo docker exec mariadb1 mariadb -u root -p123 -e "
SELECT 
    variable_name as 'Variable',
    value as 'Value',
    CASE 
        WHEN variable_name = 'query_response_time_stats' AND value = 'ON' THEN '✅'
        WHEN variable_name = 'query_response_time_stats' AND value = 'OFF' THEN '❌'
        ELSE '✅'
    END as 'Status'
FROM information_schema.global_variables 
WHERE variable_name LIKE 'query_response_time%'
ORDER BY variable_name;
" 2>/dev/null

echo

# Check if data is being collected
echo "📈 Query Response Time Data Collection:"
QUERY_COUNT=$(sudo docker exec mariadb1 mariadb -u root -p123 -e "
SELECT COALESCE(SUM(COUNT), 0) FROM information_schema.query_response_time;
" 2>/dev/null | tail -n 1)

if [ "$QUERY_COUNT" -gt 0 ]; then
    echo "✅ Data is being collected ($QUERY_COUNT total queries recorded)"
    echo
    echo "📊 Current Query Response Time Distribution:"
    sudo docker exec mariadb1 mariadb -u root -p123 -e "
    SELECT 
        CONCAT(TIME, 's') as 'Response Time Range',
        COUNT as 'Query Count',
        CONCAT(ROUND(TOTAL, 4), 's') as 'Total Time'
    FROM information_schema.query_response_time 
    WHERE COUNT > 0 
    ORDER BY TIME;
    " 2>/dev/null
else
    echo "⚠️  No query data collected yet. Run some queries to generate data."
fi

echo
echo "🔗 PMM Dashboard Access:"
echo "   URL: http://localhost:8080"
echo "   Login: admin / admin"
echo
echo "💡 To generate test data, run:"
echo "   sudo docker run --rm --network mariadb_app_network mariadb-tester"
echo