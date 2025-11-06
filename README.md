## 🔐 SPCS Tokenization Service

Enterprise-grade tokenization solution for Snowflake using HashiCorp Vault and Spring Boot, deployed on Snowflake Snowpark Container Services (SPCS).

[![Java](https://img.shields.io/badge/Java-17-orange)](https://openjdk.java.net/)
[![Spring Boot](https://img.shields.io/badge/Spring%20Boot-3.1-brightgreen)](https://spring.io/projects/spring-boot)
[![Vault](https://img.shields.io/badge/Vault-Latest-purple)](https://www.vaultproject.io/)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

---

## 🎯 Overview

This solution provides **enterprise tokenization capabilities** for sensitive data in Snowflake, using:

- **Spring Boot** (J2EE) for the API layer
- **HashiCorp Vault** for secure tokenization with format-preserving encryption
- **Snowflake SPCS** for containerized deployment within Snowflake
- **Docker** for containerization and local development

### Key Features

✅ **Format-Preserving Encryption** - Tokenized credit cards maintain format  
✅ **Enterprise Integration Pattern** - J2EE architecture ready for Protegrity integration  
✅ **Zero Data Movement** - Runs entirely within Snowflake SPCS  
✅ **Scalable** - Handles millions of records with batch operations  
✅ **Compliant** - Reduces PCI-DSS, HIPAA compliance scope  
✅ **Reversible** - Authorized users can detokenize data  

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────┐
│              Snowflake SPCS Environment                 │
│  ┌──────────────────────────────────────────────────┐  │
│  │         Tokenization Service Container           │  │
│  │  ┌────────────────────────────────────────────┐  │  │
│  │  │       Spring Boot Application              │  │  │
│  │  │  - REST API Layer                          │  │  │
│  │  │  - TokenizationService                     │  │  │
│  │  │  - VaultService Integration                │  │  │
│  │  └───────────────┬────────────────────────────┘  │  │
│  │                  │                                │  │
│  │  ┌───────────────▼────────────────────────────┐  │  │
│  │  │     HashiCorp Vault Container              │  │  │
│  │  │  - Transform Secrets Engine                │  │  │
│  │  │  - Format-Preserving Encryption            │  │  │
│  │  │  - Key Management                          │  │  │
│  │  └────────────────────────────────────────────┘  │  │
│  └──────────────────────────────────────────────────┘  │
│                                                         │
│  ┌──────────────────────────────────────────────────┐  │
│  │        Snowflake SQL Functions (UDFs)            │  │
│  │  - tokenize_data(data, type)                     │  │
│  │  - detokenize_data(token, type)                  │  │
│  │  - batch_tokenize(items)                         │  │
│  └──────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────┘
```

---

## 🚀 Quick Start

### Prerequisites

- **Docker** and Docker Compose
- **Java 17+** and Maven
- **Snowflake** account with SPCS enabled
- **curl** and **jq** (optional, for testing)

### Local Development (5 minutes)

```bash
# 1. Clone repository
git clone <repository-url>
cd spcstokenization

# 2. Start services
docker-compose up -d

# 3. Wait for services to be ready
docker-compose logs -f tokenization-service

# 4. Test the service
curl http://localhost:8080/api/v1/health | jq

# 5. Tokenize some data
curl -X POST http://localhost:8080/api/v1/tokenize \
  -H "Content-Type: application/json" \
  -d '{"data": "4111-1111-1111-1111", "data_type": "credit_card"}' | jq
```

### Run Automated Tests

```bash
chmod +x scripts/local-test.sh
./scripts/local-test.sh
```

---

## 📦 Project Structure

```
spcstokenization/
├── src/
│   ├── main/
│   │   ├── java/com/snowflake/tokenization/
│   │   │   ├── TokenizationApplication.java
│   │   │   ├── controller/
│   │   │   │   └── TokenizationController.java
│   │   │   ├── service/
│   │   │   │   ├── TokenizationService.java
│   │   │   │   └── VaultService.java
│   │   │   ├── model/
│   │   │   │   ├── TokenizeRequest.java
│   │   │   │   ├── TokenizeResponse.java
│   │   │   │   └── ...
│   │   │   └── config/
│   │   │       ├── VaultConfig.java
│   │   │       └── VaultProperties.java
│   │   └── resources/
│   │       └── application.yml
│   └── test/
│       └── java/com/snowflake/tokenization/
├── snowflake/
│   ├── setup.sql           # Snowflake environment setup
│   ├── deploy.sql          # Service deployment
│   └── test.sql            # Test suite
├── vault-init/
│   └── init-vault.sh       # Vault initialization script
├── scripts/
│   ├── local-test.sh       # Local testing script
│   └── deploy-to-spcs.sh   # SPCS deployment script
├── pom.xml
├── Dockerfile
├── docker-compose.yml
├── README.md
└── DEMO_GUIDE.md          # Comprehensive demo guide
```

---

## 🔧 API Endpoints

### Health Check
```bash
GET /api/v1/health
```

### Tokenize Data
```bash
POST /api/v1/tokenize
{
  "data": "sensitive-value",
  "data_type": "credit_card|ssn|email|custom"
}
```

### Detokenize Data
```bash
POST /api/v1/detokenize
{
  "token": "tokenized-value",
  "data_type": "credit_card"
}
```

### Batch Tokenize
```bash
POST /api/v1/batch/tokenize
{
  "items": [
    {"data": "value1", "data_type": "credit_card"},
    {"data": "value2", "data_type": "ssn"}
  ]
}
```

### Vault Statistics
```bash
GET /api/v1/stats
```

---

## 🐳 Docker Deployment

### Local Development

```bash
# Start all services
docker-compose up -d

# View logs
docker-compose logs -f

# Stop services
docker-compose down

# Rebuild
docker-compose up --build
```

### Accessing Services

- **API**: http://localhost:8080
- **Vault UI**: http://localhost:8200 (token: `root`)
- **Health**: http://localhost:8080/api/v1/health

---

## ❄️ Snowflake SPCS Deployment

### Step 1: Setup Snowflake Environment

```sql
-- Execute in Snowflake
@snowflake/setup.sql
```

### Step 2: Build and Push Images

```bash
# Build the application
mvn clean package -DskipTests

# Build Docker images
docker-compose build

# Get repository URL from Snowflake
# SHOW IMAGE REPOSITORIES IN SCHEMA SPCS_SERVICES.TOKENIZATION;

# Tag and push images
docker login <your-repo-url>
docker tag tokenization-service:latest <repo-url>/tokenization-service:latest
docker push <repo-url>/tokenization-service:latest
```

Or use the deployment script:

```bash
chmod +x scripts/deploy-to-spcs.sh
./scripts/deploy-to-spcs.sh
```

### Step 3: Deploy Service

```sql
-- Execute in Snowflake
@snowflake/deploy.sql
```

### Step 4: Test in Snowflake

```sql
-- Execute test suite
@snowflake/test.sql

-- Or quick test
SELECT tokenize_data('4111-1111-1111-1111', 'credit_card');
```

---

## 🧪 Testing

### Unit Tests

```bash
mvn test
```

### Integration Tests

```bash
mvn verify
```

### Local API Tests

```bash
./scripts/local-test.sh
```

### Snowflake Tests

```sql
@snowflake/test.sql
```

---

## 📊 Usage Examples

### Simple Tokenization

```sql
SELECT tokenize_data('4111-1111-1111-1111', 'credit_card') AS token;
```

### Table Tokenization

```sql
CREATE TABLE customers_protected AS
SELECT 
    customer_id,
    name,
    tokenize_data(credit_card, 'credit_card') AS cc_token,
    tokenize_data(ssn, 'ssn') AS ssn_token
FROM customers;
```

### Selective Detokenization

```sql
SELECT 
    customer_id,
    detokenize_data(cc_token, 'credit_card') AS credit_card
FROM customers_protected
WHERE customer_id = 1;
```

### Batch Processing

```sql
CREATE TABLE large_dataset_protected AS
SELECT 
    id,
    tokenize_data(sensitive_column, 'custom') AS token
FROM large_dataset;
```

---

## 🔐 Security Considerations

### Production Checklist

- [ ] Change Vault root token from `root`
- [ ] Configure Vault with persistent storage
- [ ] Implement proper authentication (OAuth, LDAP)
- [ ] Set up audit logging
- [ ] Configure key rotation policies
- [ ] Restrict detokenize function access
- [ ] Enable Snowflake audit logs
- [ ] Set up network policies
- [ ] Configure secrets management
- [ ] Implement backup and recovery

### Access Control

```sql
-- Create role for PII access
CREATE ROLE pii_viewer;

-- Grant detokenize only to authorized users
GRANT USAGE ON FUNCTION detokenize_data(VARCHAR, VARCHAR) TO ROLE pii_viewer;

-- Revoke from public
REVOKE USAGE ON FUNCTION detokenize_data(VARCHAR, VARCHAR) FROM ROLE PUBLIC;
```

---

## 📈 Performance

### Expected Performance

**Local Docker:**
- Single tokenization: 50-100ms
- Batch 100 items: 2-3 seconds
- Batch 1000 items: 20-30 seconds

**Snowflake SPCS:**
- Single tokenization: 100-200ms
- Scales linearly with instances
- Handles millions of rows efficiently

### Optimization Tips

- Use batch operations for large datasets
- Scale SPCS instances based on load
- Monitor Vault performance metrics
- Consider caching for frequently accessed tokens

---

## 🛠️ Monitoring

### Service Health

```sql
SELECT SYSTEM$GET_SERVICE_STATUS('tokenization_service');
```

### View Logs

```sql
CALL SYSTEM$GET_SERVICE_LOGS('tokenization_service', '0', 'tokenization-app', 100);
```

### Metrics

```sql
SELECT * FROM tokenization_service_metrics;
```

### Audit Trail

```sql
SELECT * FROM tokenization_audit ORDER BY timestamp DESC LIMIT 100;
```

---

## 🐛 Troubleshooting

### Service Won't Start

1. Check compute pool status
2. View service logs
3. Verify image repository access
4. Check network connectivity

### Vault Connection Issues

1. Verify Vault container is running
2. Check Vault token configuration
3. Test Vault health endpoint
4. Review Vault logs

### Tokenization Errors

1. Verify transformation exists in Vault
2. Check data type mapping
3. Review service logs
4. Test with simple data

See [DEMO_GUIDE.md](DEMO_GUIDE.md) for detailed troubleshooting.

---

## 🎓 Demo & Training

For a comprehensive demo guide with use cases, scripts, and talking points, see:

**[DEMO_GUIDE.md](DEMO_GUIDE.md)**

---

## 🔄 Transition to Protegrity

This solution is designed to easily transition to Protegrity:

1. **Same Architecture**: J2EE wrapper pattern
2. **Swap VaultService**: Replace with ProtegrityService
3. **Same APIs**: No changes to REST endpoints
4. **Same SQL Functions**: Snowflake functions remain identical

See Java class `ProtegrityService` (template) for integration pattern.

---

## 📝 License

MIT License - see [LICENSE](LICENSE) file

---

## 🤝 Contributing

Contributions welcome! Please:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

---

## 📧 Support

For questions or issues:

- Open a GitHub issue
- Contact: [Your contact information]
- Documentation: [DEMO_GUIDE.md](DEMO_GUIDE.md)

---

## 🗺️ Roadmap

- [ ] Persistent token vault with Snowflake tables
- [ ] Advanced key rotation
- [ ] Multi-region deployment
- [ ] Performance optimization
- [ ] Additional data type support
- [ ] REST API documentation (Swagger/OpenAPI)
- [ ] Monitoring dashboard
- [ ] Automated backup/recovery

---

## ⭐ Key Takeaways

- ✅ **Enterprise-ready** J2EE architecture
- ✅ **Production-grade** tokenization with Vault
- ✅ **Snowflake-native** deployment with SPCS
- ✅ **Compliant** with PCI-DSS, HIPAA requirements
- ✅ **Scalable** for enterprise workloads
- ✅ **Free** and open-source (for POC)

---

**Built with ❤️ for Snowflake Professional Services**

