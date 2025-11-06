-- Simplified SPCS Deployment
USE ROLE SYSADMIN;
USE DATABASE SPCS_SERVICES;
USE SCHEMA TOKENIZATION;

-- Drop existing service if any
DROP SERVICE IF EXISTS tokenization_service;

-- Create simplified service (tokenization app only)
CREATE SERVICE tokenization_service
  IN COMPUTE POOL tokenization_pool
  FROM SPECIFICATION $$
spec:
  containers:
    - name: tokenization-app
      image: /spcs_services/tokenization/tokenization_repo/tokenization-service:latest
      env:
        VAULT_URI: "http://vault-service:8200"
        VAULT_TOKEN: "demo-token"
        SPRING_PROFILES_ACTIVE: "production"
  endpoints:
    - name: api
      port: 8080
      public: true
$$
  MIN_INSTANCES = 1
  MAX_INSTANCES = 2
  EXTERNAL_ACCESS_INTEGRATIONS = (tokenization_external_access)
  COMMENT = 'Tokenization service for demo';

-- Check status
SELECT 'Service created! Checking status...' AS status;
CALL SYSTEM$GET_SERVICE_STATUS('tokenization_service');

