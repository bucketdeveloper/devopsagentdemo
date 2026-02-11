# Animal Topic API - Lambda Deployment

## Deployment Summary

The Animal Topic API has been successfully deployed as an AWS Lambda function with API Gateway integration.

### Deployment Details

- **Deployment Date**: February 11, 2026
- **AWS Account**: 608841106406
- **AWS Region**: us-east-1
- **Stack Name**: animal-topic-api
- **Architecture**: AWS Lambda + API Gateway (HTTP API)

### Resources Created

1. **Lambda Function**: `animal-topic-api`
   - Runtime: Python 3.11
   - Memory: 256 MB
   - Timeout: 30 seconds
   - Handler: `src.lambda_handler.lambda_handler`

2. **API Gateway**: HTTP API
   - Endpoint: `https://x89ix3im9e.execute-api.us-east-1.amazonaws.com/topic`
   - Method: POST
   - Route: `/topic`

3. **CloudWatch Resources**:
   - Log Group: `/aws/lambda/animal-topic-api` (7 days retention)
   - API Access Log Group: `/aws/apigateway/animal-topic-api`
   - Error Alarm: `animal-topic-api-error-alarm`

4. **IAM Role**: `animal-topic-api-lambda-role`
   - CloudWatch Logs permissions
   - CloudWatch Metrics permissions

## API Endpoint

```
POST https://x89ix3im9e.execute-api.us-east-1.amazonaws.com/topic
```

## Testing

### Test 1: Animal Topic (Expected: 200 OK)

```bash
curl -X POST https://x89ix3im9e.execute-api.us-east-1.amazonaws.com/topic \
  -H 'Content-Type: application/json' \
  -d '{"topic": "I love dogs and cats"}'
```

**Response**: `I found an animal` (Status: 200)

### Test 2: Non-Animal Topic (Expected: 500 Error)

```bash
curl -X POST https://x89ix3im9e.execute-api.us-east-1.amazonaws.com/topic \
  -H 'Content-Type: application/json' \
  -d '{"topic": "The weather is nice today"}'
```

**Response**: `No animal found` (Status: 500)

### Test 3: Invalid JSON (Expected: 500 Error)

```bash
curl -X POST https://x89ix3im9e.execute-api.us-east-1.amazonaws.com/topic \
  -H 'Content-Type: application/json' \
  -d 'invalid json'
```

**Response**: `Invalid JSON: Expecting value: line 1 column 1 (char 0)` (Status: 500)

### Test 4: Missing Topic Field (Expected: 500 Error)

```bash
curl -X POST https://x89ix3im9e.execute-api.us-east-1.amazonaws.com/topic \
  -H 'Content-Type: application/json' \
  -d '{"message": "no topic here"}'
```

**Response**: `Missing required field: topic` (Status: 500)

## Verification Results

All tests passed successfully:
- ✅ Animal detection working correctly
- ✅ Non-animal topics return 500 error
- ✅ Invalid JSON handled properly
- ✅ Missing fields detected and reported
- ✅ CloudWatch logging operational
- ✅ CloudWatch metrics publishing operational

## Monitoring

### View Lambda Logs

```bash
# Tail logs in real-time
aws logs tail /aws/lambda/animal-topic-api --follow

# View recent logs
aws logs tail /aws/lambda/animal-topic-api --since 1h
```

### View API Gateway Logs

```bash
aws logs tail /aws/apigateway/animal-topic-api --follow
```

### Check Lambda Function Status

```bash
aws lambda get-function --function-name animal-topic-api --region us-east-1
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

## Updating the Application

To update the Lambda function code:

```bash
./deploy-lambda.sh
```

This script will:
1. Package the application code and dependencies
2. Update the CloudFormation stack (if needed)
3. Deploy the new code to Lambda
4. Verify the deployment

## Cost Estimation

Approximate monthly costs (us-east-1 region):

| Service | Configuration | Estimated Cost |
|---------|--------------|----------------|
| Lambda | 256 MB, ~1M requests, ~100ms avg | ~$0.20 |
| API Gateway | HTTP API, ~1M requests | ~$1.00 |
| CloudWatch Logs | ~100 MB/month | ~$0.05 |
| CloudWatch Metrics | Custom metrics | ~$0.30 |

**Total: ~$1.55/month** (for 1M requests)

This is significantly cheaper than the ECS Fargate deployment (~$50-60/month).

## Architecture Changes

### Original Design (ECS Fargate)
- Docker container on ECS Fargate
- VPC with public/private subnets
- NAT Gateway
- Application Load Balancer
- VPC Link for API Gateway

### Current Implementation (Lambda)
- Serverless Lambda function
- No VPC required
- No NAT Gateway
- Direct API Gateway integration
- Simpler architecture, lower cost

## Cleanup

To delete all resources:

```bash
aws cloudformation delete-stack --stack-name animal-topic-api --region us-east-1
```

## Troubleshooting

### Lambda Function Errors

Check function logs:
```bash
aws logs tail /aws/lambda/animal-topic-api --follow
```

### API Gateway 5xx Errors

1. Check Lambda function is active
2. Verify IAM permissions
3. Check CloudWatch logs for errors

### CloudWatch Logging Not Working

- Verify Lambda execution role has CloudWatch Logs permissions
- Check log group exists: `/aws/lambda/animal-topic-api`
- Verify environment variables are set correctly

## Environment Variables

The Lambda function uses these environment variables:

- `APP_AWS_REGION`: AWS region (automatically set by CloudFormation)
- `LOG_GROUP_NAME`: CloudWatch log group name (automatically set by CloudFormation)

Note: `AWS_REGION` is a reserved Lambda environment variable and cannot be overridden.

## Files Modified for Lambda Deployment

1. **New Files**:
   - `src/lambda_handler.py` - Lambda function handler
   - `infrastructure/lambda-deployment.yaml` - CloudFormation template for Lambda
   - `deploy-lambda.sh` - Deployment script
   - `DEPLOYMENT.md` - This file

2. **Modified Files**:
   - `src/logger.py` - Updated to use `APP_AWS_REGION` or default `AWS_REGION`
   - `src/metrics.py` - Updated to use `APP_AWS_REGION` or default `AWS_REGION`

3. **Unchanged Files** (still functional):
   - `src/parser.py` - JSON parsing logic
   - `src/detector.py` - Animal detection logic
   - `src/app.py` - Flask application (not used in Lambda deployment)

## Next Steps

1. ✅ Application deployed and tested
2. ✅ CloudWatch logging verified
3. ✅ CloudWatch metrics verified
4. Optional: Set up CloudWatch alarms with SNS notifications
5. Optional: Add API Gateway custom domain
6. Optional: Implement property-based tests
7. Optional: Add CI/CD pipeline

## Support

For issues or questions:
1. Check CloudWatch logs for error details
2. Review CloudFormation stack events
3. Verify IAM permissions
4. Check API Gateway configuration
