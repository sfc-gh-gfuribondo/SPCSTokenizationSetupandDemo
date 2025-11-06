-- ============================================================================
-- Snowflake SPCS Tokenization Service Setup
-- Enterprise Tokenization with HashiCorp Vault
-- ============================================================================

-- Use appropriate role
USE ROLE ACCOUNTADMIN;

-- Create database for SPCS services
CREATE DATABASE IF NOT EXISTS SPCS_SERVICES
    COMMENT = 'Database for Snowpark Container Services';

USE DATABASE SPCS_SERVICES;

-- Create schema for tokenization service
CREATE SCHEMA IF NOT EXISTS TOKENIZATION
    COMMENT = 'Schema for enterprise tokenization service with HashiCorp Vault';

USE SCHEMA TOKENIZATION;

-- ============================================================================
-- Step 1: Create Image Repository
-- ============================================================================

CREATE IMAGE REPOSITORY IF NOT EXISTS tokenization_repo
    COMMENT = 'Container image repository for tokenization service';

-- Show repository URL (you'll need this for docker push)
SHOW IMAGE REPOSITORIES IN SCHEMA TOKENIZATION;

-- ============================================================================
-- Step 2: Create Compute Pool for SPCS
-- ============================================================================

CREATE COMPUTE POOL IF NOT EXISTS tokenization_pool
  MIN_NODES = 1
  MAX_NODES = 3
  INSTANCE_FAMILY = CPU_X64_M
  AUTO_RESUME = TRUE
  AUTO_SUSPEND_SECS = 600
  COMMENT = 'Compute pool for tokenization service with Vault';

-- Check compute pool status
DESCRIBE COMPUTE POOL tokenization_pool;

-- ============================================================================
-- Step 3: Create External Access Integration for Vault (if needed)
-- ============================================================================

-- Network rule for external services
CREATE OR REPLACE NETWORK RULE tokenization_network_rule
  MODE = EGRESS
  TYPE = HOST_PORT
  VALUE_LIST = ('0.0.0.0:443', '0.0.0.0:80')
  COMMENT = 'Network rule for tokenization service external access';

-- External access integration
CREATE OR REPLACE EXTERNAL ACCESS INTEGRATION tokenization_external_access
  ALLOWED_NETWORK_RULES = (tokenization_network_rule)
  ENABLED = TRUE
  COMMENT = 'External access for tokenization service';

-- ============================================================================
-- Step 4: Create Secrets for Vault Configuration
-- ============================================================================

-- Vault root token secret
CREATE OR REPLACE SECRET vault_root_token
  TYPE = GENERIC_STRING
  SECRET_STRING = 'root'
  COMMENT = 'Vault root token for development (change in production)';

-- Vault URI secret (optional, can be in service spec)
CREATE OR REPLACE SECRET vault_uri
  TYPE = GENERIC_STRING
  SECRET_STRING = 'http://vault:8200'
  COMMENT = 'Vault server URI';

-- ============================================================================
-- Step 5: Create Stage for Specs and Scripts
-- ============================================================================

CREATE OR REPLACE STAGE tokenization_stage
  DIRECTORY = (ENABLE = TRUE)
  COMMENT = 'Stage for tokenization service specifications and scripts';

-- ============================================================================
-- Step 6: Grant Permissions
-- ============================================================================

-- Grant usage on compute pool
GRANT USAGE ON COMPUTE POOL tokenization_pool TO ROLE SYSADMIN;
GRANT MONITOR ON COMPUTE POOL tokenization_pool TO ROLE SYSADMIN;

-- Grant usage on database and schema
GRANT USAGE ON DATABASE SPCS_SERVICES TO ROLE SYSADMIN;
GRANT USAGE ON SCHEMA TOKENIZATION TO ROLE SYSADMIN;
GRANT ALL ON SCHEMA TOKENIZATION TO ROLE SYSADMIN;

-- Grant usage on image repository
GRANT READ ON IMAGE REPOSITORY tokenization_repo TO ROLE SYSADMIN;
GRANT WRITE ON IMAGE REPOSITORY tokenization_repo TO ROLE SYSADMIN;

-- Grant usage on secrets
GRANT READ ON SECRET vault_root_token TO ROLE SYSADMIN;
GRANT READ ON SECRET vault_uri TO ROLE SYSADMIN;

-- Grant usage on stage
GRANT READ ON STAGE tokenization_stage TO ROLE SYSADMIN;
GRANT WRITE ON STAGE tokenization_stage TO ROLE SYSADMIN;

-- Grant usage on external access integration
GRANT USAGE ON INTEGRATION tokenization_external_access TO ROLE SYSADMIN;

-- ============================================================================
-- Step 7: Create Tables for Tokenization Audit (Optional)
-- ============================================================================

CREATE OR REPLACE TABLE tokenization_audit (
    audit_id NUMBER AUTOINCREMENT,
    operation VARCHAR(50),
    data_type VARCHAR(50),
    user_name VARCHAR(100) DEFAULT CURRENT_USER(),
    timestamp TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    success BOOLEAN,
    error_message VARCHAR(1000)
)
COMMENT = 'Audit trail for tokenization operations';

-- ============================================================================
-- Display Setup Summary
-- ============================================================================

SELECT 'Setup Complete!' AS status;

SELECT 'Image Repository Created' AS step, 
       COUNT(*) AS count 
FROM INFORMATION_SCHEMA.IMAGE_REPOSITORIES 
WHERE IMAGE_REPOSITORY_NAME = 'TOKENIZATION_REPO';

SELECT 'Compute Pool Created' AS step,
       COUNT(*) AS count
FROM INFORMATION_SCHEMA.COMPUTE_POOLS
WHERE COMPUTE_POOL_NAME = 'TOKENIZATION_POOL';

-- ============================================================================
-- Next Steps
-- ============================================================================

SELECT '
========================================
SETUP COMPLETE!
========================================

Next Steps:
1. Get the image repository URL:
   SHOW IMAGE REPOSITORIES;

2. Build and push Docker images:
   docker-compose build
   docker login <repository-url>
   docker tag tokenization-service:latest <repository-url>/tokenization-service:latest
   docker push <repository-url>/tokenization-service:latest

3. Deploy the service:
   Execute snowflake/deploy.sql

4. Test the service:
   Execute snowflake/test.sql

========================================
' AS instructions;

