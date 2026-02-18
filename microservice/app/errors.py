"""
Centralized error handling for the User Service.

This module provides:
- Custom exception classes
- Error response formatting
- Global error handlers
"""

from typing import Tuple
from flask import jsonify, Flask
from werkzeug.exceptions import HTTPException
from .logger import logger


class APIError(Exception):
    """Base exception class for API errors."""
    
    def __init__(self, message: str, status_code: int = 400, error_code: str = None):
        super().__init__(message)
        self.message = message
        self.status_code = status_code
        self.error_code = error_code or 'API_ERROR'


class AuthenticationError(APIError):
    """Exception for authentication failures."""
    
    def __init__(self, message: str = "Authentication failed"):
        super().__init__(message, status_code=401, error_code='AUTH_ERROR')


class AuthorizationError(APIError):
    """Exception for authorization failures."""
    
    def __init__(self, message: str = "Insufficient permissions"):
        super().__init__(message, status_code=403, error_code='AUTHORIZATION_ERROR')


class ResourceNotFoundError(APIError):
    """Exception for resource not found."""
    
    def __init__(self, message: str = "Resource not found"):
        super().__init__(message, status_code=404, error_code='NOT_FOUND')


class DatabaseError(APIError):
    """Exception for database errors."""
    
    def __init__(self, message: str = "Database error occurred"):
        super().__init__(message, status_code=500, error_code='DATABASE_ERROR')


def format_error_response(
    message: str,
    status_code: int = 500,
    error_code: str = 'INTERNAL_ERROR',
    details: dict = None
) -> Tuple[dict, int]:
    """
    Format error response in a consistent structure.
    
    Args:
        message: Error message
        status_code: HTTP status code
        error_code: Application-specific error code
        details: Additional error details
        
    Returns:
        Tuple of (response_dict, status_code)
    """
    response = {
        'error': {
            'message': message,
            'code': error_code,
            'status_code': status_code
        }
    }
    
    if details:
        response['error']['details'] = details
    
    return response, status_code


def setup_error_handlers(app: Flask):
    """
    Register global error handlers for the Flask application.
    
    Args:
        app: Flask application instance
    """
    
    @app.errorhandler(APIError)
    def handle_api_error(error: APIError):
        """Handle custom API errors."""
        logger.error(
            f"API Error: {error.message}",
            extra={'extra_data': {
                'error_code': error.error_code,
                'status_code': error.status_code
            }}
        )
        return jsonify(format_error_response(
            message=error.message,
            status_code=error.status_code,
            error_code=error.error_code
        )[0]), error.status_code
    
    @app.errorhandler(HTTPException)
    def handle_http_exception(error: HTTPException):
        """Handle Werkzeug HTTP exceptions."""
        logger.warning(
            f"HTTP Exception: {error.description}",
            extra={'extra_data': {
                'status_code': error.code,
                'name': error.name
            }}
        )
        return jsonify(format_error_response(
            message=error.description or error.name,
            status_code=error.code,
            error_code=error.name.upper().replace(' ', '_')
        )[0]), error.code
    
    @app.errorhandler(404)
    def handle_not_found(error):
        """Handle 404 Not Found errors."""
        logger.warning("Resource not found", extra={'extra_data': {'status_code': 404}})
        return jsonify({
            'error': {
                'message': 'Resource not found',
                'code': 'NOT_FOUND',
                'status_code': 404
            }
        }), 404
    
    @app.errorhandler(500)
    def handle_internal_error(error):
        """Handle 500 Internal Server errors."""
        logger.error(
            "Internal server error",
            exc_info=True,
            extra={'extra_data': {'status_code': 500}}
        )
        return jsonify({
            'error': {
                'message': 'Internal server error',
                'code': 'INTERNAL_ERROR',
                'status_code': 500
            }
        }), 500
    
    @app.errorhandler(Exception)
    def handle_unexpected_error(error):
        """Handle unexpected exceptions."""
        logger.critical(
            f"Unexpected error: {str(error)}",
            exc_info=True,
            extra={'extra_data': {'error_type': type(error).__name__}}
        )
        return jsonify({
            'error': {
                'message': 'An unexpected error occurred',
                'code': 'UNEXPECTED_ERROR',
                'status_code': 500
            }
        }), 500
