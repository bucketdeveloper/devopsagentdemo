# Animal Topic API

A serverless HTTP service that analyzes JSON requests for animal-related content. The service receives JSON payloads with a "topic" field, detects if the topic contains animal references, and responds accordingly.

## Features

- REST API endpoint for animal topic detection
- JSON request parsing and validation
- CloudWatch logging for all requests
- CloudWatch metrics and alarms for error monitoring
- Serverless deployment on AWS Lambda
- API Gateway integration with HTTPS support
- Infrastructure as Code using CloudFormation
- Cost-effective serverless architecture (~$1.55/month for 1M requests)

## Architecture

```
Client → API Gateway (HTTPS) → AWS Lambda → CloudWatch (Logs & Metrics)
```

## Prerequisites

Before deploying the Animal Topic API, ensure you have:

1. **AWS CLI** - [Install AWS CLI](https://aws.amazon.com/cli/)
   ```bash
   aws --version  # Verify installation
   ```

2. **Python 3.11+** - For local development and testing
   ```bash
   python --version  # Verify installation
   ```

3. **AWS Account** with permissions for:
   - Lambda
   - API Gateway
   - CloudWatch (Logs and Metrics)
   - IAM roles and policies
   - CloudFormation

4. **AWS CLI Configuration** - Configure with your credentials:
   ```bash
   aws configure
   ```

## Quick Start

### Deploy to AWS Lambda

The simplest way to deploy the Animal Topic API is using the provided deployment script:

```bash
# Make the script executable (if not already)
chmod +x deploy-lambda.sh

# Deploy the application
./deploy-lambda.sh
```

The script will:
1. Package the application code and dependencies
2. Create the CloudFormation stack with Lambda function and API Gateway
3. Deploy the code to Lambda
4. Output the API endpoint URL

### What Gets Deployed

The deployment creates:
- **Lambda Function**: Python 3.11 runtime with 256 MB memory
- **API Gateway**: HTTP API with POST /topic endpoint
- **CloudWatch Log Groups**: For Lambda and API Gateway logs
- **CloudWatch Alarm**: Monitors for 500-series errors
- **IAM Role**: Lambda execution role with CloudWatch permissions

### Get Your API Endpoint

After deployment completes, the script will display your API endpoint:

```
API Endpoint: https://[api-id].execute-api.us-east-1.amazonaws.com/topic
```

You can also retrieve it anytime with:

```bash
aws cloudformation describe-stacks \
  --stack-name animal-topic-api \
  --query 'Stacks[0].Outputs[?OutputKey==`ApiEndpoint`].OutputValue' \
  --output text
```

## Testing the Deployed API

Replace `[API_ENDPOINT]` with your actual API endpoint URL.

### Test with Animal Topic (Expected: 200 OK)

```bash
curl -X POST [API_ENDPOINT] \
  -H "Content-Type: application/json" \
  -d '{"topic": "I love dogs and cats"}'

# Expected response:
# HTTP/1.1 200 OK
# I found an animal
```

### Test with Non-Animal Topic (Expected: 500 Error)

```bash
curl -X POST [API_ENDPOINT] \
  -H "Content-Type: application/json" \
  -d '{"topic": "The weather is nice today"}'

# Expected response:
# HTTP/1.1 500 Internal Server Error
# No animal found
```

### Test with Invalid JSON (Expected: 500 Error)

```bash
curl -X POST [API_ENDPOINT] \
  -H "Content-Type: application/json" \
  -d 'invalid json'

# Expected response:
# HTTP/1.1 500 Internal Server Error
# Invalid JSON: ...
```

### Test with Missing Topic Field (Expected: 500 Error)

```bash
curl -X POST [API_ENDPOINT] \
  -H "Content-Type: application/json" \
  -d '{"message": "no topic field here"}'

# Expected response:
# HTTP/1.1 500 Internal Server Error
# Missing required field: topic
```

## Local Development

### Run Tests Locally

```bash
# Install dependencies
pip install -r requirements.txt

# Run unit tests
pytest src/

# Run property-based tests
pytest src/ -v -k "property"
```

### Test Lambda Handler Locally

You can test the Lambda handler locally using Python:

```bash
python -c "
from src.lambda_handler import lambda_handler

# Test with animal topic
event = {
    'body': '{\"topic\": \"I love dogs\"}',
    'requestContext': {
        'http': {'method': 'POST', 'path': '/topic'}
    }
}
result = lambda_handler(event, None)
print(f'Status: {result[\"statusCode\"]}')
print(f'Body: {result[\"body\"]}')
"
```

## Monitoring and Logs

### View Lambda Logs

```bash
# Tail logs in real-time
aws logs tail /aws/lambda/animal-topic-api --follow

# View recent logs
aws logs tail /aws/lambda/animal-topic-api --since 1h
```

### View API Gateway Logs

```bash
# Tail API Gateway logs
aws logs tail /aws/apigateway/animal-topic-api --follow
```

### Check Lambda Function Status

```bash
# Get function details
aws lambda get-function \
  --function-name animal-topic-api \
  --region us-east-1

# Get function configuration
aws lambda get-function-configuration \
  --function-name animal-topic-api \
  --region us-east-1
```

### View CloudWatch Metrics

```bash
# View error metrics
aws cloudwatch get-metric-statistics \
  --namespace AnimalTopicAPI \
  --metric-name ErrorCount \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Sum \
  --region us-east-1
```

## Updating the Deployment

### Update Application Code

To update the Lambda function with new code:

```bash
# Simply run the deployment script again
./deploy-lambda.sh
```

The script will:
1. Package the updated code
2. Update the Lambda function
3. Wait for the update to complete

### Update CloudFormation Stack Parameters

To update stack parameters (e.g., log retention, alarm settings):

```bash
aws cloudformation update-stack \
  --stack-name animal-topic-api \
  --template-body file://infrastructure/lambda-deployment.yaml \
  --parameters \
    ParameterKey=EnvironmentName,UsePreviousValue=true \
    ParameterKey=LogRetentionDays,ParameterValue=14 \
  --capabilities CAPABILITY_NAMED_IAM \
  --region us-east-1

# Monitor update
aws cloudformation wait stack-update-complete \
  --stack-name animal-topic-api
```

## Cleanup

To delete all resources and avoid ongoing charges:

```bash
# Delete CloudFormation stack (this removes all resources)
aws cloudformation delete-stack \
  --stack-name animal-topic-api \
  --region us-east-1

# Wait for deletion to complete
aws cloudformation wait stack-delete-complete \
  --stack-name animal-topic-api
```

This will remove:
- Lambda function
- API Gateway
- CloudWatch log groups
- CloudWatch alarms
- IAM roles

## Troubleshooting

### Stack Creation Failed

Check stack events for error details:

```bash
aws cloudformation describe-stack-events \
  --stack-name animal-topic-api \
  --query 'StackEvents[?ResourceStatus==`CREATE_FAILED`]' \
  --output table
```

### Lambda Function Errors

1. Check function logs:
   ```bash
   aws logs tail /aws/lambda/animal-topic-api --follow
   ```

2. Test function directly:
   ```bash
   aws lambda invoke \
     --function-name animal-topic-api \
     --payload '{"body": "{\"topic\": \"test dog\"}"}' \
     response.json
   cat response.json
   ```

### API Gateway Returns 5xx Errors

- Verify Lambda function is active and not throttled
- Check Lambda execution role has correct permissions
- Review CloudWatch logs for Lambda errors
- Verify API Gateway integration is configured correctly

### CloudWatch Logs Not Appearing

- Verify Lambda execution role has `logs:CreateLogStream` and `logs:PutLogEvents` permissions
- Check that log group exists: `/aws/lambda/animal-topic-api`
- Verify environment variables are set correctly in Lambda configuration

## Cost Estimation

Approximate monthly costs (us-east-1 region) for Lambda deployment:

| Service | Configuration | Estimated Cost |
|---------|--------------|----------------|
| Lambda | 256 MB, ~1M requests, ~100ms avg | ~$0.20 |
| API Gateway | HTTP API, ~1M requests | ~$1.00 |
| CloudWatch Logs | ~100 MB/month | ~$0.05 |
| CloudWatch Metrics | Custom metrics | ~$0.30 |

**Total: ~$1.55/month** (for 1M requests)

The serverless architecture provides significant cost savings compared to always-on container solutions, with costs scaling based on actual usage.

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
│   ├── __init__.py
│   ├── lambda_handler.py # Lambda function entry point
│   ├── app.py           # Flask application (legacy, not used in Lambda)
│   ├── parser.py        # JSON parsing and topic extraction
│   ├── detector.py      # Animal detection logic
│   ├── logger.py        # CloudWatch logging
│   └── metrics.py       # CloudWatch metrics publishing
├── infrastructure/
│   ├── lambda-deployment.yaml  # Lambda CloudFormation template
│   ├── ecs.yaml         # Legacy ECS template (not used)
│   ├── network.yaml     # Legacy network template (not used)
│   ├── iam.yaml         # Legacy IAM template (not used)
│   ├── api-gateway.yaml # Legacy API Gateway template (not used)
│   ├── cloudwatch.yaml  # Legacy CloudWatch template (not used)
│   ├── master.yaml      # Legacy master template (not used)
│   └── README.md        # Infrastructure documentation
├── deploy-lambda.sh     # One-command deployment script
├── Dockerfile           # Legacy Docker configuration (not used)
├── requirements.txt     # Python dependencies
├── DEPLOYMENT.md        # Deployment documentation
└── README.md           # This file
```

## Additional Resources

- [Deployment Documentation](DEPLOYMENT.md) - Detailed deployment guide
- [AWS Lambda Documentation](https://docs.aws.amazon.com/lambda/)
- [AWS API Gateway Documentation](https://docs.aws.amazon.com/apigateway/)
- [AWS CloudFormation Documentation](https://docs.aws.amazon.com/cloudformation/)
- [Infrastructure Documentation](infrastructure/README.md)

## License

This project is provided as-is for demonstration purposes. 
