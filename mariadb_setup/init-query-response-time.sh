#!/bin/bash
# Initialize QUERY_RESPONSE_TIME plugin on startup

echo "Installing QUERY_RESPONSE_TIME plugin..."
mariadb -u root -p${MYSQL_ROOT_PASSWORD} -e "INSTALL SONAME 'query_response_time';" 2>/dev/null || echo "Plugin already installed"

echo "Enabling query_response_time_stats..."
mariadb -u root -p${MYSQL_ROOT_PASSWORD} -e "SET GLOBAL query_response_time_stats = ON;" 2>/dev/null || echo "Stats already enabled"

echo "QUERY_RESPONSE_TIME plugin initialization completed."