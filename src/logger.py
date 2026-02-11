"""
CloudWatch logger module for Animal Topic API.

This module provides functionality for logging request and response details
to AWS CloudWatch Logs. It handles logging failures gracefully to ensure
that logging issues do not block request processing.
"""

import os
import json
import time
from typing import Optional, Dict, Any
from datetime import datetime
import boto3
from botocore.exceptions import ClientError, BotoCoreError


class CloudWatchLogger:
    """
    Logger that sends log entries to AWS CloudWatch Logs.
    
    This logger is designed to fail gracefully - if CloudWatch is unavailable
    or logging fails, it will not raise exceptions that would block request processing.
    
    Requirements: 5.1, 5.2, 5.3
    """
    
    def __init__(self):
        """
        Initialize the CloudWatch logger.
        
        Reads configuration from environment variables:
        - APP_AWS_REGION: AWS region for CloudWatch (optional, uses Lambda's region if not set)
        - LOG_GROUP_NAME: CloudWatch log group name (required)
        """
        # Lambda automatically sets AWS_REGION, but we can't override it
        # Use APP_AWS_REGION if provided, otherwise use the Lambda environment's region
        self.aws_region = os.environ.get('APP_AWS_REGION') or os.environ.get('AWS_REGION')
        self.log_group_name = os.environ.get('LOG_GROUP_NAME')
        self.log_stream_name = f"app-{int(time.time())}"
        
        self.client = None
        self.enabled = False
        
        # Only initialize if configuration is present
        if self.aws_region and self.log_group_name:
            try:
                self.client = boto3.client('logs', region_name=self.aws_region)
                self._create_log_stream()
                self.enabled = True
            except (ClientError, BotoCoreError) as e:
                # Log to stderr but don't fail
                print(f"Warning: Failed to initialize CloudWatch logger: {e}", flush=True)
                self.enabled = False
        else:
            print("Warning: CloudWatch logging disabled - AWS_REGION or LOG_GROUP_NAME not set", flush=True)
    
    def _create_log_stream(self):
        """
        Create a log stream in the configured log group.
        
        If the log stream already exists, this will silently succeed.
        """
        if not self.client:
            return
        
        try:
            self.client.create_log_stream(
                logGroupName=self.log_group_name,
                logStreamName=self.log_stream_name
            )
        except ClientError as e:
            # ResourceAlreadyExistsException is okay
            if e.response['Error']['Code'] != 'ResourceAlreadyExistsException':
                raise
    
    def log_request(
        self,
        method: str,
        path: str,
        request_body: str,
        status_code: int,
        response_body: str,
        error: Optional[str] = None
    ) -> None:
        """
        Log request and response details to CloudWatch.
        
        Args:
            method: HTTP method (e.g., "POST")
            path: Request path (e.g., "/topic")
            request_body: The request body as a string
            status_code: HTTP status code of the response
            response_body: The response body as a string
            error: Optional error message if an error occurred
            
        This method will not raise exceptions - logging failures are handled gracefully.
        
        Requirements: 5.1, 5.2
        """
        if not self.enabled or not self.client:
            return
        
        try:
            # Create log entry
            log_entry = {
                "timestamp": datetime.utcnow().isoformat() + "Z",
                "method": method,
                "path": path,
                "requestBody": request_body,
                "statusCode": status_code,
                "responseBody": response_body
            }
            
            if error:
                log_entry["error"] = error
            
            # Convert to JSON string
            log_message = json.dumps(log_entry)
            
            # Send to CloudWatch
            self.client.put_log_events(
                logGroupName=self.log_group_name,
                logStreamName=self.log_stream_name,
                logEvents=[
                    {
                        'timestamp': int(time.time() * 1000),
                        'message': log_message
                    }
                ]
            )
        except (ClientError, BotoCoreError, Exception) as e:
            # Log to stderr but don't fail the request
            print(f"Warning: Failed to log to CloudWatch: {e}", flush=True)
    
    def log_error(self, error: Exception, context: Optional[Dict[str, Any]] = None) -> None:
        """
        Log an error to CloudWatch.
        
        Args:
            error: The exception that occurred
            context: Optional dictionary with additional context
            
        This method will not raise exceptions - logging failures are handled gracefully.
        
        Requirements: 5.1, 5.2
        """
        if not self.enabled or not self.client:
            return
        
        try:
            log_entry = {
                "timestamp": datetime.utcnow().isoformat() + "Z",
                "level": "ERROR",
                "error": str(error),
                "errorType": type(error).__name__
            }
            
            if context:
                log_entry["context"] = context
            
            log_message = json.dumps(log_entry)
            
            self.client.put_log_events(
                logGroupName=self.log_group_name,
                logStreamName=self.log_stream_name,
                logEvents=[
                    {
                        'timestamp': int(time.time() * 1000),
                        'message': log_message
                    }
                ]
            )
        except (ClientError, BotoCoreError, Exception) as e:
            print(f"Warning: Failed to log error to CloudWatch: {e}", flush=True)


# Global logger instance
_logger_instance: Optional[CloudWatchLogger] = None


def get_logger() -> CloudWatchLogger:
    """
    Get the global CloudWatch logger instance.
    
    This function implements a singleton pattern to ensure only one
    logger instance is created per application lifecycle.
    
    Returns:
        CloudWatchLogger instance
    """
    global _logger_instance
    if _logger_instance is None:
        _logger_instance = CloudWatchLogger()
    return _logger_instance
