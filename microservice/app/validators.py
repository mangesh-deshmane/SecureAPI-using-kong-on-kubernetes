"""
Input validation utilities for API requests.

This module provides:
- Request data validation
- Input sanitization
- Common validation patterns
"""

import re
from typing import Dict, Any, List, Optional, Tuple
from flask import jsonify


class ValidationError(Exception):
    """Custom exception for validation errors."""
    
    def __init__(self, message: str, field: str = None):
        self.message = message
        self.field = field
        super().__init__(self.message)


class Validator:
    """Base validator class for request data validation."""
    
    @staticmethod
    def validate_required_fields(data: Dict[str, Any], required_fields: List[str]) -> None:
        """
        Validate that all required fields are present.
        
        Args:
            data: Request data dictionary
            required_fields: List of required field names
            
        Raises:
            ValidationError: If any required field is missing
        """
        missing_fields = [field for field in required_fields if field not in data or not data[field]]
        
        if missing_fields:
            raise ValidationError(
                f"Missing required fields: {', '.join(missing_fields)}",
                field=missing_fields[0]
            )
    
    @staticmethod
    def validate_string_length(
        value: str, 
        field_name: str, 
        min_length: int = 1, 
        max_length: int = 255
    ) -> None:
        """
        Validate string length.
        
        Args:
            value: String value to validate
            field_name: Name of the field (for error messages)
            min_length: Minimum allowed length
            max_length: Maximum allowed length
            
        Raises:
            ValidationError: If string length is invalid
        """
        if not isinstance(value, str):
            raise ValidationError(f"{field_name} must be a string", field=field_name)
        
        if len(value) < min_length:
            raise ValidationError(
                f"{field_name} must be at least {min_length} characters long",
                field=field_name
            )
        
        if len(value) > max_length:
            raise ValidationError(
                f"{field_name} must be at most {max_length} characters long",
                field=field_name
            )
    
    @staticmethod
    def validate_username(username: str) -> None:
        """
        Validate username format.
        
        Rules:
        - 3-50 characters
        - Alphanumeric, underscore, hyphen only
        - Must start with letter
        
        Args:
            username: Username to validate
            
        Raises:
            ValidationError: If username is invalid
        """
        Validator.validate_string_length(username, 'username', min_length=3, max_length=50)
        
        pattern = r'^[a-zA-Z][a-zA-Z0-9_-]*$'
        if not re.match(pattern, username):
            raise ValidationError(
                "Username must start with a letter and contain only alphanumeric characters, underscores, and hyphens",
                field='username'
            )
    
    @staticmethod
    def validate_email(email: str) -> None:
        """
        Validate email format.
        
        Args:
            email: Email address to validate
            
        Raises:
            ValidationError: If email is invalid
        """
        Validator.validate_string_length(email, 'email', min_length=3, max_length=255)
        
        # Basic email pattern (not RFC 5322 compliant, but good enough)
        pattern = r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$'
        if not re.match(pattern, email):
            raise ValidationError("Invalid email format", field='email')
    
    @staticmethod
    def validate_password(password: str) -> None:
        """
        Validate password strength.
        
        Rules:
        - 8-128 characters
        - At least one uppercase letter
        - At least one lowercase letter
        - At least one digit
        
        Args:
            password: Password to validate
            
        Raises:
            ValidationError: If password is too weak
        """
        Validator.validate_string_length(password, 'password', min_length=8, max_length=128)
        
        if not re.search(r'[A-Z]', password):
            raise ValidationError(
                "Password must contain at least one uppercase letter",
                field='password'
            )
        
        if not re.search(r'[a-z]', password):
            raise ValidationError(
                "Password must contain at least one lowercase letter",
                field='password'
            )
        
        if not re.search(r'\d', password):
            raise ValidationError(
                "Password must contain at least one digit",
                field='password'
            )
    
    @staticmethod
    def sanitize_string(value: str, max_length: int = 255) -> str:
        """
        Sanitize string input.
        
        Args:
            value: String to sanitize
            max_length: Maximum allowed length
            
        Returns:
            Sanitized string
        """
        if not isinstance(value, str):
            return str(value)
        
        # Strip whitespace
        value = value.strip()
        
        # Truncate to max length
        value = value[:max_length]
        
        return value


def validate_login_request(data: Dict[str, Any]) -> Tuple[str, str]:
    """
    Validate login request data.
    
    Args:
        data: Request data dictionary
        
    Returns:
        Tuple of (username, password)
        
    Raises:
        ValidationError: If validation fails
    """
    Validator.validate_required_fields(data, ['username', 'password'])
    
    username = Validator.sanitize_string(data['username'])
    password = data['password']  # Don't sanitize passwords
    
    # Basic validation (not strict for login to prevent user enumeration)
    Validator.validate_string_length(username, 'username', min_length=1, max_length=50)
    Validator.validate_string_length(password, 'password', min_length=1, max_length=128)
    
    return username, password


def validate_registration_request(data: Dict[str, Any]) -> Tuple[str, str, str]:
    """
    Validate user registration request data.
    
    Args:
        data: Request data dictionary
        
    Returns:
        Tuple of (username, email, password)
        
    Raises:
        ValidationError: If validation fails
    """
    Validator.validate_required_fields(data, ['username', 'email', 'password'])
    
    username = Validator.sanitize_string(data['username'])
    email = Validator.sanitize_string(data['email'].lower())
    password = data['password']
    
    # Strict validation for registration
    Validator.validate_username(username)
    Validator.validate_email(email)
    Validator.validate_password(password)
    
    return username, email, password


def validation_error_response(error: ValidationError) -> tuple:
    """
    Create error response for validation errors.
    
    Args:
        error: ValidationError instance
        
    Returns:
        Tuple of (response, status_code)
    """
    return jsonify({
        'error': error.message,
        'field': error.field,
        'type': 'validation_error'
    }), 400
