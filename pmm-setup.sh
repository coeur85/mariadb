#!/bin/bash

# Start PMM Server in background
/opt/entrypoint.sh &

# Wait for PMM Server to be ready
echo "Waiting for PMM Server to start..."
sleep 60

# Check if PMM Server is running
while ! curl -s http://localhost > /dev/null; do
    echo "Still waiting for PMM Server..."
    sleep 10
done

echo "PMM Server is ready!"
echo "Web UI available at: http://localhost (admin/admin)"
echo "HTTPS UI available at: https://localhost (admin/admin)"

# Keep the container running
wait