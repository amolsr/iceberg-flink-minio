#!/bin/bash

# 🚀 Flink + Iceberg + MinIO JAR Downloader
# This script downloads all required JAR files for the Flink Iceberg MinIO setup

set -e  # Exit on any error

echo "📥 Downloading required JAR files for Flink + Iceberg + MinIO setup..."
echo "=================================================================="

# Create jars directory if it doesn't exist
mkdir -p ./jars

# Define JAR files with their URLs
declare -A jars=(
    ["iceberg-flink-runtime-1.17-1.6.1.jar"]="https://repo1.maven.org/maven2/org/apache/iceberg/iceberg-flink-runtime-1.17/1.6.1/iceberg-flink-runtime-1.17-1.6.1.jar"
    ["hadoop-aws-3.3.4.jar"]="https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-aws/3.3.4/hadoop-aws-3.3.4.jar"
    ["hadoop-common-3.3.4.jar"]="https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-common/3.3.4/hadoop-common-3.3.4.jar"
    ["hadoop-hdfs-3.3.4.jar"]="https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-hdfs/3.3.4/hadoop-hdfs-3.3.4.jar"
    ["aws-java-sdk-bundle-1.12.262.jar"]="https://repo1.maven.org/maven2/com/amazonaws/aws-java-sdk-bundle/1.12.262/aws-java-sdk-bundle-1.12.262.jar"
)

# Download each JAR file
for jar_name in "${!jars[@]}"; do
    jar_url="${jars[$jar_name]}"
    jar_path="./jars/$jar_name"
    
    if [ -f "$jar_path" ]; then
        echo "✅ $jar_name already exists, skipping..."
    else
        echo "📥 Downloading $jar_name..."
        if curl -L -o "$jar_path" "$jar_url"; then
            echo "✅ Successfully downloaded $jar_name"
        else
            echo "❌ Failed to download $jar_name"
            exit 1
        fi
    fi
done

echo ""
echo "🔍 Verifying downloaded JARs..."

# Check file sizes to ensure they were downloaded correctly
for jar_name in "${!jars[@]}"; do
    jar_path="./jars/$jar_name"
    if [ -f "$jar_path" ]; then
        file_size=$(du -h "$jar_path" | cut -f1)
        echo "   ✅ $jar_name ($file_size)"
    else
        echo "   ❌ $jar_name (missing)"
        exit 1
    fi
done

echo ""
echo "🎉 All JAR files downloaded successfully!"
echo ""
echo "📋 Next steps:"
echo "   1. Run: docker-compose up -d"
echo "   2. Wait for all services to start"
echo "   3. Connect to SQL client: docker exec -it sql-client bin/sql-client.sh embedded \\"
echo "      -j /opt/flink/usrlib/iceberg-flink-runtime-1.17-1.6.1.jar \\"
echo "      -j /opt/flink/usrlib/hadoop-common-3.3.4.jar \\"
echo "      -j /opt/flink/usrlib/hadoop-hdfs-3.3.4.jar \\"
echo "      -j /opt/flink/usrlib/hadoop-aws-3.3.4.jar \\"
echo "      -j /opt/flink/usrlib/aws-java-sdk-bundle-1.12.262.jar"
echo ""
echo "🔍 Run './verify-setup.sh' to check your setup"
