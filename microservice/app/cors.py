"""
CORS (Cross-Origin Resource Sharing) configuration.

This module provides:
- CORS middleware setup
- Configurable allowed origins
- Security headers
"""

from flask import Flask
from flask_cors import CORS


def setup_cors(app: Flask):
    """
    Configure CORS for the Flask application.
    
    Args:
        app: Flask application instance
    """
    # Get allowed origins from config
    allowed_origins = app.config.get('CORS_ORIGINS', '*')
    
    if isinstance(allowed_origins, str):
        # Convert comma-separated string to list
        allowed_origins = [origin.strip() for origin in allowed_origins.split(',')]
    
    # Configure CORS
    CORS(app, resources={
        r"/*": {
            "origins": allowed_origins,
            "methods": ["GET", "POST", "PUT", "DELETE", "OPTIONS"],
            "allow_headers": ["Content-Type", "Authorization", "X-Request-ID"],
            "expose_headers": ["X-Request-ID", "X-Response-Time"],
            "supports_credentials": True,
            "max_age": 3600
        }
    })


def add_security_headers(app: Flask):
    """
    Add security headers to all responses.
    
    Args:
        app: Flask application instance
    """
    @app.after_request
    def set_security_headers(response):
        """Add security headers to response."""
        # Prevent clickjacking
        response.headers['X-Frame-Options'] = 'DENY'
        
        # Prevent MIME type sniffing
        response.headers['X-Content-Type-Options'] = 'nosniff'
        
        # Enable XSS protection
        response.headers['X-XSS-Protection'] = '1; mode=block'
        
        # Content Security Policy
        response.headers['Content-Security-Policy'] = (
            "default-src 'self'; "
            "script-src 'self'; "
            "style-src 'self' 'unsafe-inline'; "
            "img-src 'self' data:; "
            "font-src 'self'; "
            "connect-src 'self'; "
            "frame-ancestors 'none'"
        )
        
        # Referrer Policy
        response.headers['Referrer-Policy'] = 'strict-origin-when-cross-origin'
        
        # Permissions Policy (formerly Feature Policy)
        response.headers['Permissions-Policy'] = (
            "geolocation=(), "
            "microphone=(), "
            "camera=(), "
            "payment=()"
        )
        
        # Strict Transport Security (HTTPS only)
        # Only enable if using HTTPS
        if app.config.get('HTTPS_ENABLED', False):
            response.headers['Strict-Transport-Security'] = (
                'max-age=31536000; includeSubDomains; preload'
            )
        
        return response
