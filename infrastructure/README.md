# Animal Topic API - CloudFormation Infrastructure

This directory contains CloudFormation templates for deploying the Animal Topic API to AWS.

## Architecture Overview

The infrastructure consists of:
- **Network**: VPC with public/private subnets, NAT gateway, and security groups
- **ECS**: Fargate cluster, task definition, and service
- **API Gateway**: HTTP API with VPC Link integration
- **CloudWatch**: Log groups, alarms, and monitoring dashboard
- **IAM**: Roles and policies for ECS tasks

## Prerequisites

1. AWS CLI installed and configured
2. Docker installed (for building container images)
3. AWS account with appropriate permissions
4. S3 bucket for storing CloudFormation templates (for nested stacks)

## Template Files

- `master.yaml` - Master template that orchestrates all nested stacks
- `iam.yaml` - IAM roles and policies
- `network.yaml` - VPC, subnets, NAT gateway, security groups
- `ecs.yaml` - ECS cluster, task definition, and service
- `api-gateway.yaml` - API Gateway HTTP API with VPC Link
- `cloudwatch.yaml` - Log groups, alarms, and dashboard

## Deployment Steps

### Step 1: Build and Push Docker Image

First, build your Docker image and push it to Amazon ECR:

```bash
# Create ECR repository
aws ecr create-repository --repository-name animal-topic-api

# Get ECR login credentials
aws ecr get-login-password --region <region> | docker login --username AWS --password-stdin <account-id>.dkr.ecr.<region>.amazonaws.com

# Build Docker image
docker build -t animal-topic-api:latest ..

# Tag image for ECR
docker tag animal-topic-api:latest <account-id>.dkr.ecr.<region>.amazonaws.com/animal-topic-api:latest

# Push to ECR
docker push <account-id>.dkr.ecr.<region>.amazonaws.com/animal-topic-api:latest
```

### Step 2: Upload Templates to S3

Create an S3 bucket and upload the nested templates:

```bash
# Create S3 bucket (if needed)
aws s3 mb s3://your-cloudformation-templates-bucket

# Upload templates
aws s3 cp iam.yaml s3://your-cloudformation-templates-bucket/cloudformation/animal-topic-api/
aws s3 cp network.yaml s3://your-cloudformation-templates-bucket/cloudformation/animal-topic-api/
aws s3 cp ecs.yaml s3://your-cloudformation-templates-bucket/cloudformation/animal-topic-api/
aws s3 cp api-gateway.yaml s3://your-cloudformation-templates-bucket/cloudformation/animal-topic-api/
aws s3 cp cloudwatch.yaml s3://your-cloudformation-templates-bucket/cloudformation/animal-topic-api/
```

Or use the provided script:

```bash
./upload-templates.sh your-cloudformation-templates-bucket
```

### Step 3: Deploy the Stack

Deploy using the master template:

```bash
aws cloudformation create-stack \
  --stack-name animal-topic-api \
  --template-body file://master.yaml \
  --parameters \
    ParameterKey=EnvironmentName,ParameterValue=animal-topic-api \
    ParameterKey=ContainerImage,ParameterValue=<account-id>.dkr.ecr.<region>.amazonaws.com/animal-topic-api:latest \
    ParameterKey=DesiredTaskCount,ParameterValue=2 \
    ParameterKey=LogRetentionDays,ParameterValue=7 \
    ParameterKey=AlarmEmail,ParameterValue=your-email@example.com \
    ParameterKey=TemplatesBucketName,ParameterValue=your-cloudformation-templates-bucket \
    ParameterKey=TemplatesBucketPrefix,ParameterValue=cloudformation/animal-topic-api/ \
  --capabilities CAPABILITY_NAMED_IAM \
  --region <region>
```

### Step 4: Monitor Deployment

Monitor the stack creation:

```bash
aws cloudformation describe-stacks --stack-name animal-topic-api --query 'Stacks[0].StackStatus'

# Watch events
aws cloudformation describe-stack-events --stack-name animal-topic-api
```

### Step 5: Get API Endpoint

Once deployment is complete, get the API endpoint:

```bash
aws cloudformation describe-stacks \
  --stack-name animal-topic-api \
  --query 'Stacks[0].Outputs[?OutputKey==`ApiInvokeUrl`].OutputValue' \
  --output text
```

## Testing the API

Test the deployed API:

```bash
# Test with animal topic (should return 200)
curl -X POST https://<api-endpoint>/topic \
  -H "Content-Type: application/json" \
  -d '{"topic": "I love dogs"}'

# Test with non-animal topic (should return 500)
curl -X POST https://<api-endpoint>/topic \
  -H "Content-Type: application/json" \
  -d '{"topic": "The weather is nice"}'
```

## Updating the Stack

To update the stack with new parameters or template changes:

```bash
# Upload updated templates to S3
./upload-templates.sh your-cloudformation-templates-bucket

# Update the stack
aws cloudformation update-stack \
  --stack-name animal-topic-api \
  --template-body file://master.yaml \
  --parameters \
    ParameterKey=ContainerImage,ParameterValue=<new-image-uri> \
  --capabilities CAPABILITY_NAMED_IAM
```

## Deleting the Stack

To delete all resources:

```bash
aws cloudformation delete-stack --stack-name animal-topic-api

# Monitor deletion
aws cloudformation wait stack-delete-complete --stack-name animal-topic-api
```

## Monitoring

Access the CloudWatch dashboard:

```bash
aws cloudformation describe-stacks \
  --stack-name animal-topic-api \
  --query 'Stacks[0].Outputs[?OutputKey==`DashboardURL`].OutputValue' \
  --output text
```

## Troubleshooting

### Stack Creation Failed

Check the stack events for error messages:

```bash
aws cloudformation describe-stack-events \
  --stack-name animal-topic-api \
  --query 'StackEvents[?ResourceStatus==`CREATE_FAILED`]'
```

### ECS Tasks Not Starting

Check ECS service events:

```bash
aws ecs describe-services \
  --cluster animal-topic-api-cluster \
  --services animal-topic-api-service
```

Check CloudWatch logs:

```bash
aws logs tail /aws/ecs/animal-topic-api --follow
```

### API Gateway Returns 503

- Verify VPC Link is active
- Check ECS service has running tasks
- Verify security group rules allow traffic

## Cost Estimation

Approximate monthly costs (us-east-1):
- ECS Fargate (2 tasks, 0.25 vCPU, 0.5 GB): ~$15
- NAT Gateway: ~$32
- API Gateway: ~$1 per million requests
- CloudWatch Logs: ~$0.50 per GB ingested
- Data Transfer: Variable

Total: ~$50-60/month (excluding data transfer and API requests)

## Security Considerations

- ECS tasks run in private subnets with no public IP
- API Gateway provides HTTPS termination
- IAM roles follow least privilege principle
- Security groups restrict traffic to necessary ports
- CloudWatch logs are encrypted at rest

## Parameters Reference

| Parameter | Description | Default | Required |
|-----------|-------------|---------|----------|
| EnvironmentName | Prefix for all resources | animal-topic-api | No |
| ContainerImage | Docker image URI | python:3.11-slim | Yes |
| DesiredTaskCount | Number of ECS tasks | 2 | No |
| LogRetentionDays | CloudWatch log retention | 7 | No |
| AlarmEmail | Email for alarm notifications | (empty) | No |
| TemplatesBucketName | S3 bucket for templates | (empty) | Yes |
| TemplatesBucketPrefix | S3 prefix for templates | cloudformation/animal-topic-api/ | No |
