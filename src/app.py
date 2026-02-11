"""
Flask application for Animal Topic API.

This module provides the HTTP server that receives POST requests,
processes them through the parser and detector, and returns appropriate responses.
"""

from flask import Flask, request, Response
from src.parser import parse_request, ParseError, MissingFieldError
from src.detector import contains_animal
from src.logger import get_logger
from src.metrics import get_metrics_publisher


app = Flask(__name__)

# Initialize CloudWatch logger and metrics publisher
logger = get_logger()
metrics_publisher = get_metrics_publisher()


def generate_response(has_animal: bool) -> Response:
    """
    Generate appropriate HTTP response based on animal detection result.
    
    Args:
        has_animal: Boolean indicating if animal content was detected
        
    Returns:
        Flask Response object with appropriate status code and body
        
    Requirements: 4.1, 4.2, 4.3
    """
    if has_animal:
        return Response("I found an animal", status=200, mimetype='text/plain')
    else:
        return Response("No animal found", status=500, mimetype='text/plain')


@app.route('/topic', methods=['POST'])
def handle_topic_request():
    """
    Handle POST requests to the /topic endpoint.
    
    This endpoint:
    1. Parses the JSON request body
    2. Extracts the topic field
    3. Checks if the topic contains animal content
    4. Returns 200 with "I found an animal" if animal detected
    5. Returns 500 error if no animal or parsing fails
    
    Requirements: 1.3, 4.1, 4.2, 4.3, 5.1
    """
    # Get request body
    body = request.get_data(as_text=True)
    
    # Parse request and extract topic
    topic, error = parse_request(body)
    
    # If parsing failed, return 500 error
    if error is not None:
        response = Response(str(error), status=500, mimetype='text/plain')
        
        # Publish error metric to CloudWatch
        metrics_publisher.publish_error_metric(500)
        
        # Log request and response
        logger.log_request(
            method=request.method,
            path=request.path,
            request_body=body,
            status_code=500,
            response_body=str(error),
            error=str(error)
        )
        
        return response
    
    # Check if topic contains animal content
    has_animal = contains_animal(topic)
    
    # Generate and return appropriate response
    response = generate_response(has_animal)
    
    # Publish error metric if 500 status code
    if response.status_code >= 500:
        metrics_publisher.publish_error_metric(response.status_code)
    
    # Log request and response
    logger.log_request(
        method=request.method,
        path=request.path,
        request_body=body,
        status_code=response.status_code,
        response_body=response.get_data(as_text=True),
        error=None if has_animal else "No animal found"
    )
    
    return response


@app.route('/health', methods=['GET'])
def health_check():
    """
    Health check endpoint for container orchestration.
    
    Returns:
        200 OK response
    """
    return Response("OK", status=200, mimetype='text/plain')


if __name__ == '__main__':
    # Run Flask app on port 80
    # In production, this should be run with a proper WSGI server
    app.run(host='0.0.0.0', port=80, debug=False)
