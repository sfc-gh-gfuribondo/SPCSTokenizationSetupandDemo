#!/bin/bash

# ============================================================================
# Deploy Tokenization Service to Snowflake SPCS
# ============================================================================

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}======================================"
echo -e "SPCS Deployment Script"
echo -e "======================================${NC}"
echo ""

# Check prerequisites
check_prerequisites() {
    echo -e "${YELLOW}Checking prerequisites...${NC}"
    
    if ! command -v docker &> /dev/null; then
        echo -e "${RED}✗ Docker is not installed${NC}"
        exit 1
    fi
    
    if ! command -v mvn &> /dev/null; then
        echo -e "${RED}✗ Maven is not installed${NC}"
        exit 1
    fi
    
    echo -e "${GREEN}✓ Prerequisites check passed${NC}"
}

# Build the application
build_application() {
    echo -e "\n${YELLOW}Building Spring Boot application...${NC}"
    
    mvn clean package -DskipTests
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ Application built successfully${NC}"
    else
        echo -e "${RED}✗ Build failed${NC}"
        exit 1
    fi
}

# Build Docker images
build_images() {
    echo -e "\n${YELLOW}Building Docker images...${NC}"
    
    # Build tokenization service
    docker build -t tokenization-service:latest .
    
    # Pull Vault image
    docker pull hashicorp/vault:latest
    
    echo -e "${GREEN}✓ Docker images built${NC}"
}

# Get repository URL
get_repo_url() {
    echo -e "\n${YELLOW}Snowflake Image Repository Setup${NC}"
    echo ""
    echo "Please execute the following in Snowflake to get your repository URL:"
    echo -e "${BLUE}"
    echo "USE ROLE SYSADMIN;"
    echo "USE DATABASE SPCS_SERVICES;"
    echo "USE SCHEMA TOKENIZATION;"
    echo "SHOW IMAGE REPOSITORIES;"
    echo -e "${NC}"
    echo ""
    read -p "Enter your Snowflake image repository URL: " REPO_URL
    
    if [ -z "$REPO_URL" ]; then
        echo -e "${RED}✗ Repository URL is required${NC}"
        exit 1
    fi
    
    echo "Repository URL: $REPO_URL"
}

# Tag and push images
push_images() {
    echo -e "\n${YELLOW}Pushing images to Snowflake...${NC}"
    
    # Get Snowflake credentials
    read -p "Enter Snowflake username: " SF_USER
    
    # Login to Snowflake registry
    echo -e "${YELLOW}Logging into Snowflake registry...${NC}"
    docker login ${REPO_URL} -u ${SF_USER}
    
    # Tag and push tokenization service
    echo -e "${YELLOW}Pushing tokenization service...${NC}"
    docker tag tokenization-service:latest ${REPO_URL}/tokenization-service:latest
    docker push ${REPO_URL}/tokenization-service:latest
    
    # Tag and push vault
    echo -e "${YELLOW}Pushing Vault image...${NC}"
    docker tag hashicorp/vault:latest ${REPO_URL}/vault:latest
    docker push ${REPO_URL}/vault:latest
    
    echo -e "${GREEN}✓ Images pushed to Snowflake${NC}"
}

# Deploy to SPCS
deploy_to_spcs() {
    echo -e "\n${YELLOW}Deploying to SPCS...${NC}"
    echo ""
    echo "Please execute the following SQL scripts in Snowflake:"
    echo -e "${BLUE}"
    echo "1. snowflake/setup.sql (if not already run)"
    echo "2. snowflake/deploy.sql"
    echo -e "${NC}"
    echo ""
    read -p "Press Enter when deployment is complete..."
}

# Test deployment
test_deployment() {
    echo -e "\n${YELLOW}Testing deployment...${NC}"
    echo ""
    echo "Please execute the following in Snowflake:"
    echo -e "${BLUE}"
    echo "@snowflake/test.sql"
    echo -e "${NC}"
    echo ""
}

# Display summary
display_summary() {
    echo -e "\n${BLUE}======================================"
    echo -e "Deployment Complete!"
    echo -e "======================================${NC}"
    echo ""
    echo -e "${GREEN}Your tokenization service is now deployed on SPCS!${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Test the service in Snowflake:"
    echo "     SELECT tokenize_data('test-data', 'custom');"
    echo ""
    echo "  2. View service status:"
    echo "     SHOW SERVICES IN SCHEMA SPCS_SERVICES.TOKENIZATION;"
    echo ""
    echo "  3. Check service logs:"
    echo "     CALL SYSTEM\$GET_SERVICE_LOGS('tokenization_service', '0', 'tokenization-app', 100);"
    echo ""
    echo "  4. Monitor service:"
    echo "     SELECT * FROM tokenization_service_metrics;"
    echo ""
}

# Main execution
main() {
    check_prerequisites
    
    echo ""
    read -p "Build application? (y/n) " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        build_application
    fi
    
    echo ""
    read -p "Build Docker images? (y/n) " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        build_images
    fi
    
    echo ""
    read -p "Push images to Snowflake? (y/n) " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        get_repo_url
        push_images
    fi
    
    deploy_to_spcs
    test_deployment
    display_summary
}

# Run main
main

