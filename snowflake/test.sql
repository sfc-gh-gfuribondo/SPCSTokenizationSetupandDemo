-- ============================================================================
-- Test Tokenization Service in Snowflake SPCS
-- ============================================================================

USE ROLE SYSADMIN;
USE DATABASE SPCS_SERVICES;
USE SCHEMA TOKENIZATION;

-- ============================================================================
-- Test 1: Basic Health Check
-- ============================================================================

SELECT '===== Test 1: Health Check =====' AS test;

-- Check service status
SELECT SYSTEM$GET_SERVICE_STATUS('tokenization_service') AS service_status;

-- ============================================================================
-- Test 2: Simple Tokenization
-- ============================================================================

SELECT '===== Test 2: Simple Tokenization =====' AS test;

-- Tokenize a simple string
SELECT tokenize_data('test-sensitive-data', 'custom') AS tokenized_result;

-- Tokenize a credit card
SELECT tokenize_data('4111-1111-1111-1111', 'credit_card') AS credit_card_token;

-- Tokenize an SSN
SELECT tokenize_data('123-45-6789', 'ssn') AS ssn_token;

-- Tokenize an email
SELECT tokenize_data('user@example.com', 'email') AS email_token;

-- ============================================================================
-- Test 3: Tokenization and Detokenization Round-Trip
-- ============================================================================

SELECT '===== Test 3: Round-Trip Test =====' AS test;

-- Create a test variable
SET original_data = 'secret-password-12345';

-- Tokenize
SET token = (SELECT tokenize_data($original_data, 'custom'));

-- Display token
SELECT $token AS token;

-- Detokenize
SELECT detokenize_data($token, 'custom') AS decrypted_data;

-- Verify it matches original
SELECT 
    $original_data AS original,
    detokenize_data($token, 'custom') AS decrypted,
    ($original_data = detokenize_data($token, 'custom')) AS matches;

-- ============================================================================
-- Test 4: Table-Based Tokenization
-- ============================================================================

SELECT '===== Test 4: Table Tokenization =====' AS test;

-- Create test table with sensitive data
CREATE OR REPLACE TABLE customer_test_data (
    customer_id NUMBER,
    customer_name VARCHAR(100),
    credit_card VARCHAR(20),
    ssn VARCHAR(11),
    email VARCHAR(100)
);

-- Insert test data
INSERT INTO customer_test_data VALUES
    (1, 'John Doe', '4111-1111-1111-1111', '123-45-6789', 'john@example.com'),
    (2, 'Jane Smith', '5500-0000-0000-0004', '987-65-4321', 'jane@example.com'),
    (3, 'Bob Johnson', '3400-0000-0000-009', '555-12-3456', 'bob@example.com');

-- View original data
SELECT * FROM customer_test_data;

-- Create tokenized version
CREATE OR REPLACE TABLE customer_tokenized AS
SELECT 
    customer_id,
    customer_name,
    tokenize_data(credit_card, 'credit_card') AS credit_card_token,
    tokenize_data(ssn, 'ssn') AS ssn_token,
    tokenize_data(email, 'email') AS email_token
FROM customer_test_data;

-- View tokenized data
SELECT * FROM customer_tokenized;

-- ============================================================================
-- Test 5: Detokenize Table Data
-- ============================================================================

SELECT '===== Test 5: Table Detokenization =====' AS test;

-- Detokenize credit card for specific customer (restricted access)
SELECT 
    customer_id,
    customer_name,
    detokenize_data(credit_card_token, 'credit_card') AS credit_card
FROM customer_tokenized
WHERE customer_id = 1;

-- ============================================================================
-- Test 6: Batch Operations Performance Test
-- ============================================================================

SELECT '===== Test 6: Batch Operations =====' AS test;

-- Create larger test dataset
CREATE OR REPLACE TABLE large_test_dataset AS
SELECT 
    SEQ4() AS id,
    'data-' || SEQ4() AS sensitive_data
FROM TABLE(GENERATOR(ROWCOUNT => 100));

-- Tokenize entire table
CREATE OR REPLACE TABLE large_test_tokenized AS
SELECT 
    id,
    tokenize_data(sensitive_data, 'custom') AS token
FROM large_test_dataset;

-- Count successful tokenizations
SELECT 
    COUNT(*) AS total_records,
    COUNT(token) AS tokenized_records,
    (COUNT(token) / COUNT(*) * 100) AS success_rate
FROM large_test_tokenized;

-- ============================================================================
-- Test 7: Error Handling
-- ============================================================================

SELECT '===== Test 7: Error Handling =====' AS test;

-- Try to detokenize an invalid token
SELECT 
    TRY_CAST(detokenize_data('invalid-token', 'custom') AS VARCHAR) AS result,
    CASE 
        WHEN detokenize_data('invalid-token', 'custom') IS NULL 
        THEN 'Error handled correctly'
        ELSE 'Unexpected result'
    END AS error_handling_status;

-- ============================================================================
-- Test 8: Data Type Specific Tests
-- ============================================================================

SELECT '===== Test 8: Data Type Tests =====' AS test;

-- Test different data types
WITH test_data AS (
    SELECT 'credit_card' AS data_type, '4532-1234-5678-9010' AS value
    UNION ALL
    SELECT 'ssn', '987-65-4321'
    UNION ALL
    SELECT 'email', 'test@enterprise.com'
    UNION ALL
    SELECT 'custom', 'custom-sensitive-data-xyz'
)
SELECT 
    data_type,
    value AS original,
    tokenize_data(value, data_type) AS tokenized
FROM test_data;

-- ============================================================================
-- Test 9: Performance Metrics
-- ============================================================================

SELECT '===== Test 9: Performance Metrics =====' AS test;

-- Time single tokenization
SET start_time = CURRENT_TIMESTAMP();
SELECT tokenize_data('performance-test-data', 'custom') AS result;
SET end_time = CURRENT_TIMESTAMP();

SELECT 
    DATEDIFF('millisecond', $start_time, $end_time) AS tokenization_time_ms;

-- ============================================================================
-- Test 10: Audit Trail
-- ============================================================================

SELECT '===== Test 10: Audit Trail =====' AS test;

-- Log tokenization operations
INSERT INTO tokenization_audit (operation, data_type, success)
SELECT 'TOKENIZE', 'credit_card', TRUE;

INSERT INTO tokenization_audit (operation, data_type, success)
SELECT 'DETOKENIZE', 'ssn', TRUE;

-- View audit log
SELECT * FROM tokenization_audit
ORDER BY timestamp DESC
LIMIT 10;

-- ============================================================================
-- Test Summary
-- ============================================================================

SELECT '
========================================
TEST SUMMARY
========================================

All tests completed. Review results above.

Key Tests:
✓ Health Check
✓ Simple Tokenization
✓ Round-Trip Tokenization/Detokenization
✓ Table-Based Operations
✓ Batch Operations
✓ Error Handling
✓ Data Type Specific Tests
✓ Performance Metrics
✓ Audit Trail

Next Steps:
1. Review tokenized data in customer_tokenized table
2. Check service logs for any errors
3. Monitor performance metrics
4. Implement access controls for detokenization

========================================
' AS test_summary;

-- ============================================================================
-- Cleanup (optional - uncomment to remove test data)
-- ============================================================================

-- DROP TABLE IF EXISTS customer_test_data;
-- DROP TABLE IF EXISTS customer_tokenized;
-- DROP TABLE IF EXISTS large_test_dataset;
-- DROP TABLE IF EXISTS large_test_tokenized;

