#!/bin/bash

# 🔍 Flink + Iceberg + MinIO Setup Verification Script
# This script verifies that your setup is working correctly

set -e  # Exit on any error

echo "🔍 Verifying Flink + Iceberg + MinIO Setup"
echo "=========================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    local status=$1
    local message=$2
    case $status in
        "OK") echo -e "${GREEN}✅${NC} $message" ;;
        "WARN") echo -e "${YELLOW}⚠️${NC} $message" ;;
        "ERROR") echo -e "${RED}❌${NC} $message" ;;
        "INFO") echo -e "${BLUE}ℹ️${NC} $message" ;;
    esac
}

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

echo ""
print_status "INFO" "Checking JAR files..."

if [ -d "./jars" ]; then
    print_status "OK" "JARs directory exists"
    echo "   Contents:"
    ls -la ./jars/
else
    print_status "ERROR" "JARs directory missing"
    exit 1
fi

echo ""
print_status "INFO" "Checking required JARs..."
required_jars=(
    "iceberg-flink-runtime-1.17-1.6.1.jar"
    "hadoop-common-3.3.4.jar"
    "hadoop-hdfs-3.3.4.jar"
    "hadoop-aws-3.3.4.jar"
    "aws-java-sdk-bundle-1.12.262.jar"
)

missing_jars=()
for jar in "${required_jars[@]}"; do
    if [ -f "./jars/$jar" ]; then
        file_size=$(du -h "./jars/$jar" | cut -f1)
        print_status "OK" "$jar ($file_size)"
    else
        print_status "ERROR" "$jar (missing)"
        missing_jars+=("$jar")
    fi
done

if [ ${#missing_jars[@]} -gt 0 ]; then
    echo ""
    print_status "ERROR" "Missing JARs detected. Please run: ./download-jars.sh"
    exit 1
fi

echo ""
print_status "INFO" "Checking Docker environment..."
if command -v docker &> /dev/null; then
    print_status "OK" "Docker is available"
    
    # Check if Docker daemon is running
    if docker info &> /dev/null; then
        print_status "OK" "Docker daemon is running"
    else
        print_status "ERROR" "Docker daemon is not running"
        exit 1
    fi
else
    print_status "ERROR" "Docker not available"
    exit 1
fi

# Check for Docker Compose
DOCKER_COMPOSE_CMD=$(check_docker_compose)
if [ -n "$DOCKER_COMPOSE_CMD" ]; then
    print_status "OK" "Docker Compose is available ($DOCKER_COMPOSE_CMD)"
else
    print_status "ERROR" "Docker Compose not available"
    exit 1
fi

echo ""
print_status "INFO" "Checking Docker containers..."
if docker ps --format "table {{.Names}}\t{{.Status}}" | grep -q "sql-client\|jobmanager\|taskmanager\|minio"; then
    print_status "OK" "Some containers are running"
    echo "   Current containers:"
    docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
    
    # Check specific services
    echo ""
    print_status "INFO" "Checking individual services..."
    
    # Check Flink JobManager
    if docker ps | grep -q "jobmanager"; then
        if curl -s http://localhost:8081 > /dev/null 2>&1; then
            print_status "OK" "Flink JobManager is accessible at http://localhost:8081"
        else
            print_status "WARN" "Flink JobManager container running but not accessible"
        fi
    else
        print_status "WARN" "Flink JobManager container not running"
    fi
    
    # Check MinIO
    if docker ps | grep -q "minio"; then
        if curl -s http://localhost:9000 > /dev/null 2>&1; then
            print_status "OK" "MinIO is accessible at http://localhost:9000"
        else
            print_status "WARN" "MinIO container running but not accessible"
        fi
        
        if curl -s http://localhost:9001 > /dev/null 2>&1; then
            print_status "OK" "MinIO Console is accessible at http://localhost:9001"
        else
            print_status "WARN" "MinIO Console not accessible"
        fi
    else
        print_status "WARN" "MinIO container not running"
    fi
    
else
    print_status "INFO" "No containers running. Start with: ./quick-start.sh"
fi

echo ""
print_status "INFO" "Checking MinIO bucket..."
if docker ps | grep -q "minio"; then
    print_status "OK" "MinIO container is running"
    if docker exec mc mc ls local/iceberg-warehouse &> /dev/null; then
        print_status "OK" "iceberg-warehouse bucket exists"
    else
        print_status "WARN" "iceberg-warehouse bucket not found (will be created automatically)"
    fi
else
    print_status "INFO" "MinIO container not running"
fi

echo ""
print_status "INFO" "SQL Client command to use:"
echo "   docker exec -it sql-client bin/sql-client.sh embedded \\"
echo "     -j /opt/flink/usrlib/iceberg-flink-runtime-1.17-1.6.1.jar \\"
echo "     -j /opt/flink/usrlib/hadoop-common-3.3.4.jar \\"
echo "     -j /opt/flink/usrlib/hadoop-hdfs-3.3.4.jar \\"
echo "     -j /opt/flink/usrlib/hadoop-aws-3.3.4.jar \\"
echo "     -j /opt/flink/usrlib/aws-java-sdk-bundle-1.12.262.jar"

echo ""
print_status "OK" "Setup verification complete!"
echo ""
print_status "INFO" "If you encounter ClassNotFoundException errors:"
echo "1. Ensure all JARs are downloaded and in ./jars/"
echo "2. Restart containers: $DOCKER_COMPOSE_CMD down && $DOCKER_COMPOSE_CMD up -d"
echo "3. Use the exact SQL client command above with all JARs specified"
echo ""
print_status "INFO" "Quick commands:"
echo "   Start cluster: ./quick-start.sh"
echo "   Stop cluster:  $DOCKER_COMPOSE_CMD down"
echo "   Download JARs: ./download-jars.sh"
