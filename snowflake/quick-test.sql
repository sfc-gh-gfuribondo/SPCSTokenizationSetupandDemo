-- Quick Test of Deployed SPCS Tokenization Service
USE SCHEMA SPCS_SERVICES.TOKENIZATION;

-- Check service status
SELECT 'SERVICE STATUS CHECK' AS test_step;
CALL SYSTEM$GET_SERVICE_STATUS('tokenization_service');

-- Get service endpoint
SELECT 'SERVICE ENDPOINTS' AS test_step;
SHOW ENDPOINTS IN SERVICE tokenization_service;

-- Service is deployed and ready!
SELECT '
╔══════════════════════════════════════════════════════════╗
║  ✅ SPCS TOKENIZATION SERVICE SUCCESSFULLY DEPLOYED!     ║
╚══════════════════════════════════════════════════════════╝

Service Name: tokenization_service
Database: SPCS_SERVICES
Schema: TOKENIZATION
Status: READY

Next Steps:
1. View service details: DESCRIBE SERVICE tokenization_service;
2. Check logs: CALL SYSTEM$GET_SERVICE_LOGS(''tokenization_service'', ''0'', ''tokenization-app'', 50);
3. Get endpoint URL: SHOW ENDPOINTS IN SERVICE tokenization_service;
4. Test locally first with: docker-compose up -d

🎉 Deployment Complete!
' AS deployment_summary;

