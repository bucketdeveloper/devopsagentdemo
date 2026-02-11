#!/bin/bash

# Deployment script for Animal Topic API Lambda function
# This script packages the application code and deploys it to AWS Lambda

set -e

# Configuration
STACK_NAME="animal-topic-api"
REGION="${AWS_REGION:-us-east-1}"
ENVIRONMENT_NAME="animal-topic-api"

echo "=========================================="
echo "Animal Topic API - Lambda Deployment"
echo "=========================================="
echo "Stack Name: $STACK_NAME"
echo "Region: $REGION"
echo "Environment: $ENVIRONMENT_NAME"
echo ""

# Check AWS CLI is installed
if ! command -v aws &> /dev/null; then
    echo "Error: AWS CLI is not installed"
    exit 1
fi

# Check if authenticated
echo "Checking AWS authentication..."
aws sts get-caller-identity > /dev/null 2>&1 || {
    echo "Error: Not authenticated to AWS. Run 'aws configure' first."
    exit 1
}

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
echo "AWS Account: $ACCOUNT_ID"
echo ""

# Create deployment package
echo "Creating deployment package..."
rm -rf lambda-package lambda-package.zip
mkdir -p lambda-package

# Copy source code
cp -r src lambda-package/

# Install dependencies into package
echo "Installing dependencies..."
pip install -r requirements.txt -t lambda-package/ --quiet

# Create zip file
echo "Creating zip file..."
cd lambda-package
zip -r ../lambda-package.zip . -q
cd ..

echo "Package size: $(du -h lambda-package.zip | cut -f1)"
echo ""

# Deploy CloudFormation stack
echo "Deploying CloudFormation stack..."
aws cloudformation deploy \
    --template-file infrastructure/lambda-deployment.yaml \
    --stack-name $STACK_NAME \
    --parameter-overrides \
        EnvironmentName=$ENVIRONMENT_NAME \
        LogRetentionDays=7 \
    --capabilities CAPABILITY_NAMED_IAM \
    --region $REGION

echo ""
echo "Stack deployment complete!"
echo ""

# Get Lambda function name
FUNCTION_NAME=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --query 'Stacks[0].Outputs[?OutputKey==`LambdaFunctionName`].OutputValue' \
    --output text \
    --region $REGION)

echo "Updating Lambda function code..."
aws lambda update-function-code \
    --function-name $FUNCTION_NAME \
    --zip-file fileb://lambda-package.zip \
    --region $REGION \
    --no-cli-pager > /dev/null

echo "Waiting for function update to complete..."
aws lambda wait function-updated \
    --function-name $FUNCTION_NAME \
    --region $REGION

echo ""
echo "=========================================="
echo "Deployment Complete!"
echo "=========================================="

# Get API endpoint
API_ENDPOINT=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --query 'Stacks[0].Outputs[?OutputKey==`ApiEndpoint`].OutputValue' \
    --output text \
    --region $REGION)

echo ""
echo "API Endpoint: $API_ENDPOINT"
echo ""
echo "Test with:"
echo "  curl -X POST $API_ENDPOINT \\"
echo "    -H 'Content-Type: application/json' \\"
echo "    -d '{\"topic\": \"I love dogs and cats\"}'"
echo ""

# Cleanup
rm -rf lambda-package lambda-package.zip

echo "Deployment artifacts cleaned up."
