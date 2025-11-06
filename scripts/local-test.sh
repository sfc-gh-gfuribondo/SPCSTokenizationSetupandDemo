#!/bin/bash

# ============================================================================
# Local Testing Script for Tokenization Service
# Tests the service running locally with Docker Compose
# ============================================================================

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

API_URL="http://localhost:8080/api/v1"

echo -e "${BLUE}======================================"
echo -e "Tokenization Service Local Test Suite"
echo -e "======================================${NC}"
echo ""

# Function to wait for service
wait_for_service() {
    echo -e "${YELLOW}Waiting for service to be ready...${NC}"
    max_attempts=30
    attempt=0
    
    while [ $attempt -lt $max_attempts ]; do
        if curl -s "${API_URL}/health" > /dev/null 2>&1; then
            echo -e "${GREEN}✓ Service is ready!${NC}"
            return 0
        fi
        attempt=$((attempt + 1))
        echo -n "."
        sleep 2
    done
    
    echo -e "${RED}✗ Service failed to start${NC}"
    exit 1
}

# Test 1: Health Check
test_health() {
    echo -e "\n${BLUE}Test 1: Health Check${NC}"
    response=$(curl -s "${API_URL}/health")
    echo "$response" | jq .
    
    status=$(echo "$response" | jq -r '.status')
    if [ "$status" = "healthy" ]; then
        echo -e "${GREEN}✓ Health check passed${NC}"
    else
        echo -e "${RED}✗ Health check failed${NC}"
    fi
}

# Test 2: Simple Tokenization
test_tokenize() {
    echo -e "\n${BLUE}Test 2: Simple Tokenization${NC}"
    response=$(curl -s -X POST "${API_URL}/tokenize" \
        -H "Content-Type: application/json" \
        -d '{
            "data": "test-sensitive-data-12345",
            "data_type": "custom"
        }')
    
    echo "$response" | jq .
    
    token=$(echo "$response" | jq -r '.token')
    if [ "$token" != "null" ] && [ -n "$token" ]; then
        echo -e "${GREEN}✓ Tokenization successful${NC}"
        echo "Token: $token"
        export TEST_TOKEN="$token"
    else
        echo -e "${RED}✗ Tokenization failed${NC}"
    fi
}

# Test 3: Credit Card Tokenization
test_credit_card() {
    echo -e "\n${BLUE}Test 3: Credit Card Tokenization${NC}"
    response=$(curl -s -X POST "${API_URL}/tokenize" \
        -H "Content-Type: application/json" \
        -d '{
            "data": "4111-1111-1111-1111",
            "data_type": "credit_card"
        }')
    
    echo "$response" | jq .
    
    token=$(echo "$response" | jq -r '.token')
    if [ "$token" != "null" ]; then
        echo -e "${GREEN}✓ Credit card tokenization successful${NC}"
        export CC_TOKEN="$token"
    else
        echo -e "${RED}✗ Credit card tokenization failed${NC}"
    fi
}

# Test 4: Detokenization
test_detokenize() {
    echo -e "\n${BLUE}Test 4: Detokenization${NC}"
    
    if [ -z "$TEST_TOKEN" ]; then
        echo -e "${YELLOW}⚠ Skipping - no token available${NC}"
        return
    fi
    
    response=$(curl -s -X POST "${API_URL}/detokenize" \
        -H "Content-Type: application/json" \
        -d "{
            \"token\": \"$TEST_TOKEN\",
            \"data_type\": \"custom\"
        }")
    
    echo "$response" | jq .
    
    data=$(echo "$response" | jq -r '.data')
    if [ "$data" = "test-sensitive-data-12345" ]; then
        echo -e "${GREEN}✓ Detokenization successful - data matches!${NC}"
    else
        echo -e "${RED}✗ Detokenization failed or data mismatch${NC}"
    fi
}

# Test 5: Batch Tokenization
test_batch_tokenize() {
    echo -e "\n${BLUE}Test 5: Batch Tokenization${NC}"
    response=$(curl -s -X POST "${API_URL}/batch/tokenize" \
        -H "Content-Type: application/json" \
        -d '{
            "items": [
                {"data": "data-item-1", "data_type": "custom"},
                {"data": "data-item-2", "data_type": "custom"},
                {"data": "data-item-3", "data_type": "custom"}
            ]
        }')
    
    echo "$response" | jq .
    
    successful=$(echo "$response" | jq -r '.successful')
    if [ "$successful" = "3" ]; then
        echo -e "${GREEN}✓ Batch tokenization successful (3/3)${NC}"
    else
        echo -e "${YELLOW}⚠ Batch tokenization partial success ($successful/3)${NC}"
    fi
}

# Test 6: Stats
test_stats() {
    echo -e "\n${BLUE}Test 6: Vault Statistics${NC}"
    response=$(curl -s "${API_URL}/stats")
    echo "$response" | jq .
    
    connected=$(echo "$response" | jq -r '.vault_connected')
    if [ "$connected" = "true" ]; then
        echo -e "${GREEN}✓ Vault is connected${NC}"
    else
        echo -e "${RED}✗ Vault is not connected${NC}"
    fi
}

# Test 7: Error Handling
test_error_handling() {
    echo -e "\n${BLUE}Test 7: Error Handling${NC}"
    response=$(curl -s -X POST "${API_URL}/tokenize" \
        -H "Content-Type: application/json" \
        -d '{"data_type": "custom"}')
    
    echo "$response" | jq .
    
    # Should get an error since 'data' field is missing
    if echo "$response" | grep -q "error" || echo "$response" | grep -q "Data field is required"; then
        echo -e "${GREEN}✓ Error handling works correctly${NC}"
    else
        echo -e "${YELLOW}⚠ Error handling may not be working as expected${NC}"
    fi
}

# Test 8: Performance Test
test_performance() {
    echo -e "\n${BLUE}Test 8: Performance Test (10 requests)${NC}"
    
    start_time=$(date +%s)
    
    for i in {1..10}; do
        curl -s -X POST "${API_URL}/tokenize" \
            -H "Content-Type: application/json" \
            -d "{\"data\": \"perf-test-$i\", \"data_type\": \"custom\"}" \
            > /dev/null
    done
    
    end_time=$(date +%s)
    duration=$((end_time - start_time))
    avg_time=$(echo "scale=2; $duration / 10" | bc)
    
    echo -e "Total time: ${duration}s"
    echo -e "Average time per request: ${avg_time}s"
    echo -e "${GREEN}✓ Performance test complete${NC}"
}

# Main execution
main() {
    wait_for_service
    test_health
    test_tokenize
    test_credit_card
    test_detokenize
    test_batch_tokenize
    test_stats
    test_error_handling
    test_performance
    
    echo -e "\n${BLUE}======================================"
    echo -e "Test Suite Complete!"
    echo -e "======================================${NC}"
    echo -e "${GREEN}All tests executed successfully!${NC}"
    echo ""
    echo "Next steps:"
    echo "  - Review test results above"
    echo "  - Check service logs: docker-compose logs tokenization-service"
    echo "  - Access Vault UI: http://localhost:8200 (token: root)"
    echo "  - Test API with Postman or curl"
    echo ""
}

# Run main
main

