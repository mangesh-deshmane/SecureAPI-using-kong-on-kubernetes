"""
Main entry point for the User Service Flask application.

This module:
- Creates and configures the Flask application
- Registers API blueprints
- Initializes the database
- Starts the server

Key Concept: Flask Application Factory Pattern
----------------------------------------------
While this is a simple setup, the pattern used here can be extended
to the application factory pattern for larger applications:
- create_app() function that returns configured app
- Enables testing with different configurations
- Supports multiple app instances
"""

from flask import Flask, jsonify
from .config import Config
from .database import init_db
from .routes import api
from .middleware import setup_request_logging
from .logger import logger, setup_logging
from .errors import setup_error_handlers
from .cors import setup_cors, add_security_headers


def create_app():
    """
    Create and configure the Flask application.
    
    Returns:
        Configured Flask application instance
    """
    app = Flask(__name__)
    
    # Load configuration
    app.config.from_object(Config)
    
    # Setup logging
    log_level = 'DEBUG' if Config.DEBUG else 'INFO'
    setup_logging('user-service', log_level)
    
    # Setup request logging middleware
    setup_request_logging(app)
    
    # Setup error handlers
    setup_error_handlers(app)
    
    # Setup CORS
    setup_cors(app)
    
    # Add security headers
    add_security_headers(app)
    
    # Register API blueprint at root level
    # Routes will be accessible at /health, /login, /users, etc.
    # Kong will route to these endpoints
    app.register_blueprint(api)
    
    # Global error handlers
    @app.errorhandler(404)
    def not_found(error):
        return jsonify({'error': 'Resource not found'}), 404
    
    @app.errorhandler(500)
    def internal_error(error):
        return jsonify({'error': 'Internal server error'}), 500
    
    # Root endpoint
    @app.route('/')
    def root():
        return jsonify({
            'service': 'user-service',
            'version': '1.0.0',
            'endpoints': {
                'health': '/health',
                'login': '/login',
                'verify': '/verify',
                'users': '/users (requires JWT)'
            }
        })
    
    return app


# Application instance
app = create_app()

# Initialize database when module is imported (for gunicorn)
# This ensures the database is ready before handling requests
logger.info("Initializing database...")
init_db()


def main():
    """
    Main entry point - initializes database and starts server.
    """
    # Initialize database (creates tables and seeds data if needed)
    logger.info("Initializing database...")
    init_db()
    
    # Start Flask development server
    # In production, use gunicorn or uwsgi instead
    logger.info(f"Starting User Service on {Config.HOST}:{Config.PORT}")
    app.run(
        host=Config.HOST,
        port=Config.PORT,
        debug=Config.DEBUG
    )


if __name__ == '__main__':
    main()

