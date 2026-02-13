"""
AWS Lambda handler for Animal Topic API.

This module provides the Lambda function handler that processes API Gateway events,
routes them through the application logic, and returns appropriate responses.
"""

import json
import os
import math
import sys
from src.parser import parse_request
from src.detector import contains_animal
from src.logger import get_logger
from src.metrics import get_metrics_publisher


# Initialize CloudWatch logger and metrics publisher
logger = get_logger()
metrics_publisher = get_metrics_publisher()

# Increase the limit for integer string conversion (needed for large factorials)
# factorial(32768) will have approximately 130,000+ digits
sys.set_int_max_str_digits(200000)


def compute_factorial(n):
    """
    Compute factorial of n.
    
    This is an intentionally expensive operation for testing purposes.
    
    Args:
        n: The number to compute factorial for
        
    Returns:
        The factorial of n
    """
    return math.factorial(n)


def lambda_handler(event, context):
    """
    AWS Lambda handler function for processing API Gateway requests.
    
    Args:
        event: API Gateway event containing request details
        context: Lambda context object
        
    Returns:
        Dictionary with statusCode, headers, and body for API Gateway response
        
    Requirements: 1.3, 4.1, 4.2, 4.3, 5.1
    """
    # Extract request body from API Gateway event
    body = event.get('body', '')
    
    # Handle base64 encoded body (if API Gateway sends it that way)
    if event.get('isBase64Encoded', False):
        import base64
        body = base64.b64decode(body).decode('utf-8')
    
    # Get request metadata
    http_method = event.get('requestContext', {}).get('http', {}).get('method', 'POST')
    path = event.get('requestContext', {}).get('http', {}).get('path', '/topic')
    
    # Parse request and extract topic
    topic, error = parse_request(body)
    
    # If parsing failed, return 500 error
    if error is not None:
        error_message = str(error)
        
        # Publish error metric to CloudWatch
        metrics_publisher.publish_error_metric(500)
        
        # Log request and response
        logger.log_request(
            method=http_method,
            path=path,
            request_body=body,
            status_code=500,
            response_body=error_message,
            error=error_message
        )
        
        return {
            'statusCode': 500,
            'headers': {
                'Content-Type': 'text/plain'
            },
            'body': error_message
        }
    
    # Check if topic contains animal content
    has_animal = contains_animal(topic)
    
    # Special handling: if topic contains "llama", perform expensive factorial operation
    if "llama" in topic.lower():
        factorial_result = compute_factorial(32768)
        # Log the factorial computation (just the length, as the number is huge)
        logger.log_request(
            method=http_method,
            path=path,
            request_body=body,
            status_code=200,
            response_body=f"Computed factorial(32768) - result has {len(str(factorial_result))} digits",
            error=None
        )
    
    # Generate appropriate response
    if has_animal:
        status_code = 200
        response_body = "I found an animal"
        error_msg = None
    else:
        status_code = 500
        response_body = "No animal found"
        error_msg = "No animal found"
        
        # Publish error metric for 500 status
        metrics_publisher.publish_error_metric(status_code)
    
    # Log request and response
    logger.log_request(
        method=http_method,
        path=path,
        request_body=body,
        status_code=status_code,
        response_body=response_body,
        error=error_msg
    )
    
    return {
        'statusCode': status_code,
        'headers': {
            'Content-Type': 'text/plain'
        },
        'body': response_body
    }
