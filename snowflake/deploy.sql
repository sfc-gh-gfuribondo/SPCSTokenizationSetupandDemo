-- ============================================================================
-- Deploy Tokenization Service to SPCS
-- ============================================================================

USE ROLE SYSADMIN;
USE DATABASE SPCS_SERVICES;
USE SCHEMA TOKENIZATION;

-- ============================================================================
-- Step 1: Create Service (with both Vault and Tokenization containers)
-- ============================================================================

CREATE SERVICE IF NOT EXISTS tokenization_service
  IN COMPUTE POOL tokenization_pool
  FROM SPECIFICATION $$
spec:
  containers:
    # HashiCorp Vault Container
    - name: vault
      image: /spcs_services/tokenization/tokenization_repo/vault:latest
      env:
        VAULT_DEV_ROOT_TOKEN_ID: root
        VAULT_DEV_LISTEN_ADDRESS: "0.0.0.0:8200"
        VAULT_ADDR: "http://0.0.0.0:8200"
      resources:
        requests:
          memory: 512Mi
          cpu: "0.5"
        limits:
          memory: 1Gi
          cpu: "1"
      readinessProbe:
        httpGet:
          path: /v1/sys/health
          port: 8200
        initialDelaySeconds: 10
        periodSeconds: 10
        timeoutSeconds: 5
      volumeMounts:
        - name: vault-data
          mountPath: /vault/file
    
    # Tokenization Service Container
    - name: tokenization-app
      image: /spcs_services/tokenization/tokenization_repo/tokenization-service:latest
      env:
        VAULT_URI: "http://localhost:8200"
        VAULT_TOKEN:
          secretKeyRef: vault_root_token
        SPRING_PROFILES_ACTIVE: "production"
      resources:
        requests:
          memory: 1Gi
          cpu: "0.5"
        limits:
          memory: 2Gi
          cpu: "2"
      readinessProbe:
        httpGet:
          path: /api/v1/health
          port: 8080
        initialDelaySeconds: 30
        periodSeconds: 10
        timeoutSeconds: 5
        failureThreshold: 3
      livenessProbe:
        httpGet:
          path: /api/v1/health
          port: 8080
        initialDelaySeconds: 60
        periodSeconds: 30
        timeoutSeconds: 5
        failureThreshold: 3

  volumes:
    - name: vault-data
      source: local
      
  endpoints:
    - name: tokenization-endpoint
      port: 8080
      public: true
      
  networkPolicyConfig:
    allowInternetEgress: true
$$
  MIN_INSTANCES = 1
  MAX_INSTANCES = 3
  AUTO_RESUME = TRUE
  EXTERNAL_ACCESS_INTEGRATIONS = (tokenization_external_access)
  COMMENT = 'Enterprise tokenization service with HashiCorp Vault';

-- ============================================================================
-- Step 2: Monitor Service Deployment
-- ============================================================================

-- Check service status
SHOW SERVICES IN SCHEMA TOKENIZATION;

-- Describe service
DESC SERVICE tokenization_service;

-- Get service endpoint
SHOW ENDPOINTS IN SERVICE tokenization_service;

-- View service status (wait for READY state)
SELECT 
    SYSTEM$GET_SERVICE_STATUS('tokenization_service') AS service_status;

-- ============================================================================
-- Step 3: Create SQL Functions (UDFs) to Call the Service
-- ============================================================================

-- Tokenize function
CREATE OR REPLACE FUNCTION tokenize_data(
  data VARCHAR,
  data_type VARCHAR DEFAULT 'custom'
)
RETURNS VARIANT
SERVICE = tokenization_service
ENDPOINT = tokenization-endpoint
MAX_BATCH_ROWS = 100
AS '/api/v1/tokenize';

-- Detokenize function
CREATE OR REPLACE FUNCTION detokenize_data(
  token VARCHAR,
  data_type VARCHAR DEFAULT 'custom'
)
RETURNS VARIANT
SERVICE = tokenization_service
ENDPOINT = tokenization-endpoint
MAX_BATCH_ROWS = 100
AS '/api/v1/detokenize';

-- Batch tokenize function
CREATE OR REPLACE FUNCTION batch_tokenize(
  items VARIANT
)
RETURNS VARIANT
SERVICE = tokenization_service
ENDPOINT = tokenization-endpoint
MAX_BATCH_ROWS = 1000
AS '/api/v1/batch/tokenize';

-- ============================================================================
-- Step 4: Create Stored Procedures for Common Operations
-- ============================================================================

-- Procedure to tokenize a table column
CREATE OR REPLACE PROCEDURE tokenize_table_column(
    source_table VARCHAR,
    source_column VARCHAR,
    target_column VARCHAR,
    data_type VARCHAR
)
RETURNS VARCHAR
LANGUAGE SQL
AS
$$
DECLARE
    update_sql VARCHAR;
BEGIN
    update_sql := 'UPDATE ' || :source_table || 
                  ' SET ' || :target_column || 
                  ' = tokenize_data(' || :source_column || ', ''' || :data_type || ''')';
    
    EXECUTE IMMEDIATE :update_sql;
    
    RETURN 'Tokenization complete for ' || :source_table || '.' || :source_column;
END;
$$;

-- Procedure to detokenize a table column
CREATE OR REPLACE PROCEDURE detokenize_table_column(
    source_table VARCHAR,
    source_column VARCHAR,
    target_column VARCHAR,
    data_type VARCHAR
)
RETURNS VARCHAR
LANGUAGE SQL
AS
$$
DECLARE
    update_sql VARCHAR;
BEGIN
    update_sql := 'UPDATE ' || :source_table || 
                  ' SET ' || :target_column || 
                  ' = detokenize_data(' || :source_column || ', ''' || :data_type || ''')';
    
    EXECUTE IMMEDIATE :update_sql;
    
    RETURN 'Detokenization complete for ' || :source_table || '.' || :source_column;
END;
$$;

-- ============================================================================
-- Step 5: Grant Permissions on Functions
-- ============================================================================

GRANT USAGE ON FUNCTION tokenize_data(VARCHAR, VARCHAR) TO ROLE PUBLIC;
GRANT USAGE ON FUNCTION detokenize_data(VARCHAR, VARCHAR) TO ROLE PUBLIC;
GRANT USAGE ON FUNCTION batch_tokenize(VARIANT) TO ROLE PUBLIC;

GRANT USAGE ON PROCEDURE tokenize_table_column(VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO ROLE SYSADMIN;
GRANT USAGE ON PROCEDURE detokenize_table_column(VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO ROLE SYSADMIN;

-- ============================================================================
-- Step 6: Create Views for Monitoring
-- ============================================================================

CREATE OR REPLACE VIEW tokenization_service_metrics AS
SELECT 
    CURRENT_TIMESTAMP() AS metric_timestamp,
    SYSTEM$GET_SERVICE_STATUS('tokenization_service') AS service_status,
    PARSE_JSON(SYSTEM$GET_SERVICE_STATUS('tokenization_service')) AS status_details;

-- ============================================================================
-- Display Deployment Summary
-- ============================================================================

SELECT '
========================================
DEPLOYMENT COMPLETE!
========================================

Service Name: tokenization_service
Status: ' || SYSTEM$GET_SERVICE_STATUS('tokenization_service') || '

Available Functions:
- tokenize_data(data, data_type)
- detokenize_data(token, data_type)
- batch_tokenize(items)

Test the service:
  SELECT tokenize_data(''test-data'', ''custom'');

View service logs:
  CALL SYSTEM$GET_SERVICE_LOGS(''tokenization_service'', ''0'', ''tokenization-app'', 100);

========================================
' AS deployment_summary;

-- ============================================================================
-- Service Management Commands (commented out)
-- ============================================================================

-- View service logs
-- CALL SYSTEM$GET_SERVICE_LOGS('tokenization_service', '0', 'tokenization-app', 100);
-- CALL SYSTEM$GET_SERVICE_LOGS('tokenization_service', '0', 'vault', 100);

-- Suspend service
-- ALTER SERVICE tokenization_service SUSPEND;

-- Resume service
-- ALTER SERVICE tokenization_service RESUME;

-- Drop service (if needed)
-- DROP SERVICE IF EXISTS tokenization_service;

-- Restart service
-- ALTER SERVICE tokenization_service SUSPEND;
-- ALTER SERVICE tokenization_service RESUME;

