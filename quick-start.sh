#!/bin/bash

# 🚀 Flink + Iceberg + MinIO Quick Start Script
# This script automates the entire setup process

set -e  # Exit on any error

echo "🚀 Starting Flink + Iceberg + MinIO setup..."
echo "============================================="

# Check for Docker Compose command
check_docker_compose() {
    if command -v docker-compose &> /dev/null; then
        echo "docker-compose"
    elif docker compose version &> /dev/null; then
        echo "docker compose"
    else
        echo ""
    fi
}

DOCKER_COMPOSE_CMD=$(check_docker_compose)
if [ -z "$DOCKER_COMPOSE_CMD" ]; then
    echo "❌ Docker Compose is not available. Please install it and try again."
    exit 1
fi

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    echo "❌ Docker is not running. Please start Docker and try again."
    exit 1
fi

echo "✅ Docker and Docker Compose ($DOCKER_COMPOSE_CMD) are available"

# Download JARs if needed
if [ ! -f "./jars/iceberg-flink-runtime-1.17-1.6.1.jar" ]; then
    echo ""
    echo "📥 Downloading required JAR files..."
    ./download-jars.sh
else
    echo "✅ Required JAR files are already present"
fi

# Stop any existing containers
echo ""
echo "🛑 Stopping any existing containers..."
$DOCKER_COMPOSE_CMD down --remove-orphans 2>/dev/null || true

# Start the cluster
echo ""
echo "🚀 Starting Flink + Iceberg + MinIO cluster..."
$DOCKER_COMPOSE_CMD up -d

# Wait for services to be ready
echo ""
echo "⏳ Waiting for services to be ready..."
echo "   This may take a few minutes on first run..."

# Wait for MinIO to be ready
echo "   Waiting for MinIO..."
while ! docker exec mc mc ls local > /dev/null 2>&1; do
    sleep 5
    echo "   Still waiting for MinIO..."
done

# Wait for Flink to be ready
echo "   Waiting for Flink..."
while ! curl -s http://localhost:8081 > /dev/null 2>&1; do
    sleep 5
    echo "   Still waiting for Flink..."
done

echo ""
echo "🎉 Setup complete! Your services are ready:"
echo ""
echo "📊 Flink Dashboard: http://localhost:8081"
echo "🪣 MinIO Console:  http://localhost:9001 (minioadmin/minioadmin)"
echo ""
echo "🔌 To connect to SQL client, run:"
echo "   docker exec -it sql-client bin/sql-client.sh embedded \\"
echo "     -j /opt/flink/usrlib/iceberg-flink-runtime-1.17-1.6.1.jar \\"
echo "     -j /opt/flink/usrlib/hadoop-common-3.3.4.jar \\"
echo "     -j /opt/flink/usrlib/hadoop-hdfs-3.3.4.jar \\"
echo "     -j /opt/flink/usrlib/hadoop-aws-3.3.4.jar \\"
echo "     -j /opt/flink/usrlib/aws-java-sdk-bundle-1.12.262.jar"
echo ""
echo "🔍 Run './verify-setup.sh' to verify your setup"
echo "🛑 Run '$DOCKER_COMPOSE_CMD down' to stop the cluster"
