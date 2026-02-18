"""
Flask middleware for request tracking and logging.

This module provides:
- Request ID generation and tracking
- Request/Response logging
- Performance monitoring
"""

import time
import uuid
from flask import g, request
from functools import wraps
from .logger import logger


def generate_request_id() -> str:
    """Generate a unique request ID."""
    return str(uuid.uuid4())


def setup_request_logging(app):
    """
    Setup request logging middleware.
    
    Args:
        app: Flask application instance
    """
    
    @app.before_request
    def before_request():
        """Execute before each request."""
        # Generate or extract request ID
        g.request_id = request.headers.get('X-Request-ID', generate_request_id())
        g.start_time = time.time()
        
        logger.info(
            f"Request started: {request.method} {request.path}",
            extra={
                'extra_data': {
                    'request_id': g.request_id,
                    'method': request.method,
                    'path': request.path,
                    'remote_addr': request.remote_addr,
                    'user_agent': request.headers.get('User-Agent', 'unknown'),
                }
            }
        )
    
    @app.after_request
    def after_request(response):
        """Execute after each request."""
        if hasattr(g, 'start_time'):
            duration = time.time() - g.start_time
            
            logger.info(
                f"Request completed: {request.method} {request.path} - {response.status_code}",
                extra={
                    'extra_data': {
                        'request_id': g.request_id,
                        'method': request.method,
                        'path': request.path,
                        'status_code': response.status_code,
                        'duration_ms': round(duration * 1000, 2),
                    }
                }
            )
        
        # Add request ID to response headers
        if hasattr(g, 'request_id'):
            response.headers['X-Request-ID'] = g.request_id
        
        return response
    
    @app.teardown_appcontext
    def teardown_request(exception=None):
        """Clean up after request."""
        if exception:
            logger.error(
                f"Request failed with exception",
                exc_info=True,
                extra={
                    'extra_data': {
                        'request_id': getattr(g, 'request_id', 'unknown'),
                        'exception': str(exception),
                    }
                }
            )
