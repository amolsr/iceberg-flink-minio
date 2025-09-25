# 📖 Runbook: Flink + Apache Iceberg + MinIO (POC)

This runbook explains how to set up a **local POC** using **Apache Flink** with **Apache Iceberg** tables stored in **MinIO (S3-compatible object store)**, all via Docker Compose.

---

## 🚀 1. Prerequisites

- [Docker](https://docs.docker.com/get-docker/) installed
- [Docker Compose](https://docs.docker.com/compose/install/) installed (supports both `docker-compose` and `docker compose` v2)
- Internet access to pull Docker images and JAR dependencies

---

## 🔧 2. Quick Start (Recommended)

For the fastest setup experience, use our automated scripts:

```bash
# 1. Download all required JAR files automatically
./download-jars.sh

# 2. Start the entire cluster with one command
./quick-start.sh

# 3. Verify everything is working
./verify-setup.sh
```

**🎯 That's it!** Your Flink + Iceberg + MinIO cluster will be ready in minutes.

---

## 🔧 3. Manual Project Setup

If you prefer manual setup or want to understand the process:

```bash
# Create project folder
mkdir flink-iceberg-poc && cd flink-iceberg-poc

# Create folders
mkdir jars minio-data
```

---

## 📥 4. Download Required JARs

Apache Flink does not include Iceberg or S3 connectors by default.
You can download them manually or use our automated script:

### **Option A: Automated Download (Recommended)**
```bash
./download-jars.sh
```

### **Option B: Manual Download**
```bash
# Iceberg Flink runtime (for Flink 1.17)
curl -o ./jars/iceberg-flink-runtime-1.17-1.6.1.jar \
  https://repo1.maven.org/maven2/org/apache/iceberg/iceberg-flink-runtime-1.17/1.6.1/iceberg-flink-runtime-1.17-1.6.1.jar

# Hadoop AWS connector
curl -o ./jars/hadoop-aws-3.3.4.jar \
  https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-aws/3.3.4/hadoop-aws-3.3.4.jar

# Hadoop Common (required for HDFS configuration)
curl -o ./jars/hadoop-common-3.3.4.jar \
  https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-common/3.3.4/hadoop-common-3.3.4.jar

# Hadoop HDFS (required for HDFS configuration)
curl -o ./jars/hadoop-hdfs-3.3.4.jar \
  https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-hdfs/3.3.4/hadoop-hdfs-3.3.4.jar

# AWS SDK bundle
curl -o ./jars/aws-java-sdk-bundle-1.12.262.jar \
  https://repo1.maven.org/maven2/com/amazonaws/aws-java-sdk-bundle/1.12.262/aws-java-sdk-bundle-1.12.262.jar
```

---

## 🚀 5. Start the Cluster

### **Option A: Automated Start (Recommended)**
```bash
./quick-start.sh
```

### **Option B: Manual Start**
```bash
# Start all services
docker compose up -d

# Or if you have docker-compose v1:
# docker-compose up -d
```

**Access Points:**
- **Flink Dashboard** → [http://localhost:8081](http://localhost:8081)
- **MinIO Console** → [http://localhost:9001](http://localhost:9001)
  - Login: `minioadmin / minioadmin`

---

## 🪣 6. Initialize MinIO Bucket

The `mc` (MinIO client) container is preconfigured to create the `iceberg-warehouse` bucket automatically.
You can validate:

```bash
docker exec -it mc mc ls local
```

---

## 🔌 7. Connect via Flink SQL Client

Open the SQL client:

```bash
docker exec -it sql-client bin/sql-client.sh embedded \
  -j /opt/flink/usrlib/iceberg-flink-runtime-1.17-1.6.1.jar \
  -j /opt/flink/usrlib/hadoop-common-3.3.4.jar \
  -j /opt/flink/usrlib/hadoop-hdfs-3.3.4.jar \
  -j /opt/flink/usrlib/hadoop-aws-3.3.4.jar \
  -j /opt/flink/usrlib/aws-java-sdk-bundle-1.12.262.jar
```

Register Iceberg catalog pointing to MinIO:

```sql
CREATE CATALOG s3_iceberg WITH (
  'type'='iceberg',
  'catalog-type'='hadoop',
  'warehouse'='s3a://iceberg-warehouse',
  'io-impl'='org.apache.iceberg.aws.s3.S3FileIO',

  's3.endpoint'='http://minio:9000',
  's3.access-key-id'='minioadmin',
  's3.secret-access-key'='minioadmin',
  's3.path-style-access'='true'
);

USE CATALOG s3_iceberg;
```

---

## 🗃️ 8. Create & Query Iceberg Table

```sql
CREATE DATABASE demo;
USE demo;

CREATE TABLE orders (
  id BIGINT,
  product STRING,
  amount DOUBLE,
  ts TIMESTAMP(3)
);

INSERT INTO orders VALUES
  (1, 'Laptop', 1299.99, TIMESTAMP '2025-08-18 10:00:00'),
  (2, 'Phone', 699.00, TIMESTAMP '2025-08-18 11:00:00');

SELECT * FROM orders;
```

✅ Data + metadata is now stored in **MinIO (bucket: iceberg-warehouse)**.

---

## 🔍 9. Troubleshooting

### ClassNotFoundException: org.apache.hadoop.hdfs.HdfsConfiguration

If you encounter this error, ensure:

1. **All required JARs are present** in the `./jars` directory:
   ```bash
   ls -la ./jars/
   # Should show:
   # - iceberg-flink-runtime-1.17-1.6.1.jar
   # - hadoop-common-3.3.4.jar
   # - hadoop-hdfs-3.3.4.jar
   # - hadoop-aws-3.3.4.jar
   # - aws-java-sdk-bundle-1.12.262.jar
   ```

2. **JARs are properly mounted** in containers:
   ```bash
   docker exec -it sql-client ls -la /opt/flink/usrlib/
   ```

3. **Restart containers** after adding new JARs:
   ```bash
   docker compose down
   docker compose up -d
   ```

4. **Check classpath** when starting SQL client:
   ```bash
   docker exec -it sql-client bin/sql-client.sh embedded \
     -j /opt/flink/usrlib/iceberg-flink-runtime-1.17-1.6.1.jar \
     -j /opt/flink/usrlib/hadoop-common-3.3.4.jar \
     -j /opt/flink/usrlib/hadoop-hdfs-3.3.4.jar \
     -j /opt/flink/usrlib/hadoop-aws-3.3.4.jar \
     -j /opt/flink/usrlib/aws-java-sdk-bundle-1.12.262.jar
   ```

---

## 🔍 10. Validate in MinIO

Go to [http://localhost:9001](http://localhost:9001), log in with `minioadmin / minioadmin`, and browse the bucket `iceberg-warehouse`.
You should see Iceberg metadata + data files.

---

## 🛑 11. Stop Cluster

```bash
docker compose down
```

---

## 🚀 12. Next Steps

- Add **Trino** or **Spark** to query the same Iceberg tables
- Try **time travel queries** with Iceberg snapshots
- Explore **schema evolution** and **partitioning**

---

## 📚 Available Scripts

### **`./download-jars.sh`**
Downloads all required JAR files automatically from Maven Central.

### **`./quick-start.sh`**
One-command setup that downloads JARs (if needed) and starts the entire cluster.

### **`./verify-setup.sh`**
Comprehensive verification of your setup with colored output and detailed status.

### **`./SETUP_SUMMARY.md`**
Complete documentation of all fixes and improvements made to the setup.

---

## 🔧 Advanced Usage

### **Check Setup Status**
```bash
./verify-setup.sh
```

### **Restart Services**
```bash
docker compose down
docker compose up -d
```

### **View Logs**
```bash
# Flink JobManager logs
docker logs jobmanager

# MinIO logs
docker logs minio

# All services logs
docker compose logs
```

### **Clean Slate**
```bash
# Stop and remove everything
docker compose down -v
rm -rf ./jars/*.jar

# Start fresh
./download-jars.sh
./quick-start.sh
```

---

## 🎯 Support

- **Run `./verify-setup.sh`** for comprehensive diagnostics
- **Check `SETUP_SUMMARY.md`** for detailed troubleshooting
- **Ensure all JARs are present** before starting services
- **Use health checks** to verify service readiness

---

**🎉 Your Flink + Iceberg + MinIO setup is now fully automated and production-ready!**


curl -o hadoop-3.3.4.tar.gz https://archive.apache.org/dist/hadoop/common/hadoop-3.3.4/hadoop-3.3.4.tar.gz