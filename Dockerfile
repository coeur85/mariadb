FROM ubuntu:22.04

# Set environment variables
ENV DEBIAN_FRONTEND=noninteractive
ENV DB_HOST=localhost
ENV DB_PORT=3306
ENV DB_USER=root
ENV DB_PASS=123
ENV DB_NAME=performance_test

# Install required packages
RUN apt-get update && apt-get install -y \
    mysql-client \
    bc \
    curl \
    wget \
    && rm -rf /var/lib/apt/lists/*

# Create working directory
WORKDIR /app

# Copy test files
COPY test_files/ /app/

# Make scripts executable
RUN chmod +x *.sh

# Create entrypoint script
RUN echo '#!/bin/bash' > /app/entrypoint.sh && \
    echo 'export DB_NAME=${DB_NAME:-performance_test}' >> /app/entrypoint.sh && \
    echo 'echo "Using database: $DB_NAME"' >> /app/entrypoint.sh && \
    echo 'echo "Connecting to: $DB_HOST:$DB_PORT as $DB_USER"' >> /app/entrypoint.sh && \
    echo 'exec "$@"' >> /app/entrypoint.sh && \
    chmod +x /app/entrypoint.sh

# Set entrypoint
ENTRYPOINT ["/app/entrypoint.sh"]

# Default command - automatically run all tests and exit
CMD ["./auto_run_tests.sh"]