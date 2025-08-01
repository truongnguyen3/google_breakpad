#!/bin/bash

# Terraform deployment script for Breakpad Go Server
# Usage: ./deploy-terraform.sh [aws|gcp|azure] [dev|staging|prod]

set -e

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Default values
PLATFORM=${1:-aws}
ENVIRONMENT=${2:-dev}
ACTION=${3:-apply}

echo -e "${GREEN}🚀 Breakpad Go Server Terraform Deployment${NC}"
echo "========================================"
echo "Platform: $PLATFORM"
echo "Environment: $ENVIRONMENT"
echo "Action: $ACTION"
echo ""

# Validate platform
if [[ ! "$PLATFORM" =~ ^(aws|gcp|azure)$ ]]; then
    echo -e "${RED}❌ Error: Platform must be one of: aws, gcp, azure${NC}"
    exit 1
fi

# Validate environment
if [[ ! "$ENVIRONMENT" =~ ^(dev|staging|prod)$ ]]; then
    echo -e "${RED}❌ Error: Environment must be one of: dev, staging, prod${NC}"
    exit 1
fi

# Validate action
if [[ ! "$ACTION" =~ ^(plan|apply|destroy|output)$ ]]; then
    echo -e "${RED}❌ Error: Action must be one of: plan, apply, destroy, output${NC}"
    exit 1
fi

# Check if terraform is installed
if ! command -v terraform &> /dev/null; then
    echo -e "${RED}❌ Error: Terraform is not installed${NC}"
    echo "Please install Terraform: https://terraform.io/downloads"
    exit 1
fi

# Check if terraform.tfvars exists
TFVARS_FILE="terraform.tfvars"
EXAMPLE_FILE="terraform.tfvars.$PLATFORM.example"

if [[ ! -f "$TFVARS_FILE" ]]; then
    if [[ -f "$EXAMPLE_FILE" ]]; then
        echo -e "${YELLOW}⚠️  terraform.tfvars not found. Creating from example...${NC}"
        cp "$EXAMPLE_FILE" "$TFVARS_FILE"
        echo -e "${YELLOW}📝 Please edit terraform.tfvars with your configuration before proceeding${NC}"
        
        # Ask user if they want to edit now
        read -p "Do you want to edit terraform.tfvars now? (y/n): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            ${EDITOR:-vim} "$TFVARS_FILE"
        else
            echo -e "${YELLOW}⚠️  Please edit terraform.tfvars manually and run this script again${NC}"
            exit 1
        fi
    else
        echo -e "${RED}❌ Error: No terraform.tfvars file found and no example available${NC}"
        exit 1
    fi
fi

# Verify required variables are set for platform
echo -e "${YELLOW}🔍 Validating configuration...${NC}"

case $PLATFORM in
    aws)
        if ! grep -q "deployment_target.*=.*\"aws\"" "$TFVARS_FILE"; then
            echo -e "${RED}❌ Error: deployment_target must be set to 'aws' in terraform.tfvars${NC}"
            exit 1
        fi
        
        # Check AWS credentials
        if ! aws sts get-caller-identity &> /dev/null; then
            echo -e "${RED}❌ Error: AWS credentials not configured${NC}"
            echo "Run: aws configure"
            exit 1
        fi
        echo -e "${GREEN}✅ AWS credentials configured${NC}"
        ;;
    gcp)
        if ! grep -q "deployment_target.*=.*\"gcp\"" "$TFVARS_FILE"; then
            echo -e "${RED}❌ Error: deployment_target must be set to 'gcp' in terraform.tfvars${NC}"
            exit 1
        fi
        
        if ! grep -q "gcp_project_id.*=.*\".*\"" "$TFVARS_FILE" || grep -q "gcp_project_id.*=.*\"your-gcp-project-id\"" "$TFVARS_FILE"; then
            echo -e "${RED}❌ Error: gcp_project_id must be set in terraform.tfvars${NC}"
            exit 1
        fi
        
        # Check GCP authentication
        if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" | head -1 &> /dev/null; then
            echo -e "${RED}❌ Error: GCP credentials not configured${NC}"
            echo "Run: gcloud auth application-default login"
            exit 1
        fi
        echo -e "${GREEN}✅ GCP credentials configured${NC}"
        ;;
    azure)
        if ! grep -q "deployment_target.*=.*\"azure\"" "$TFVARS_FILE"; then
            echo -e "${RED}❌ Error: deployment_target must be set to 'azure' in terraform.tfvars${NC}"
            exit 1
        fi
        
        # Check Azure authentication
        if ! az account show &> /dev/null; then
            echo -e "${RED}❌ Error: Azure credentials not configured${NC}"
            echo "Run: az login"
            exit 1
        fi
        echo -e "${GREEN}✅ Azure credentials configured${NC}"
        ;;
esac

# Create workspace for environment if it doesn't exist
echo -e "${YELLOW}🏗️  Setting up Terraform workspace: $ENVIRONMENT${NC}"
terraform workspace select "$ENVIRONMENT" 2>/dev/null || terraform workspace new "$ENVIRONMENT"

# Initialize Terraform
echo -e "${YELLOW}🔧 Initializing Terraform...${NC}"
terraform init

# Execute the requested action
case $ACTION in
    plan)
        echo -e "${YELLOW}📋 Planning deployment...${NC}"
        terraform plan -var-file="$TFVARS_FILE"
        ;;
    apply)
        echo -e "${YELLOW}🚀 Applying deployment...${NC}"
        terraform apply -var-file="$TFVARS_FILE" -auto-approve
        
        echo -e "${GREEN}✅ Deployment completed!${NC}"
        echo ""
        echo -e "${YELLOW}📊 Deployment Information:${NC}"
        terraform output
        
        # Show application URL
        APP_URL=$(terraform output -raw application_url 2>/dev/null || echo "Not available")
        if [[ "$APP_URL" != "Not available" && "$APP_URL" != "pending" ]]; then
            echo ""
            echo -e "${GREEN}🌐 Application URL: $APP_URL${NC}"
            echo -e "${GREEN}📊 Dashboard URL: $APP_URL${NC}"
            echo -e "${GREEN}📤 Upload Endpoint: $APP_URL/api/upload${NC}"
        fi
        ;;
    destroy)
        echo -e "${RED}🗑️  WARNING: This will destroy all resources!${NC}"
        read -p "Are you sure you want to destroy the $ENVIRONMENT environment on $PLATFORM? (yes/no): " -r
        if [[ $REPLY == "yes" ]]; then
            terraform destroy -var-file="$TFVARS_FILE" -auto-approve
            echo -e "${GREEN}✅ Resources destroyed successfully${NC}"
        else
            echo -e "${YELLOW}❌ Destruction cancelled${NC}"
        fi
        ;;
    output)
        echo -e "${YELLOW}📊 Current deployment outputs:${NC}"
        terraform output
        ;;
esac

echo ""
echo -e "${GREEN}✅ Script completed successfully!${NC}"
