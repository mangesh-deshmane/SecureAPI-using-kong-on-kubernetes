"""
Pytest configuration and fixtures for testing.
"""

import pytest
import os
import tempfile
from app.main import create_app
from app.database import init_db
from app.config import Config


@pytest.fixture
def app():
    """Create and configure a test Flask application instance."""
    # Create a temporary database file
    db_fd, db_path = tempfile.mkstemp()
    
    # Override config for testing
    Config.DATABASE_PATH = db_path
    Config.DEBUG = True
    Config.TESTING = True
    Config.JWT_SECRET_KEY = 'test-secret-key'
    
    # Create the app
    app = create_app()
    app.config['TESTING'] = True
    
    # Initialize the database
    with app.app_context():
        init_db()
    
    yield app
    
    # Cleanup
    os.close(db_fd)
    os.unlink(db_path)


@pytest.fixture
def client(app):
    """Create a test client for the app."""
    return app.test_client()


@pytest.fixture
def runner(app):
    """Create a test CLI runner for the app."""
    return app.test_cli_runner()


@pytest.fixture
def auth_token(client):
    """Get a valid JWT token for testing protected endpoints."""
    response = client.post(
        '/login',
        json={'username': 'admin', 'password': 'admin123'}
    )
    data = response.get_json()
    return data.get('token')


@pytest.fixture
def auth_headers(auth_token):
    """Get authorization headers with valid JWT token."""
    return {'Authorization': f'Bearer {auth_token}'}
