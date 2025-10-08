#!/bin/bash

echo "========================================="
echo "  Percona PMM Setup for MariaDB"
echo "========================================="

# Check if MariaDB container is running
if ! docker ps | grep -q "mariadb"; then
    echo "❌ MariaDB container not found. Please start your MariaDB container first."
    echo "Expected container name pattern: mariadb*"
    echo ""
    echo "Current running containers:"
    docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}"
    exit 1
fi

echo "✅ MariaDB container found"
echo ""

# Get MariaDB container name
MARIADB_CONTAINER=$(docker ps --format "{{.Names}}" | grep mariadb | head -1)
echo "📋 MariaDB container: $MARIADB_CONTAINER"

# Method 1: Using Docker Compose (Recommended)
echo ""
echo "Choose setup method:"
echo "1) Docker Compose (Recommended - easier to manage)"
echo "2) Standalone Docker containers"
read -p "Enter choice (1 or 2): " choice

case $choice in
    1)
        echo ""
        echo "🚀 Starting Percona PMM with Docker Compose..."
        docker-compose -f docker-compose-percona.yml up -d
        
        echo ""
        echo "⏳ Waiting for PMM Server to initialize..."
        sleep 60
        
        echo ""
        echo "🔧 Configuring MariaDB monitoring..."
        # Add MariaDB service to PMM
        docker exec pmm-client pmm-admin add mysql \
            --username=root \
            --password=123 \
            --host=host.docker.internal \
            --port=3306 \
            --service-name=mariadb-monitoring \
            mariadb-service 2>/dev/null || echo "Service might already exist"
        ;;
    2)
        echo ""
        echo "🏗️  Building Percona PMM image..."
        docker build -f Dockerfile.percona -t percona-pmm-custom .
        
        echo ""
        echo "🚀 Starting Percona PMM Server..."
        docker run -d \
            --name pmm-server-standalone \
            -p 8080:80 \
            -p 8443:443 \
            -v pmm-data-standalone:/srv \
            percona-pmm-custom
        
        echo ""
        echo "⏳ Waiting for PMM Server to initialize..."
        sleep 90
        
        echo ""
        echo "🚀 Starting PMM Client..."
        docker run -d \
            --name pmm-client-standalone \
            --link pmm-server-standalone:pmm-server \
            --link $MARIADB_CONTAINER:mariadb \
            percona/pmm-client:2 \
            pmm-agent setup --server-address=pmm-server --server-username=admin --server-password=admin --server-insecure-tls
        
        echo ""
        echo "🔧 Adding MariaDB monitoring..."
        docker exec pmm-client-standalone pmm-admin add mysql \
            --username=root \
            --password=123 \
            --host=mariadb \
            --port=3306 \
            --service-name=mariadb-monitoring \
            mariadb-service
        ;;
    *)
        echo "❌ Invalid choice. Exiting."
        exit 1
        ;;
esac

echo ""
echo "========================================="
echo "  🎉 Setup Complete!"
echo "========================================="
echo ""
echo "📊 Percona PMM Web Interface:"
echo "   HTTP:  http://localhost:8080"
echo "   HTTPS: https://localhost:8443"
echo ""
echo "🔐 Default Login Credentials:"
echo "   Username: admin"
echo "   Password: admin"
echo ""
echo "📋 Monitoring Services:"
echo "   - MariaDB Server: $MARIADB_CONTAINER"
echo "   - Service Name: mariadb-monitoring"
echo ""
echo "🔧 Useful Commands:"
if [ "$choice" = "1" ]; then
    echo "   Stop:    docker-compose -f docker-compose-percona.yml down"
    echo "   Logs:    docker-compose -f docker-compose-percona.yml logs -f"
    echo "   Status:  docker-compose -f docker-compose-percona.yml ps"
else
    echo "   Stop:    docker stop pmm-server-standalone pmm-client-standalone"
    echo "   Remove:  docker rm pmm-server-standalone pmm-client-standalone"
    echo "   Logs:    docker logs pmm-server-standalone"
fi
echo ""
echo "💡 Note: It may take a few more minutes for all metrics to appear in the UI."