# Design Document: Animal Topic API

## Overview

The Animal Topic API is a containerized HTTP service that analyzes JSON requests for animal-related content. The system consists of three main layers:

1. **API Gateway Layer**: Handles HTTPS termination and request routing
2. **Application Layer**: Processes requests, detects animal content, and generates responses
3. **Infrastructure Layer**: Manages deployment, logging, and monitoring

The application will be deployed as a Docker container on AWS ECS Fargate, with API Gateway providing the public HTTPS endpoint. All requests and responses will be logged to CloudWatch, with automated alarms triggering on error conditions.

## Architecture

### High-Level Architecture

```mermaid
graph LR
    Client[Client] -->|HTTPS:443| AG[API Gateway]
    AG -->|HTTP:80| App[ECS Fargate Container]
    App -->|Logs| CW[CloudWatch Logs]
    App -->|Metrics| CWM[CloudWatch Metrics]
    CWM -->|Triggers| Alarm[CloudWatch Alarm]
```

### Component Interaction Flow

```mermaid
sequenceDiagram
    participant Client
    participant API Gateway
    participant Application
    participant CloudWatch
    
    Client->>API Gateway: HTTPS POST /endpoint
    API Gateway->>Application: HTTP POST (port 80)
    Application->>CloudWatch: Log request
    Application->>Application: Parse JSON
    Application->>Application: Extract topic field
    Application->>Application: Check for animal content
    alt Contains animal
        Application->>CloudWatch: Log success
        Application->>API Gateway: 200 "I found an animal"
    else No animal
        Application->>CloudWatch: Log error + metric
        Application->>API Gateway: 500 error
        CloudWatch->>CloudWatch: Trigger alarm
    end
    API Gateway->>Client: Response
```

## Components and Interfaces

### 1. HTTP Request Handler

**Responsibility**: Receive and route incoming HTTP requests

**Interface**:
```
Input: HTTP Request (port 80)
  - Method: POST
  - Headers: Content-Type: application/json
  - Body: JSON string

Output: HTTP Response
  - Status: 200 or 500-series
  - Body: String message
```

**Behavior**:
- Listen on port 80 for incoming HTTP requests
- Pass request to JSON parser
- Return formatted HTTP response

### 2. JSON Parser

**Responsibility**: Parse and validate JSON request payloads

**Interface**:
```
Input: Request body (string)
Output: Parsed JSON object OR error

parse(body: string) -> Result<JSONObject, ParseError>
```

**Behavior**:
- Attempt to parse request body as JSON
- Return parsed object if valid
- Return error if invalid JSON format

### 3. Topic Extractor

**Responsibility**: Extract the "topic" field from parsed JSON

**Interface**:
```
Input: JSON object
Output: Topic string OR error

extractTopic(json: JSONObject) -> Result<string, MissingFieldError>
```

**Behavior**:
- Look for "topic" field in JSON object
- Return topic value if present
- Return error if field is missing

### 4. Animal Detector

**Responsibility**: Determine if topic content contains animal references

**Interface**:
```
Input: Topic string
Output: Boolean (true if animal detected)

containsAnimal(topic: string) -> boolean
```

**Behavior**:
- Analyze topic string for animal-related keywords
- Return true if animal content detected
- Return false otherwise

**Implementation Notes**:
- Should handle common animal names (dog, cat, bird, fish, etc.) by using an LLM to detect if the input contains an animal
- Should be case-insensitive
- Could use a predefined list or pattern matching

### 5. Response Generator

**Responsibility**: Create appropriate HTTP responses based on detection results

**Interface**:
```
Input: Detection result (boolean)
Output: HTTP Response

generateResponse(hasAnimal: boolean) -> HTTPResponse
```

**Behavior**:
- If hasAnimal is true: return 200 with "I found an animal"
- If hasAnimal is false: return 500-series error

### 6. CloudWatch Logger

**Responsibility**: Log all requests and responses to CloudWatch

**Interface**:
```
logRequest(request: HTTPRequest, response: HTTPResponse) -> void
logError(error: Error) -> void
```

**Behavior**:
- Log request details (timestamp, body, headers)
- Log response details (status code, body)
- Log errors with stack traces
- Send logs to configured CloudWatch log group

### 7. CloudWatch Metrics Publisher

**Responsibility**: Publish error metrics to CloudWatch

**Interface**:
```
publishErrorMetric(statusCode: number) -> void
```

**Behavior**:
- When 500-series status code occurs, publish metric
- Metric should be compatible with CloudWatch alarm configuration

## Data Models

### Request Model
```json
{
  "topic": "string (required)"
}
```

### Response Models

**Success Response (200)**:
```
Status: 200 OK
Body: "I found an animal"
```

**Error Response (500-series)**:
```
Status: 500 Internal Server Error
Body: Error message (implementation-defined)
```

### CloudWatch Log Entry
```json
{
  "timestamp": "ISO8601 timestamp",
  "requestId": "unique identifier",
  "method": "HTTP method",
  "path": "request path",
  "requestBody": "JSON string",
  "statusCode": "number",
  "responseBody": "string",
  "error": "error message (if applicable)"
}
```

## Infrastructure Components

### Docker Container

**Base Image**: Choose appropriate base (e.g., node:alpine, python:slim)

**Exposed Ports**: 80

**Environment Variables**:
- `AWS_REGION`: AWS region for CloudWatch
- `LOG_GROUP_NAME`: CloudWatch log group name
- `LOG_LEVEL`: Logging verbosity

### ECS Fargate Task Definition

**CPU**: 256 (.25 vCPU)
**Memory**: 512 MB
**Network Mode**: awsvpc

**IAM Role Permissions**:
- `logs:CreateLogStream`
- `logs:PutLogEvents`
- `cloudwatch:PutMetricData`

### API Gateway Configuration

**Type**: HTTP API or REST API
**Protocol**: HTTPS (port 443)
**Integration**: VPC Link to ECS service
**Routes**: 
- POST /topic (or configurable path)

### CloudWatch Resources

**Log Group**: `/aws/ecs/animal-topic-api`
**Retention**: 7 days (configurable)

**Alarm Configuration**:
- Metric: Custom metric for 500 errors
- Threshold: >= 1 error in 1 minute
- Actions: SNS notification (optional)

### CloudFormation Stack Structure

**Template Organization**:
1. Network resources (VPC, subnets, security groups)
2. ECS cluster and task definition
3. ECS service with load balancer integration
4. API Gateway and VPC Link
5. CloudWatch log groups and alarms
6. IAM roles and policies


## Correctness Properties

A property is a characteristic or behavior that should hold true across all valid executions of a system—essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.

### Property 1: Valid JSON Parsing

*For any* valid JSON string, the JSON parser should successfully parse it and return a JSON object without errors.

**Validates: Requirements 3.1**

### Property 2: Topic Field Extraction

*For any* JSON object containing a "topic" field, the topic extractor should successfully extract and return the topic value.

**Validates: Requirements 3.2**

### Property 3: Invalid JSON Error Handling

*For any* invalid JSON string (malformed, incomplete, or non-JSON text), the application should return an HTTP 500 series status code.

**Validates: Requirements 3.3**

### Property 4: Animal Detection Success Response

*For any* request with a topic field containing animal-related content, the application should return HTTP status code 200 with the response body "I found an animal".

**Validates: Requirements 4.1, 4.2**

### Property 5: Non-Animal Detection Error Response

*For any* request with a topic field that does not contain animal-related content, the application should return an HTTP 500 series status code.

**Validates: Requirements 4.3**

### Property 6: Request Logging

*For any* HTTP request received by the application, a corresponding log entry should be created in CloudWatch with request and response details.

**Validates: Requirements 5.1**

### Property 7: Error Metric Publishing

*For any* HTTP response with a 500 series status code, a corresponding error metric should be published to CloudWatch.

**Validates: Requirements 6.1**

## Error Handling

### Error Categories

1. **JSON Parsing Errors**
   - Invalid JSON syntax
   - Empty request body
   - Non-JSON content
   - Response: 500 Internal Server Error

2. **Missing Field Errors**
   - Missing "topic" field in JSON
   - Response: 500 Internal Server Error

3. **Non-Animal Topic Errors**
   - Topic field present but contains no animal content
   - Response: 500 Internal Server Error (per requirements)

4. **Infrastructure Errors**
   - CloudWatch logging failures (should not block request processing)
   - CloudWatch metrics failures (should not block request processing)
   - Log errors but continue processing

### Error Response Format

All error responses should include:
- Appropriate 500-series status code
- Error message in response body
- Logged details in CloudWatch for debugging

### Graceful Degradation

- If CloudWatch logging fails, the application should continue processing requests
- If metrics publishing fails, the application should continue processing requests
- Infrastructure failures should not prevent the core request/response cycle

## Testing Strategy

### Dual Testing Approach

The testing strategy employs both unit tests and property-based tests to ensure comprehensive coverage:

- **Unit tests**: Verify specific examples, edge cases, and error conditions
- **Property tests**: Verify universal properties across all inputs

Both approaches are complementary and necessary for complete validation.

### Unit Testing

Unit tests will focus on:

1. **Specific Examples**
   - Request with "dog" in topic returns 200
   - Request with "cat" in topic returns 200
   - Request with "weather" in topic returns 500
   - Empty topic field handling

2. **Edge Cases**
   - Empty string in topic field
   - Very long topic strings
   - Special characters in topic field
   - Case sensitivity (e.g., "Dog" vs "dog")

3. **Error Conditions**
   - Malformed JSON
   - Missing topic field
   - Null values
   - Wrong data types

4. **Integration Points**
   - CloudWatch logging integration
   - CloudWatch metrics integration
   - HTTP request/response handling

### Property-Based Testing

Property-based tests will verify universal correctness properties using a minimum of 100 iterations per test. Each test will be tagged with a reference to its design document property.

**Testing Framework**: Use appropriate PBT library for chosen language:
- Python: Hypothesis
- JavaScript/TypeScript: fast-check
- Java: jqwik
- Go: gopter

**Property Test Configuration**:
- Minimum 100 iterations per property test
- Tag format: **Feature: animal-topic-api, Property {number}: {property_text}**

**Property Tests to Implement**:

1. **Valid JSON Parsing Property**
   - Generate random valid JSON strings
   - Verify all parse successfully
   - Tag: Feature: animal-topic-api, Property 1: Valid JSON Parsing

2. **Topic Extraction Property**
   - Generate random JSON objects with topic fields
   - Verify topic is always extracted correctly
   - Tag: Feature: animal-topic-api, Property 2: Topic Field Extraction

3. **Invalid JSON Error Property**
   - Generate random invalid JSON strings
   - Verify all return 500 series status codes
   - Tag: Feature: animal-topic-api, Property 3: Invalid JSON Error Handling

4. **Animal Detection Success Property**
   - Generate random topics containing animal names
   - Verify all return 200 with "I found an animal"
   - Tag: Feature: animal-topic-api, Property 4: Animal Detection Success Response

5. **Non-Animal Error Property**
   - Generate random topics without animal names
   - Verify all return 500 series status codes
   - Tag: Feature: animal-topic-api, Property 5: Non-Animal Detection Error Response

6. **Request Logging Property**
   - Generate random valid requests
   - Verify all produce CloudWatch log entries
   - Tag: Feature: animal-topic-api, Property 6: Request Logging

7. **Error Metric Property**
   - Generate requests that produce 500 errors
   - Verify all publish CloudWatch metrics
   - Tag: Feature: animal-topic-api, Property 7: Error Metric Publishing

### Test Data Generators

For property-based testing, implement smart generators:

- **Valid JSON Generator**: Creates well-formed JSON with topic fields
- **Invalid JSON Generator**: Creates malformed JSON strings (missing braces, invalid syntax, etc.)
- **Animal Topic Generator**: Creates topics containing animal names from a predefined list
- **Non-Animal Topic Generator**: Creates topics without animal references
- **Request Generator**: Creates complete HTTP request objects

### Infrastructure Testing

While functional properties focus on application logic, infrastructure should be validated through:

- CloudFormation template validation (syntax checking)
- Deployment smoke tests (can the stack be created?)
- Integration tests (does API Gateway route to ECS correctly?)

These are separate from the property-based tests and may be manual or semi-automated.
