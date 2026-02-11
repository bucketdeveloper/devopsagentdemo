"""
Request parser module for Animal Topic API.

This module provides functions for parsing JSON request bodies
and extracting the topic field from parsed JSON objects.
"""

import json
from typing import Dict, Any, Tuple, Optional


class ParseError(Exception):
    """Raised when JSON parsing fails."""
    pass


class MissingFieldError(Exception):
    """Raised when the topic field is missing from JSON."""
    pass


def parse_json(body: str) -> Dict[str, Any]:
    """
    Parse a JSON string into a dictionary.
    
    Args:
        body: The request body as a string
        
    Returns:
        Parsed JSON object as a dictionary
        
    Raises:
        ParseError: If the body is not valid JSON
        
    Requirements: 3.1
    """
    if not body or not body.strip():
        raise ParseError("Request body is empty")
    
    try:
        parsed = json.loads(body)
        if not isinstance(parsed, dict):
            raise ParseError("JSON must be an object")
        return parsed
    except json.JSONDecodeError as e:
        raise ParseError(f"Invalid JSON: {str(e)}")


def extract_topic(json_obj: Dict[str, Any]) -> str:
    """
    Extract the topic field from a JSON object.
    
    Args:
        json_obj: Parsed JSON object as a dictionary
        
    Returns:
        The value of the topic field as a string
        
    Raises:
        MissingFieldError: If the topic field is not present
        
    Requirements: 3.2
    """
    if "topic" not in json_obj:
        raise MissingFieldError("Missing required field: topic")
    
    topic = json_obj["topic"]
    
    if topic is None:
        raise MissingFieldError("Topic field cannot be null")
    
    if not isinstance(topic, str):
        raise MissingFieldError(f"Topic field must be a string, got {type(topic).__name__}")
    
    return topic


def parse_request(body: str) -> Tuple[Optional[str], Optional[Exception]]:
    """
    Parse request body and extract topic field.
    
    This is a convenience function that combines JSON parsing and topic extraction.
    
    Args:
        body: The request body as a string
        
    Returns:
        A tuple of (topic, error). If successful, topic is a string and error is None.
        If failed, topic is None and error contains the exception.
        
    Requirements: 3.1, 3.2, 3.3
    """
    try:
        json_obj = parse_json(body)
        topic = extract_topic(json_obj)
        return (topic, None)
    except (ParseError, MissingFieldError) as e:
        return (None, e)
