#!/bin/bash
# PMM Table Statistics Troubleshooting Script

echo "=== PMM Table Statistics Configuration Verification ==="
echo

# Check if MariaDB is running
if ! sudo docker exec mariadb1 mariadb -u root -p123 -e "SELECT 1;" &>/dev/null; then
    echo "❌ MariaDB container is not running or not accessible"
    echo "   Run: sudo docker compose up -d"
    exit 1
fi

echo "✅ MariaDB container is running"
echo

# Check userstat configuration
echo "📊 UserStat Configuration:"
sudo docker exec mariadb1 mariadb -u root -p123 -e "
SELECT 
    CASE 
        WHEN @@userstat = 1 THEN '✅ ENABLED' 
        ELSE '❌ DISABLED' 
    END as 'UserStat Status';
" 2>/dev/null

echo

# Check table statistics availability
echo "📈 Table Statistics Summary:"
sudo docker exec mariadb1 mariadb -u root -p123 -e "
SELECT 
    COUNT(*) as 'Total Tables with Stats',
    SUM(rows_read) as 'Total Rows Read',
    SUM(rows_changed) as 'Total Rows Changed',
    SUM(pages_accessed) as 'Total Pages Accessed'
FROM information_schema.table_statistics;
" 2>/dev/null

echo

# Show largest tables by size and activity
echo "🗂️  Largest Tables by Size:"
sudo docker exec mariadb1 mariadb -u root -p123 -e "
SELECT 
    t.table_schema as 'Database',
    t.table_name as 'Table', 
    ROUND(((t.data_length + t.index_length) / 1024 / 1024), 2) as 'Size_MB',
    t.table_rows as 'Est_Rows'
FROM information_schema.tables t 
WHERE t.table_schema NOT IN ('information_schema', 'performance_schema', 'mysql', 'sys')
ORDER BY (t.data_length + t.index_length) DESC 
LIMIT 5;
" 2>/dev/null

echo

# Show most active tables
echo "🔥 Most Active Tables (by total activity):"
sudo docker exec mariadb1 mariadb -u root -p123 -e "
SELECT 
    table_schema as 'Database',
    table_name as 'Table',
    FORMAT(rows_read, 0) as 'Reads',
    FORMAT(rows_changed, 0) as 'Changes',
    FORMAT(rows_read + rows_changed, 0) as 'Total_Activity'
FROM information_schema.table_statistics 
ORDER BY (rows_read + rows_changed) DESC 
LIMIT 5;
" 2>/dev/null

echo

# Check user statistics
echo "👤 User Activity Summary:"
sudo docker exec mariadb1 mariadb -u root -p123 -e "
SELECT 
    user as 'User',
    total_connections as 'Connections',
    FORMAT(rows_read, 0) as 'Rows_Read',
    FORMAT(rows_sent, 0) as 'Rows_Sent',
    select_commands as 'SELECT_Commands',
    update_commands as 'UPDATE_Commands'
FROM information_schema.user_statistics;
" 2>/dev/null

echo

# PMM specific checks
echo "🔍 PMM Integration Status:"
echo "   📊 UserStat: $(sudo docker exec mariadb1 mariadb -u root -p123 -e 'SELECT @@userstat;' 2>/dev/null | tail -n1)"
echo "   📈 Query Response Time: $(sudo docker exec mariadb1 mariadb -u root -p123 -e 'SELECT @@query_response_time_stats;' 2>/dev/null | tail -n1)"
echo "   📋 Performance Schema: $(sudo docker exec mariadb1 mariadb -u root -p123 -e 'SELECT @@performance_schema;' 2>/dev/null | tail -n1)"

echo
echo "🎯 Expected PMM Dashboard Data:"
echo "   ✅ Table Details panels should show data for tables with activity"
echo "   ✅ Query Response Time panels should display query performance"
echo "   ✅ User statistics should be visible in user dashboards"

echo
echo "🔗 PMM Dashboard Access:"
echo "   URL: http://localhost:8080"
echo "   Login: admin / admin"
echo "   Navigate to: MySQL → MySQL Table Details"

echo
echo "💡 If PMM still shows 'No data':"
echo "   1. Wait 1-2 minutes for PMM to collect new metrics"
echo "   2. Refresh the PMM dashboard"
echo "   3. Check that the correct time range is selected"
echo "   4. Generate more activity with: sudo docker run --rm --network mariadb_app_network mariadb-tester"