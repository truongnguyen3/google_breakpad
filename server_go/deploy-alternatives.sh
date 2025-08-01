#!/bin/bash
# Simple deployment scripts for various platforms

# Railway deployment
railway_deploy() {
    echo "Deploying to Railway..."
    railway login
    railway link
    railway up
}

# Render deployment
render_deploy() {
    echo "Deploying to Render..."
    echo "1. Connect your GitHub repo to Render"
    echo "2. Create a new Web Service"
    echo "3. Use Docker runtime"
    echo "4. Set environment variables in Render dashboard"
}

# Google Cloud Run deployment
cloudrun_deploy() {
    local PROJECT_ID=$1
    local IMAGE_NAME="breakpad-server"
    
    echo "Deploying to Google Cloud Run..."
    
    # Build and push image
    docker build -t gcr.io/$PROJECT_ID/$IMAGE_NAME .
    docker push gcr.io/$PROJECT_ID/$IMAGE_NAME
    
    # Deploy to Cloud Run
    gcloud run deploy $IMAGE_NAME \
        --image gcr.io/$PROJECT_ID/$IMAGE_NAME \
        --platform managed \
        --region us-central1 \
        --allow-unauthenticated \
        --port 8080 \
        --memory 512Mi \
        --cpu 1 \
        --max-instances 10
}

# AWS Fargate deployment
fargate_deploy() {
    echo "Deploying to AWS Fargate..."
    
    # Create ECS cluster
    aws ecs create-cluster --cluster-name breakpad-cluster
    
    # Register task definition
    aws ecs register-task-definition \
        --cli-input-json file://fargate-task-definition.json
    
    # Create service
    aws ecs create-service \
        --cluster breakpad-cluster \
        --service-name breakpad-service \
        --task-definition breakpad-task \
        --desired-count 2 \
        --launch-type FARGATE \
        --network-configuration "awsvpcConfiguration={subnets=[subnet-xxx],securityGroups=[sg-xxx],assignPublicIp=ENABLED}"
}

# Azure Container Instances deployment
aci_deploy() {
    local RESOURCE_GROUP="breakpad-rg"
    local CONTAINER_NAME="breakpad-server"
    
    echo "Deploying to Azure Container Instances..."
    
    # Create resource group
    az group create --name $RESOURCE_GROUP --location eastus
    
    # Create container instance
    az container create \
        --resource-group $RESOURCE_GROUP \
        --name $CONTAINER_NAME \
        --image breakpad-server:latest \
        --cpu 1 \
        --memory 1 \
        --ports 8080 \
        --dns-name-label breakpad-server-unique \
        --environment-variables PORT=8080
}

# Kubernetes deployment
k8s_deploy() {
    echo "Deploying to Kubernetes..."
    
    # Apply manifests
    kubectl apply -f k8s/
    
    # Wait for deployment
    kubectl rollout status deployment/breakpad-server
    
    # Get service URL
    kubectl get service breakpad-service
}

# Docker Compose deployment
compose_deploy() {
    echo "Deploying with Docker Compose..."
    
    # Create production compose file
    cat > docker-compose.prod.yml << EOF
version: '3.8'

services:
  breakpad-server:
    image: breakpad-server:latest
    ports:
      - "80:8080"
    volumes:
      - ./data:/app/data
      - ./database:/app/database
    environment:
      - PORT=8080
      - DATABASE=/app/database/breakpad.db
      - STORAGE=/app/data
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8080/health"]
      interval: 30s
      timeout: 10s
      retries: 3

  nginx:
    image: nginx:alpine
    ports:
      - "443:443"
    volumes:
      - ./nginx.conf:/etc/nginx/nginx.conf
      - ./ssl:/etc/ssl
    depends_on:
      - breakpad-server
    restart: unless-stopped
EOF
    
    docker-compose -f docker-compose.prod.yml up -d
}

# Usage function
usage() {
    echo "Usage: $0 [railway|render|cloudrun|fargate|aci|k8s|compose]"
    echo ""
    echo "Examples:"
    echo "  $0 cloudrun your-gcp-project-id"
    echo "  $0 k8s"
    echo "  $0 compose"
}

# Main script
case "$1" in
    railway)
        railway_deploy
        ;;
    render)
        render_deploy
        ;;
    cloudrun)
        if [ -z "$2" ]; then
            echo "Error: GCP Project ID required for Cloud Run"
            usage
            exit 1
        fi
        cloudrun_deploy "$2"
        ;;
    fargate)
        fargate_deploy
        ;;
    aci)
        aci_deploy
        ;;
    k8s)
        k8s_deploy
        ;;
    compose)
        compose_deploy
        ;;
    *)
        usage
        exit 1
        ;;
esac
