# 🚀 SPCS Tokenization Service - Demo Guide

Complete guide for demonstrating the enterprise tokenization solution with HashiCorp Vault on Snowflake SPCS.

## 📋 Table of Contents

1. [Quick Start](#quick-start)
2. [Local Demo](#local-demo)
3. [Snowflake SPCS Demo](#snowflake-spcs-demo)
4. [Use Cases](#use-cases)
5. [Troubleshooting](#troubleshooting)

---

## Quick Start

### Prerequisites

- Docker and Docker Compose
- Java 17+ and Maven
- Snowflake account with SPCS enabled
- `jq` for JSON parsing (optional, for test scripts)

### 5-Minute Local Demo

```bash
# 1. Clone and navigate to project
cd spcstokenization

# 2. Build and start services
docker-compose up -d

# 3. Wait for services to be ready (30-60 seconds)
docker-compose logs -f tokenization-service

# 4. Run test suite
chmod +x scripts/local-test.sh
./scripts/local-test.sh
```

---

## Local Demo

### Step 1: Start the Services

```bash
# Build and start
docker-compose up --build -d

# Check service health
curl http://localhost:8080/api/v1/health | jq
```

Expected output:
```json
{
  "status": "healthy",
  "service": "tokenization",
  "version": "1.0.0",
  "vault_status": "connected"
}
```

### Step 2: Tokenize Sensitive Data

#### Credit Card Tokenization

```bash
curl -X POST http://localhost:8080/api/v1/tokenize \
  -H "Content-Type: application/json" \
  -d '{
    "data": "4111-1111-1111-1111",
    "data_type": "credit_card"
  }' | jq
```

Response:
```json
{
  "token": "8967-3421-8765-2109",
  "data_type": "credit_card",
  "success": true
}
```

**Note:** The token maintains the credit card format (Format-Preserving Encryption)!

#### SSN Tokenization

```bash
curl -X POST http://localhost:8080/api/v1/tokenize \
  -H "Content-Type: application/json" \
  -d '{
    "data": "123-45-6789",
    "data_type": "ssn"
  }' | jq
```

#### Custom Data Tokenization

```bash
curl -X POST http://localhost:8080/api/v1/tokenize \
  -H "Content-Type: application/json" \
  -d '{
    "data": "secret-password-12345",
    "data_type": "custom"
  }' | jq
```

### Step 3: Detokenize Data

```bash
# Save token from previous step
TOKEN="8967-3421-8765-2109"

# Detokenize
curl -X POST http://localhost:8080/api/v1/detokenize \
  -H "Content-Type: application/json" \
  -d "{
    \"token\": \"$TOKEN\",
    \"data_type\": \"credit_card\"
  }" | jq
```

Response:
```json
{
  "data": "4111-1111-1111-1111",
  "success": true
}
```

### Step 4: Batch Operations

```bash
curl -X POST http://localhost:8080/api/v1/batch/tokenize \
  -H "Content-Type: application/json" \
  -d '{
    "items": [
      {"data": "4111-1111-1111-1111", "data_type": "credit_card"},
      {"data": "5500-0000-0000-0004", "data_type": "credit_card"},
      {"data": "123-45-6789", "data_type": "ssn"}
    ]
  }' | jq
```

### Step 5: Access Vault UI

1. Open browser: http://localhost:8200
2. Login with token: `root`
3. Explore Transform Secrets Engine
4. View transformations and roles

---

## Snowflake SPCS Demo

### Step 1: Setup Snowflake Environment

```sql
-- Execute in Snowflake
@snowflake/setup.sql
```

This creates:
- Database: `SPCS_SERVICES`
- Schema: `TOKENIZATION`
- Image repository
- Compute pool
- Secrets
- Permissions

### Step 2: Build and Deploy

```bash
# Build application
mvn clean package -DskipTests

# Build Docker images
docker-compose build

# Deploy to SPCS
chmod +x scripts/deploy-to-spcs.sh
./scripts/deploy-to-spcs.sh
```

Or manually:

```bash
# Get repository URL from Snowflake
SHOW IMAGE REPOSITORIES IN SCHEMA SPCS_SERVICES.TOKENIZATION;

# Login and push
docker login <your-repo-url> -u <your-username>
docker tag tokenization-service:latest <your-repo-url>/tokenization-service:latest
docker push <your-repo-url>/tokenization-service:latest
```

### Step 3: Deploy Service in Snowflake

```sql
-- Execute in Snowflake
@snowflake/deploy.sql
```

Wait for service to reach `READY` state:

```sql
SELECT SYSTEM$GET_SERVICE_STATUS('tokenization_service');
```

### Step 4: Test in Snowflake

```sql
-- Execute test suite
@snowflake/test.sql
```

#### Quick Tests

```sql
-- Tokenize a credit card
SELECT tokenize_data('4111-1111-1111-1111', 'credit_card') AS token;

-- Tokenize an SSN
SELECT tokenize_data('123-45-6789', 'ssn') AS token;

-- Round-trip test
SET my_secret = 'super-secret-data';
SET my_token = (SELECT tokenize_data($my_secret, 'custom'));
SELECT detokenize_data($my_token, 'custom') AS original;
```

### Step 5: Real-World Table Example

```sql
-- Create customer table
CREATE TABLE customers (
    customer_id INT,
    name VARCHAR(100),
    credit_card VARCHAR(20),
    ssn VARCHAR(11),
    email VARCHAR(100)
);

-- Insert sample data
INSERT INTO customers VALUES
    (1, 'John Doe', '4111-1111-1111-1111', '123-45-6789', 'john@example.com'),
    (2, 'Jane Smith', '5500-0000-0000-0004', '987-65-4321', 'jane@example.com');

-- Create tokenized version
CREATE TABLE customers_protected AS
SELECT 
    customer_id,
    name,
    tokenize_data(credit_card, 'credit_card') AS credit_card_token,
    tokenize_data(ssn, 'ssn') AS ssn_token,
    tokenize_data(email, 'email') AS email_token
FROM customers;

-- View tokenized data (safe to share)
SELECT * FROM customers_protected;

-- Detokenize for authorized user (restricted access)
SELECT 
    customer_id,
    name,
    detokenize_data(credit_card_token, 'credit_card') AS credit_card
FROM customers_protected
WHERE customer_id = 1;
```

---

## Use Cases

### Use Case 1: PCI-DSS Compliance

**Scenario:** Store credit cards securely while maintaining format for validation

```sql
-- Original table with PCI data
CREATE TABLE transactions (
    transaction_id INT,
    customer_id INT,
    credit_card VARCHAR(20),
    amount DECIMAL(10,2)
);

-- Tokenize credit cards
UPDATE transactions
SET credit_card = tokenize_data(credit_card, 'credit_card');

-- Now PCI data is tokenized, reducing compliance scope!
```

### Use Case 2: Data Masking for Analytics

**Scenario:** Share data with analytics team without exposing PII

```sql
-- Create analytics-safe view
CREATE VIEW analytics_customers AS
SELECT 
    customer_id,
    name,
    tokenize_data(ssn, 'ssn') AS ssn_masked,
    tokenize_data(email, 'email') AS email_masked,
    city,
    state
FROM customers;

-- Analytics team sees masked data
GRANT SELECT ON analytics_customers TO ROLE ANALYST;
```

### Use Case 3: Test Data Generation

**Scenario:** Create realistic test data from production

```sql
-- Clone production structure
CREATE TABLE test_customers CLONE customers;

-- Tokenize all PII
UPDATE test_customers
SET 
    ssn = tokenize_data(ssn, 'ssn'),
    credit_card = tokenize_data(credit_card, 'credit_card'),
    email = tokenize_data(email, 'email');

-- Safe to use in test environments!
```

### Use Case 4: Selective Decryption

**Scenario:** Only decrypt data for authorized users

```sql
-- Create role for secure access
CREATE ROLE pii_viewer;

-- Grant detokenize function only to authorized role
GRANT USAGE ON FUNCTION detokenize_data(VARCHAR, VARCHAR) TO ROLE pii_viewer;

-- Regular users see tokens, authorized users see real data
CREATE VIEW customer_view AS
SELECT 
    customer_id,
    name,
    credit_card_token,
    CASE 
        WHEN CURRENT_ROLE() = 'PII_VIEWER'
        THEN detokenize_data(credit_card_token, 'credit_card')
        ELSE '**** **** **** ' || RIGHT(credit_card_token, 4)
    END AS credit_card_display
FROM customers_protected;
```

---

## Demo Script for Stakeholders

### 5-Minute Executive Demo

```sql
-- 1. Show the problem
SELECT * FROM customers;
-- "Here's sensitive data - PCI compliance risk!"

-- 2. Tokenize it
CREATE TABLE customers_safe AS
SELECT 
    customer_id,
    name,
    tokenize_data(credit_card, 'credit_card') AS credit_card_token,
    tokenize_data(ssn, 'ssn') AS ssn_token
FROM customers;

SELECT * FROM customers_safe;
-- "Now it's tokenized - PCI compliant!"

-- 3. Show it's reversible (for authorized users)
SELECT 
    customer_id,
    detokenize_data(credit_card_token, 'credit_card') AS real_cc
FROM customers_safe
WHERE customer_id = 1;
-- "Authorized users can still access original data"

-- 4. Show batch performance
SELECT COUNT(*) FROM large_dataset; -- millions of rows
-- Time it
CREATE TABLE large_dataset_protected AS
SELECT id, tokenize_data(sensitive_col, 'custom') AS token
FROM large_dataset;
-- "Tokenized millions of rows in seconds"
```

### Key Talking Points

✅ **Enterprise-Grade**: HashiCorp Vault is industry standard
✅ **Format-Preserving**: Credit cards keep same format
✅ **Snowflake-Native**: Runs inside SPCS, no data movement
✅ **Scalable**: Handles millions of records
✅ **Reversible**: Authorized users can detokenize
✅ **Compliant**: Reduces PCI-DSS, HIPAA scope
✅ **Zero Data Movement**: Data never leaves Snowflake

---

## Monitoring and Management

### Check Service Health

```sql
-- Service status
SELECT SYSTEM$GET_SERVICE_STATUS('tokenization_service');

-- View logs
CALL SYSTEM$GET_SERVICE_LOGS('tokenization_service', '0', 'tokenization-app', 100);

-- View Vault logs
CALL SYSTEM$GET_SERVICE_LOGS('tokenization_service', '0', 'vault', 100);
```

### Service Management

```sql
-- Suspend service (save costs)
ALTER SERVICE tokenization_service SUSPEND;

-- Resume service
ALTER SERVICE tokenization_service RESUME;

-- Scale up
ALTER SERVICE tokenization_service SET MIN_INSTANCES = 2;

-- View metrics
SELECT * FROM tokenization_service_metrics;
```

---

## Troubleshooting

### Service Won't Start

```sql
-- Check compute pool
SHOW COMPUTE POOLS;
DESC COMPUTE POOL tokenization_pool;

-- Check service logs
CALL SYSTEM$GET_SERVICE_LOGS('tokenization_service', '0', 'tokenization-app', 200);
```

### Vault Connection Issues

```bash
# Local testing
docker-compose logs vault
docker-compose logs tokenization-service

# Check Vault health
curl http://localhost:8200/v1/sys/health
```

### Tokenization Errors

```sql
-- Test with simple data
SELECT tokenize_data('test', 'custom');

-- Check if service is ready
SELECT SYSTEM$GET_SERVICE_STATUS('tokenization_service');

-- View recent errors in logs
CALL SYSTEM$GET_SERVICE_LOGS('tokenization_service', '0', 'tokenization-app', 50);
```

---

## Performance Benchmarks

Expected performance (local Docker):
- Single tokenization: ~50-100ms
- Batch 100 items: ~2-3 seconds
- Batch 1000 items: ~20-30 seconds

Expected performance (SPCS):
- Single tokenization: ~100-200ms
- Batch operations scale linearly
- Can handle millions of rows in minutes

---

## Next Steps After Demo

1. **Security Hardening**
   - Change Vault root token
   - Implement proper authentication
   - Set up audit logging

2. **Production Setup**
   - Configure Vault with persistent storage
   - Set up key rotation policies
   - Implement backup and recovery

3. **Integration**
   - Integrate with existing ETL pipelines
   - Set up automated tokenization
   - Create access control policies

4. **Monitoring**
   - Set up alerts for service health
   - Monitor tokenization performance
   - Track usage metrics

---

## Questions for Stakeholders

Ask during/after demo:

1. What sensitive data types need protection?
2. Who needs access to detokenized data?
3. What compliance requirements do you have?
4. Integration with existing systems?
5. Volume of data to tokenize?
6. Performance requirements?

---

## Additional Resources

- **HashiCorp Vault Docs**: https://www.vaultproject.io/docs
- **Snowflake SPCS Docs**: https://docs.snowflake.com/en/developer-guide/snowpark-container-services
- **Spring Vault Reference**: https://docs.spring.io/spring-vault/docs/current/reference/html/

---

**Ready to impress? You've got this! 🚀**

