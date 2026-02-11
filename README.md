# Animal Topic API

A containerized HTTP service that analyzes JSON requests for animal-related content. The service receives JSON payloads with a "topic" field, detects if the topic contains animal references, and responds accordingly.

## Features

- REST API endpoint for animal topic detection
- JSON request parsing and validation
- CloudWatch logging for all requests
- CloudWatch metrics and alarms for error monitoring
- Containerized deployment on AWS ECS Fargate
- API Gateway integration with HTTPS support
- Infrastructure as Code using CloudFormation

## Architecture

```
Client → API Gateway (HTTPS:443) → ECS Fargate (HTTP:80) → CloudWatch (Logs & Metrics)
```

## Prerequisites

Before deploying the Animal Topic API, ensure you have:

1. **AWS CLI** - [Install AWS CLI](https://aws.amazon.com/cli/)
   ```bash
   aws --version  # Verify installation
   ```

2. **Docker** - [Install Docker](https://docs.docker.com/get-docker/)
   ```bash
   docker --version  # Verify installation
   ```

3. **AWS Account** with permissions for:
   - ECR (Elastic Container Registry)
   - ECS (Elastic Container Service)
   - API Gateway
   - CloudWatch
   - VPC and networking resources
   - IAM roles and policies
   - CloudFormation

4. **AWS CLI Configuration** - Configure with your credentials:
   ```bash
   aws configure
   ```

## Quick Start

### 1. Build and Push Docker Image to ECR

First, create an ECR repository and push your Docker image:

```bash
# Set your AWS region and account ID
export AWS_REGION=us-east-1
export AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

# Create ECR repository
aws ecr create-repository \
  --repository-name animal-topic-api \
  --region $AWS_REGION

# Authenticate Docker to ECR
aws ecr get-login-password --region $AWS_REGION | \
  docker login --username AWS --password-stdin \
  $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com

# Build Docker image
docker build -t animal-topic-api:latest .

# Tag image for ECR
docker tag animal-topic-api:latest \
  $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/animal-topic-api:latest

# Push to ECR
docker push $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/animal-topic-api:latest
```

### 2. Deploy CloudFormation Stack

#### Option A: Upload Templates to S3 (Recommended for Production)

```bash
# Create S3 bucket for CloudFormation templates
aws s3 mb s3://your-cloudformation-templates-bucket --region $AWS_REGION

# Upload nested templates using the provided script
cd infrastructure
./upload-templates.sh your-cloudformation-templates-bucket

# Deploy the master stack
aws cloudformation create-stack \
  --stack-name animal-topic-api \
  --template-body file://master.yaml \
  --parameters \
    ParameterKey=EnvironmentName,ParameterValue=animal-topic-api \
    ParameterKey=ContainerImage,ParameterValue=$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/animal-topic-api:latest \
    ParameterKey=DesiredTaskCount,ParameterValue=2 \
    ParameterKey=LogRetentionDays,ParameterValue=7 \
    ParameterKey=AlarmEmail,ParameterValue=your-email@example.com \
    ParameterKey=TemplatesBucketName,ParameterValue=your-cloudformation-templates-bucket \
    ParameterKey=TemplatesBucketPrefix,ParameterValue=cloudformation/animal-topic-api/ \
  --capabilities CAPABILITY_NAMED_IAM \
  --region $AWS_REGION
```

#### Option B: Deploy Without S3 (Development/Testing)

For simpler deployments, you can deploy individual stacks manually:

```bash
cd infrastructure

# 1. Deploy IAM roles
aws cloudformation create-stack \
  --stack-name animal-topic-api-iam \
  --template-body file://iam.yaml \
  --parameters ParameterKey=EnvironmentName,ParameterValue=animal-topic-api \
  --capabilities CAPABILITY_NAMED_IAM \
  --region $AWS_REGION

# 2. Deploy network infrastructure
aws cloudformation create-stack \
  --stack-name animal-topic-api-network \
  --template-body file://network.yaml \
  --parameters ParameterKey=EnvironmentName,ParameterValue=animal-topic-api \
  --region $AWS_REGION

# 3. Deploy CloudWatch resources
aws cloudformation create-stack \
  --stack-name animal-topic-api-cloudwatch \
  --template-body file://cloudwatch.yaml \
  --parameters \
    ParameterKey=EnvironmentName,ParameterValue=animal-topic-api \
    ParameterKey=LogRetentionDays,ParameterValue=7 \
  --region $AWS_REGION

# Wait for stacks to complete before proceeding
aws cloudformation wait stack-create-complete --stack-name animal-topic-api-iam
aws cloudformation wait stack-create-complete --stack-name animal-topic-api-network
aws cloudformation wait stack-create-complete --stack-name animal-topic-api-cloudwatch

# 4. Deploy ECS infrastructure (requires outputs from previous stacks)
# ... (continue with remaining stacks)
```

### 3. Monitor Deployment

Monitor the stack creation progress:

```bash
# Check stack status
aws cloudformation describe-stacks \
  --stack-name animal-topic-api \
  --query 'Stacks[0].StackStatus' \
  --output text

# Watch stack events in real-time
aws cloudformation describe-stack-events \
  --stack-name animal-topic-api \
  --max-items 10

# Wait for stack creation to complete
aws cloudformation wait stack-create-complete \
  --stack-name animal-topic-api
```

### 4. Get API Endpoint

Once deployment is complete, retrieve your API endpoint:

```bash
# Get the API invoke URL
export API_ENDPOINT=$(aws cloudformation describe-stacks \
  --stack-name animal-topic-api \
  --query 'Stacks[0].Outputs[?OutputKey==`ApiInvokeUrl`].OutputValue' \
  --output text)

echo "API Endpoint: $API_ENDPOINT"
```

## Testing the Deployed API

### Test with Animal Topic (Expected: 200 OK)

```bash
curl -X POST $API_ENDPOINT \
  -H "Content-Type: application/json" \
  -d '{"topic": "I love dogs and cats"}'

# Expected response:
# HTTP/1.1 200 OK
# I found an animal
```

### Test with Non-Animal Topic (Expected: 500 Error)

```bash
curl -X POST $API_ENDPOINT \
  -H "Content-Type: application/json" \
  -d '{"topic": "The weather is nice today"}'

# Expected response:
# HTTP/1.1 500 Internal Server Error
```

### Test with Invalid JSON (Expected: 500 Error)

```bash
curl -X POST $API_ENDPOINT \
  -H "Content-Type: application/json" \
  -d 'invalid json'

# Expected response:
# HTTP/1.1 500 Internal Server Error
```

### Test with Missing Topic Field (Expected: 500 Error)

```bash
curl -X POST $API_ENDPOINT \
  -H "Content-Type: application/json" \
  -d '{"message": "no topic field here"}'

# Expected response:
# HTTP/1.1 500 Internal Server Error
```

## Local Development

### Run Locally with Docker

```bash
# Build the image
docker build -t animal-topic-api:local .

# Run the container
docker run -p 8080:80 \
  -e AWS_REGION=us-east-1 \
  -e LOG_GROUP_NAME=/aws/ecs/animal-topic-api \
  -e AWS_ACCESS_KEY_ID=your-access-key \
  -e AWS_SECRET_ACCESS_KEY=your-secret-key \
  animal-topic-api:local

# Test locally
curl -X POST http://localhost:8080/topic \
  -H "Content-Type: application/json" \
  -d '{"topic": "I saw a bird today"}'
```

### Run Tests

```bash
# Install dependencies
pip install -r requirements.txt

# Run unit tests
pytest src/

# Run property-based tests
pytest src/ -v -k "property"
```

## Monitoring and Logs

### View CloudWatch Logs

```bash
# Tail logs in real-time
aws logs tail /aws/ecs/animal-topic-api --follow

# View recent logs
aws logs tail /aws/ecs/animal-topic-api --since 1h
```

### Access CloudWatch Dashboard

```bash
# Get dashboard URL
aws cloudformation describe-stacks \
  --stack-name animal-topic-api \
  --query 'Stacks[0].Outputs[?OutputKey==`DashboardURL`].OutputValue' \
  --output text
```

### Check ECS Service Status

```bash
# Describe ECS service
aws ecs describe-services \
  --cluster animal-topic-api-cluster \
  --services animal-topic-api-service \
  --region $AWS_REGION
```

## Updating the Deployment

### Update Application Code

```bash
# 1. Build and push new Docker image
docker build -t animal-topic-api:latest .
docker tag animal-topic-api:latest \
  $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/animal-topic-api:latest
docker push $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/animal-topic-api:latest

# 2. Update ECS service to use new image
aws ecs update-service \
  --cluster animal-topic-api-cluster \
  --service animal-topic-api-service \
  --force-new-deployment \
  --region $AWS_REGION
```

### Update CloudFormation Stack

```bash
# Upload updated templates
cd infrastructure
./upload-templates.sh your-cloudformation-templates-bucket

# Update the stack
aws cloudformation update-stack \
  --stack-name animal-topic-api \
  --template-body file://master.yaml \
  --parameters \
    ParameterKey=ContainerImage,UsePreviousValue=true \
    ParameterKey=DesiredTaskCount,ParameterValue=3 \
  --capabilities CAPABILITY_NAMED_IAM \
  --region $AWS_REGION

# Monitor update
aws cloudformation wait stack-update-complete \
  --stack-name animal-topic-api
```

## Cleanup

To delete all resources and avoid ongoing charges:

```bash
# Delete CloudFormation stack
aws cloudformation delete-stack \
  --stack-name animal-topic-api \
  --region $AWS_REGION

# Wait for deletion to complete
aws cloudformation wait stack-delete-complete \
  --stack-name animal-topic-api

# Delete ECR repository
aws ecr delete-repository \
  --repository-name animal-topic-api \
  --force \
  --region $AWS_REGION

# Delete S3 bucket (if created)
aws s3 rb s3://your-cloudformation-templates-bucket --force
```

## Troubleshooting

### Stack Creation Failed

Check stack events for error details:

```bash
aws cloudformation describe-stack-events \
  --stack-name animal-topic-api \
  --query 'StackEvents[?ResourceStatus==`CREATE_FAILED`]' \
  --output table
```

### ECS Tasks Not Starting

1. Check ECS service events:
   ```bash
   aws ecs describe-services \
     --cluster animal-topic-api-cluster \
     --services animal-topic-api-service
   ```

2. Check task logs:
   ```bash
   aws logs tail /aws/ecs/animal-topic-api --follow
   ```

3. Verify IAM roles have correct permissions

### API Gateway Returns 503 Service Unavailable

- Verify VPC Link is in `AVAILABLE` state
- Check that ECS service has running tasks
- Verify security group rules allow traffic from VPC Link to ECS tasks

### CloudWatch Logs Not Appearing

- Verify ECS task role has `logs:CreateLogStream` and `logs:PutLogEvents` permissions
- Check that log group exists: `/aws/ecs/animal-topic-api`
- Verify `AWS_REGION` and `LOG_GROUP_NAME` environment variables are set correctly

## Cost Estimation

Approximate monthly costs (us-east-1 region):

| Service | Configuration | Estimated Cost |
|---------|--------------|----------------|
| ECS Fargate | 2 tasks, 0.25 vCPU, 0.5 GB RAM | ~$15 |
| NAT Gateway | 1 gateway | ~$32 |
| API Gateway | HTTP API, ~1M requests | ~$1 |
| CloudWatch Logs | ~1 GB/month | ~$0.50 |
| Data Transfer | Variable | ~$1-5 |

**Total: ~$50-60/month** (excluding high-volume API requests and data transfer)

## API Reference

### POST /topic

Analyzes a topic string for animal-related content.

**Request:**
```json
{
  "topic": "string"
}
```

**Response (200 OK):**
```
I found an animal
```

**Response (500 Internal Server Error):**
```
Error message
```

**Error Conditions:**
- Invalid JSON format → 500
- Missing "topic" field → 500
- Topic contains no animal references → 500

## Project Structure

```
.
├── src/
│   ├── app.py           # Flask application and main entry point
│   ├── parser.py        # JSON parsing and topic extraction
│   ├── detector.py      # Animal detection logic
│   ├── logger.py        # CloudWatch logging
│   └── metrics.py       # CloudWatch metrics publishing
├── infrastructure/
│   ├── master.yaml      # Master CloudFormation template
│   ├── iam.yaml         # IAM roles and policies
│   ├── network.yaml     # VPC and networking
│   ├── ecs.yaml         # ECS cluster and service
│   ├── api-gateway.yaml # API Gateway configuration
│   ├── cloudwatch.yaml  # Logging and monitoring
│   └── README.md        # Detailed infrastructure documentation
├── Dockerfile           # Container definition
├── requirements.txt     # Python dependencies
└── README.md           # This file
```

## Additional Resources

- [Detailed Infrastructure Documentation](infrastructure/README.md)
- [AWS ECS Documentation](https://docs.aws.amazon.com/ecs/)
- [AWS API Gateway Documentation](https://docs.aws.amazon.com/apigateway/)
- [AWS CloudFormation Documentation](https://docs.aws.amazon.com/cloudformation/)

## License

This project is provided as-is for demonstration purposes. 
