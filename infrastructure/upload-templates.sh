#!/bin/bash

# Script to upload CloudFormation templates to S3
# Usage: ./upload-templates.sh <bucket-name> [prefix]

set -e

# Check if bucket name is provided
if [ -z "$1" ]; then
    echo "Error: S3 bucket name is required"
    echo "Usage: ./upload-templates.sh <bucket-name> [prefix]"
    exit 1
fi

BUCKET_NAME=$1
PREFIX=${2:-"cloudformation/animal-topic-api/"}

# Ensure prefix ends with /
if [[ ! $PREFIX == */ ]]; then
    PREFIX="${PREFIX}/"
fi

echo "Uploading CloudFormation templates to s3://${BUCKET_NAME}/${PREFIX}"

# Check if bucket exists
if ! aws s3 ls "s3://${BUCKET_NAME}" 2>&1 > /dev/null; then
    echo "Error: Bucket ${BUCKET_NAME} does not exist or you don't have access"
    exit 1
fi

# Upload templates
echo "Uploading iam.yaml..."
aws s3 cp iam.yaml "s3://${BUCKET_NAME}/${PREFIX}iam.yaml"

echo "Uploading network.yaml..."
aws s3 cp network.yaml "s3://${BUCKET_NAME}/${PREFIX}network.yaml"

echo "Uploading ecs.yaml..."
aws s3 cp ecs.yaml "s3://${BUCKET_NAME}/${PREFIX}ecs.yaml"

echo "Uploading api-gateway.yaml..."
aws s3 cp api-gateway.yaml "s3://${BUCKET_NAME}/${PREFIX}api-gateway.yaml"

echo "Uploading cloudwatch.yaml..."
aws s3 cp cloudwatch.yaml "s3://${BUCKET_NAME}/${PREFIX}cloudwatch.yaml"

echo ""
echo "✓ All templates uploaded successfully!"
echo ""
echo "You can now deploy the stack using:"
echo ""
echo "aws cloudformation create-stack \\"
echo "  --stack-name animal-topic-api \\"
echo "  --template-body file://master.yaml \\"
echo "  --parameters \\"
echo "    ParameterKey=TemplatesBucketName,ParameterValue=${BUCKET_NAME} \\"
echo "    ParameterKey=TemplatesBucketPrefix,ParameterValue=${PREFIX} \\"
echo "    ParameterKey=ContainerImage,ParameterValue=<your-image-uri> \\"
echo "  --capabilities CAPABILITY_NAMED_IAM"
echo ""
