#!/bin/bash

# CoreReputation Deployment Script for EC2
# Run this script on your EC2 instance after cloning the repo

set -e

echo "========================================="
echo "CoreReputation Deployment Script"
echo "========================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Check if running on EC2 (basic check)
if [[ ! $(hostname) =~ ^ip-[0-9] ]]; then
    echo -e "${RED}Warning: This doesn't look like an EC2 instance!${NC}"
    echo -e "${YELLOW}This script should be run on EC2, not your MacBook.${NC}"
    read -p "Continue anyway? (y/N): " confirm
    if [[ $confirm != [yY] ]]; then
        exit 1
    fi
fi

# Step 1: Get Docker Hub username
echo -e "${YELLOW}Step 1: Docker Hub Configuration${NC}"
read -p "Enter your Docker Hub username: " DOCKER_USERNAME
if [ -z "$DOCKER_USERNAME" ]; then
    echo -e "${RED}Error: Docker Hub username is required!${NC}"
    exit 1
fi

# Step 2: Get MongoDB URI
echo -e "\n${YELLOW}Step 2: MongoDB Configuration${NC}"
read -p "Enter your MongoDB URI (or press Enter for dummy): " MONGO_URI
if [ -z "$MONGO_URI" ]; then
    MONGO_URI="mongodb://dummy"
    echo -e "${YELLOW}Using dummy MongoDB URI for testing${NC}"
fi

# Step 3: Get JWT Secret
echo -e "\n${YELLOW}Step 3: JWT Secret${NC}"
read -p "Enter JWT secret (or press Enter for auto-generate): " JWT_SECRET
if [ -z "$JWT_SECRET" ]; then
    JWT_SECRET=$(openssl rand -base64 32)
    echo -e "${GREEN}Generated JWT secret: $JWT_SECRET${NC}"
fi

# Step 4: Update k8s-deployment.yaml with actual values
echo -e "\n${YELLOW}Step 4: Updating Kubernetes deployment file...${NC}"
sed -i.bak "s|YOUR_DOCKERHUB_USERNAME|$DOCKER_USERNAME|g" k8s-deployment.yaml
sed -i.bak "s|mongodb://your-mongo-uri-here|$MONGO_URI|g" k8s-deployment.yaml
sed -i.bak "s|your-jwt-secret-here|$JWT_SECRET|g" k8s-deployment.yaml
echo -e "${GREEN}✓ k8s-deployment.yaml updated${NC}"

# Step 5: Build Docker image
echo -e "\n${YELLOW}Step 5: Building Docker image...${NC}"
echo "This may take 5-10 minutes..."
docker build -t $DOCKER_USERNAME/corereputation:1.0 .
echo -e "${GREEN}✓ Docker image built successfully${NC}"

# Step 6: Test Docker image (optional)
echo -e "\n${YELLOW}Step 6: Test Docker image locally?${NC}"
read -p "Test the image before pushing? (y/N): " test_confirm
if [[ $test_confirm == [yY] ]]; then
    echo "Starting container on port 3000..."
    echo "Press Ctrl+C to stop the test"
    docker run -p 3000:3000 \
        -e MONGODB_URI=$MONGO_URI \
        -e JWT_SECRET=$JWT_SECRET \
        $DOCKER_USERNAME/corereputation:1.0
fi

# Step 7: Push to Docker Hub
echo -e "\n${YELLOW}Step 7: Pushing image to Docker Hub...${NC}"
read -p "Ready to push to Docker Hub? (y/N): " push_confirm
if [[ $push_confirm == [yY] ]]; then
    docker login
    docker push $DOCKER_USERNAME/corereputation:1.0
    echo -e "${GREEN}✓ Image pushed to Docker Hub${NC}"
else
    echo -e "${YELLOW}Skipping Docker Hub push${NC}"
fi

# Step 8: Start Minikube
echo -e "\n${YELLOW}Step 8: Starting Minikube...${NC}"
minikube status || minikube start --driver=docker
echo -e "${GREEN}✓ Minikube is running${NC}"

# Step 9: Deploy to Kubernetes
echo -e "\n${YELLOW}Step 9: Deploying to Kubernetes...${NC}"
read -p "Deploy to Kubernetes now? (y/N): " deploy_confirm
if [[ $deploy_confirm == [yY] ]]; then
    kubectl apply -f k8s-deployment.yaml
    echo -e "${GREEN}✓ Deployed to Kubernetes${NC}"
    
    echo -e "\n${YELLOW}Waiting for pods to be ready...${NC}"
    kubectl wait --for=condition=ready pod -l app=corereputation --timeout=120s || true
    
    echo -e "\n${GREEN}Deployment Status:${NC}"
    kubectl get pods -l app=corereputation
    kubectl get services corereputation-service
    
    echo -e "\n${YELLOW}To access your application:${NC}"
    echo "Run: minikube service corereputation-service --url"
    echo "Or: kubectl port-forward service/corereputation-service 3000:3000"
else
    echo -e "${YELLOW}Skipping Kubernetes deployment${NC}"
fi

echo -e "\n========================================="
echo -e "${GREEN}Deployment script completed!${NC}"
echo "========================================="
echo ""
echo -e "${YELLOW}Useful commands:${NC}"
echo "  kubectl get pods                    # Check pod status"
echo "  kubectl logs -l app=corereputation  # View logs"
echo "  kubectl get services                # Check services"
echo "  minikube service corereputation-service --url  # Get URL"
echo ""
echo -e "${YELLOW}Configuration saved:${NC}"
echo "  Docker image: $DOCKER_USERNAME/corereputation:1.0"
echo "  MongoDB URI: $MONGO_URI"
echo "  JWT Secret: $JWT_SECRET"
echo ""
