# Implementation Plan: Animal Topic API

## Overview

This implementation plan breaks down the Animal Topic API into discrete coding tasks. The application will be built in Python using Flask for the HTTP server, with AWS SDK (boto3) for CloudWatch integration. The implementation follows an incremental approach, building core functionality first, then adding logging and monitoring, and finally creating infrastructure as code.

## Tasks

- [x] 1. Set up project structure and dependencies
  - Create Python project structure with src directory
  - Create requirements.txt with Flask, boto3, pytest, hypothesis
  - Create Dockerfile with Python 3.11 slim base image
  - Set up .gitignore for Python projects
  - _Requirements: 1.1, 1.3_

- [x] 2. Implement JSON parsing and topic extraction
  - [x] 2.1 Create request parser module
    - Implement JSON parsing function that handles request body
    - Implement topic extraction function that retrieves "topic" field
    - Handle missing field errors and invalid JSON errors
    - _Requirements: 3.1, 3.2, 3.3_
  
  - [ ]* 2.2 Write property test for JSON parsing
    - **Property 1: Valid JSON Parsing**
    - **Validates: Requirements 3.1**
  
  - [ ]* 2.3 Write property test for topic extraction
    - **Property 2: Topic Field Extraction**
    - **Validates: Requirements 3.2**
  
  - [ ]* 2.4 Write property test for invalid JSON handling
    - **Property 3: Invalid JSON Error Handling**
    - **Validates: Requirements 3.3**
  
  - [ ]* 2.5 Write unit tests for parser edge cases
    - Test empty request body
    - Test missing topic field
    - Test null values and wrong data types
    - _Requirements: 3.1, 3.2, 3.3_

- [x] 3. Implement animal detection logic
  - [x] 3.1 Create animal detector module
    - Implement containsAnimal function using keyword matching
    - Use predefined list of common animal names (dog, cat, bird, fish, etc.)
    - Make detection case-insensitive
    - _Requirements: 4.1, 4.3_
  
  - [ ]* 3.2 Write property test for animal detection success
    - **Property 4: Animal Detection Success Response**
    - **Validates: Requirements 4.1, 4.2**
  
  - [ ]* 3.3 Write property test for non-animal detection
    - **Property 5: Non-Animal Detection Error Response**
    - **Validates: Requirements 4.3**
  
  - [ ]* 3.4 Write unit tests for animal detector
    - Test specific animal names (dog, cat, bird)
    - Test case insensitivity (Dog vs dog)
    - Test non-animal topics (weather, sports)
    - _Requirements: 4.1, 4.2, 4.3_

- [x] 4. Implement HTTP server and response generation
  - [x] 4.1 Create Flask application
    - Set up Flask app listening on port 80
    - Create POST endpoint for receiving requests
    - Implement response generator that returns 200 with "I found an animal" or 500 error
    - Wire together parser, detector, and response generator
    - _Requirements: 1.3, 4.1, 4.2, 4.3_
  
  - [ ]* 4.2 Write integration tests for HTTP endpoints
    - Test POST request with animal topic returns 200
    - Test POST request with non-animal topic returns 500
    - Test POST request with invalid JSON returns 500
    - _Requirements: 3.1, 3.2, 3.3, 4.1, 4.2, 4.3_

- [x] 5. Checkpoint - Ensure core functionality works
  - Run all tests to verify core request/response flow
  - Manually test the Flask application locally
  - Ask the user if questions arise

- [x] 6. Implement CloudWatch logging
  - [x] 6.1 Create CloudWatch logger module
    - Implement logger using boto3 CloudWatch Logs client
    - Log request details (timestamp, request body, method, path)
    - Log response details (status code, response body)
    - Handle logging failures gracefully (don't block requests)
    - Read AWS_REGION and LOG_GROUP_NAME from environment variables
    - _Requirements: 5.1, 5.2, 5.3_
  
  - [x] 6.2 Integrate logger into Flask application
    - Add logging calls to request handler
    - Log before and after request processing
    - _Requirements: 5.1_
  
  - [ ]* 6.3 Write property test for request logging
    - **Property 6: Request Logging**
    - **Validates: Requirements 5.1**
  
  - [ ]* 6.4 Write unit tests for CloudWatch logger
    - Test log entry format
    - Test graceful degradation when CloudWatch unavailable
    - _Requirements: 5.1, 5.2_

- [x] 7. Implement CloudWatch metrics publishing
  - [x] 7.1 Create metrics publisher module
    - Implement publishErrorMetric function using boto3 CloudWatch client
    - Publish custom metric when 500-series status code occurs
    - Handle metrics publishing failures gracefully
    - _Requirements: 6.1_
  
  - [x] 7.2 Integrate metrics publisher into Flask application
    - Add metrics publishing call when returning 500 errors
    - _Requirements: 6.1_
  
  - [ ]* 7.3 Write property test for error metrics
    - **Property 7: Error Metric Publishing**
    - **Validates: Requirements 6.1**
  
  - [ ]* 7.4 Write unit tests for metrics publisher
    - Test metric is published on 500 errors
    - Test graceful degradation when CloudWatch unavailable
    - _Requirements: 6.1_

- [x] 8. Checkpoint - Ensure all tests pass
  - Run full test suite including property-based tests
  - Verify CloudWatch integration works (may require AWS credentials)
  - Ask the user if questions arise

- [x] 9. Create Dockerfile and container configuration
  - [x] 9.1 Complete Dockerfile
    - Use python:3.11-slim as base image
    - Copy application code and install dependencies
    - Expose port 80
    - Set environment variables for AWS_REGION and LOG_GROUP_NAME
    - Define CMD to run Flask application
    - _Requirements: 1.1, 1.3_
  
  - [ ]* 9.2 Test Docker container locally
    - Build Docker image
    - Run container and verify it responds to requests
    - _Requirements: 1.1, 1.3_

- [x] 10. Create CloudFormation templates
  - [x] 10.1 Create network infrastructure template
    - Define VPC with public and private subnets
    - Define security groups for ECS tasks
    - Define NAT gateway for private subnet internet access
    - _Requirements: 7.1_
  
  - [x] 10.2 Create ECS infrastructure template
    - Define ECS cluster
    - Define ECS task definition with container configuration
    - Define task execution role with CloudWatch permissions
    - Define ECS service with desired count and network configuration
    - _Requirements: 1.2, 7.1, 7.4_
  
  - [x] 10.3 Create API Gateway template
    - Define HTTP API or REST API
    - Define VPC Link to ECS service
    - Define integration between API Gateway and ECS
    - Define POST route for /topic endpoint
    - _Requirements: 2.1, 2.2, 2.3, 7.2_
  
  - [x] 10.4 Create CloudWatch resources template
    - Define CloudWatch log group for ECS tasks
    - Define CloudWatch alarm for 500 errors
    - Configure alarm threshold and actions
    - _Requirements: 5.3, 6.2, 6.3, 7.3_
  
  - [x] 10.5 Create IAM roles and policies template
    - Define ECS task execution role
    - Define ECS task role with CloudWatch permissions
    - Attach policies for logs:CreateLogStream, logs:PutLogEvents, cloudwatch:PutMetricData
    - _Requirements: 7.4_
  
  - [x] 10.6 Create master CloudFormation template
    - Create master template that references all sub-templates
    - Define parameters for configuration (region, log retention, etc.)
    - Define outputs for API Gateway endpoint URL
    - _Requirements: 7.5_
  
  - [ ]* 10.7 Validate CloudFormation templates
    - Run aws cloudformation validate-template on all templates
    - Fix any syntax errors
    - _Requirements: 7.5_

- [x] 11. Create deployment documentation
  - [ ]* 11.1 Write README with deployment instructions
    - Document prerequisites (AWS CLI, Docker)
    - Document how to build and push Docker image to ECR
    - Document how to deploy CloudFormation stack
    - Document how to test the deployed API
    - _Requirements: 7.5_

- [x] 12. Final checkpoint - Complete system validation
  - Ensure all tests pass
  - Verify CloudFormation templates are valid
  - Ask the user if questions arise

## Notes

- Tasks marked with `*` are optional and can be skipped for faster MVP
- Each task references specific requirements for traceability
- Property-based tests use Hypothesis library with minimum 100 iterations
- CloudWatch integration requires AWS credentials (use environment variables or IAM roles)
- CloudFormation templates should be organized in an `infrastructure/` directory
