# ⚡ Quick Start Guide

Get up and running with the SPCS Tokenization Service in 10 minutes!

## 🎯 Choose Your Path

### Path 1: Local Demo (Fastest - 5 minutes)
Perfect for testing and development

### Path 2: Snowflake SPCS Deployment (15-30 minutes)
Full production deployment

---

## 🚀 Path 1: Local Demo

### Step 1: Start Services

```bash
cd spcstokenization
docker-compose up -d
```

### Step 2: Wait for Ready (30-60 seconds)

```bash
# Watch logs until you see "Started TokenizationApplication"
docker-compose logs -f tokenization-service
```

### Step 3: Test It!

```bash
# Health check
curl http://localhost:8080/api/v1/health | jq

# Tokenize a credit card
curl -X POST http://localhost:8080/api/v1/tokenize \
  -H "Content-Type: application/json" \
  -d '{"data": "4111-1111-1111-1111", "data_type": "credit_card"}' | jq
```

### Step 4: Run Full Test Suite

```bash
chmod +x scripts/local-test.sh
./scripts/local-test.sh
```

### Step 5: Explore Vault UI

- Open: http://localhost:8200
- Token: `root`
- Navigate to: Transform → Transformations

### 🎉 You're Done!

**Next:** Check out [DEMO_GUIDE.md](DEMO_GUIDE.md) for more examples

---

## ❄️ Path 2: Snowflake SPCS Deployment

### Prerequisites

✅ Snowflake account with SPCS enabled  
✅ Docker and Maven installed  
✅ ACCOUNTADMIN or SYSADMIN role

### Step 1: Setup Snowflake

```sql
-- In Snowflake, execute:
@snowflake/setup.sql
```

**Note the image repository URL from the output!**

### Step 2: Build Application

```bash
# Build the JAR
mvn clean package -DskipTests

# Build Docker images
docker-compose build
```

### Step 3: Push to Snowflake

```bash
# Get repo URL from Snowflake:
# SHOW IMAGE REPOSITORIES IN SCHEMA SPCS_SERVICES.TOKENIZATION;

REPO_URL="<your-org>-<account>.registry.snowflakecomputing.com/spcs_services/tokenization/tokenization_repo"

# Login
docker login $REPO_URL

# Tag and push tokenization service
docker tag tokenization-service:latest $REPO_URL/tokenization-service:latest
docker push $REPO_URL/tokenization-service:latest

# Tag and push Vault
docker tag hashicorp/vault:latest $REPO_URL/vault:latest
docker push $REPO_URL/vault:latest
```

### Step 4: Deploy Service

```sql
-- In Snowflake, execute:
@snowflake/deploy.sql
```

### Step 5: Wait for Service

```sql
-- Check status (should show READY)
SELECT SYSTEM$GET_SERVICE_STATUS('tokenization_service');

-- If not ready, check logs:
CALL SYSTEM$GET_SERVICE_LOGS('tokenization_service', '0', 'tokenization-app', 100);
```

### Step 6: Test It!

```sql
-- Simple test
SELECT tokenize_data('test-data', 'custom');

-- Full test suite
@snowflake/test.sql
```

### 🎉 You're Done!

**Next:** See [DEMO_GUIDE.md](DEMO_GUIDE.md) for use cases and demos

---

## 🔥 Quick Examples

### Tokenize a Credit Card

**Local:**
```bash
curl -X POST http://localhost:8080/api/v1/tokenize \
  -H "Content-Type: application/json" \
  -d '{"data": "4111-1111-1111-1111", "data_type": "credit_card"}' | jq
```

**Snowflake:**
```sql
SELECT tokenize_data('4111-1111-1111-1111', 'credit_card');
```

### Tokenize a Table

```sql
CREATE TABLE customers_protected AS
SELECT 
    customer_id,
    name,
    tokenize_data(credit_card, 'credit_card') AS cc_token,
    tokenize_data(ssn, 'ssn') AS ssn_token
FROM customers;
```

### Detokenize (Authorized Users Only)

```sql
SELECT 
    customer_id,
    detokenize_data(cc_token, 'credit_card') AS original_cc
FROM customers_protected
WHERE customer_id = 1;
```

---

## 📚 What's Next?

1. **Demo Guide**: [DEMO_GUIDE.md](DEMO_GUIDE.md) - Comprehensive demos and use cases
2. **Full Docs**: [README.md](README.md) - Complete documentation
3. **Test Your Data**: Try tokenizing your own test data
4. **Security**: Review security checklist in README
5. **Production**: Plan production deployment

---

## 🆘 Troubleshooting

### Service Won't Start (Local)

```bash
# Check logs
docker-compose logs

# Restart services
docker-compose down
docker-compose up -d
```

### Can't Connect to Service

```bash
# Check if service is running
docker-compose ps

# Check if port is available
lsof -i :8080

# Test Vault separately
curl http://localhost:8200/v1/sys/health
```

### Snowflake Service Issues

```sql
-- Check service status
SELECT SYSTEM$GET_SERVICE_STATUS('tokenization_service');

-- View logs
CALL SYSTEM$GET_SERVICE_LOGS('tokenization_service', '0', 'tokenization-app', 200);

-- Check compute pool
SHOW COMPUTE POOLS;
```

### Build Failures

```bash
# Clean and rebuild
mvn clean
mvn package -DskipTests

# Check Java version
java -version  # Should be 17+
```

---

## 💡 Pro Tips

✨ **Use batch operations** for large datasets  
✨ **Run local tests first** before SPCS deployment  
✨ **Check logs frequently** when troubleshooting  
✨ **Start with simple data** before complex tokenization  
✨ **Test round-trip** (tokenize → detokenize) to verify  

---

## 📞 Need Help?

- 📖 Full documentation: [README.md](README.md)
- 🎭 Demo scenarios: [DEMO_GUIDE.md](DEMO_GUIDE.md)
- 🐛 Issues: Open a GitHub issue
- 📧 Contact: [Your contact info]

---

**You're all set! Happy tokenizing! 🔐**

