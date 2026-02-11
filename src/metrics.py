"""
CloudWatch metrics publisher module for Animal Topic API.

This module provides functionality for publishing custom metrics
to AWS CloudWatch. It handles metrics publishing failures gracefully
to ensure that metrics issues do not block request processing.
"""

import os
from typing import Optional
from datetime import datetime
import boto3
from botocore.exceptions import ClientError, BotoCoreError


class MetricsPublisher:
    """
    Publisher that sends custom metrics to AWS CloudWatch.
    
    This publisher is designed to fail gracefully - if CloudWatch is unavailable
    or metrics publishing fails, it will not raise exceptions that would block
    request processing.
    
    Requirements: 6.1
    """
    
    def __init__(self):
        """
        Initialize the CloudWatch metrics publisher.
        
        Reads configuration from environment variables:
        - APP_AWS_REGION: AWS region for CloudWatch (optional, uses Lambda's region if not set)
        """
        # Lambda automatically sets AWS_REGION, but we can't override it
        # Use APP_AWS_REGION if provided, otherwise use the Lambda environment's region
        self.aws_region = os.environ.get('APP_AWS_REGION') or os.environ.get('AWS_REGION')
        self.namespace = 'AnimalTopicAPI'
        
        self.client = None
        self.enabled = False
        
        # Only initialize if configuration is present
        if self.aws_region:
            try:
                self.client = boto3.client('cloudwatch', region_name=self.aws_region)
                self.enabled = True
            except (ClientError, BotoCoreError) as e:
                # Log to stderr but don't fail
                print(f"Warning: Failed to initialize CloudWatch metrics publisher: {e}", flush=True)
                self.enabled = False
        else:
            print("Warning: CloudWatch metrics disabled - AWS_REGION not set", flush=True)
    
    def publish_error_metric(self, status_code: int) -> None:
        """
        Publish an error metric to CloudWatch when a 500-series status code occurs.
        
        Args:
            status_code: The HTTP status code (should be 500-series)
            
        This method will not raise exceptions - metrics publishing failures
        are handled gracefully.
        
        Requirements: 6.1
        """
        if not self.enabled or not self.client:
            return
        
        # Only publish metrics for 500-series errors
        if status_code < 500 or status_code >= 600:
            return
        
        try:
            self.client.put_metric_data(
                Namespace=self.namespace,
                MetricData=[
                    {
                        'MetricName': 'ErrorCount',
                        'Value': 1.0,
                        'Unit': 'Count',
                        'Timestamp': datetime.utcnow(),
                        'Dimensions': [
                            {
                                'Name': 'StatusCode',
                                'Value': str(status_code)
                            }
                        ]
                    }
                ]
            )
        except (ClientError, BotoCoreError, Exception) as e:
            # Log to stderr but don't fail the request
            print(f"Warning: Failed to publish metric to CloudWatch: {e}", flush=True)


# Global metrics publisher instance
_metrics_publisher_instance: Optional[MetricsPublisher] = None


def get_metrics_publisher() -> MetricsPublisher:
    """
    Get the global CloudWatch metrics publisher instance.
    
    This function implements a singleton pattern to ensure only one
    publisher instance is created per application lifecycle.
    
    Returns:
        MetricsPublisher instance
    """
    global _metrics_publisher_instance
    if _metrics_publisher_instance is None:
        _metrics_publisher_instance = MetricsPublisher()
    return _metrics_publisher_instance
