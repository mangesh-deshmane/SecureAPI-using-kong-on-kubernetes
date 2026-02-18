"""
Unit tests for authentication endpoints.
"""

import pytest
from app.auth import create_jwt_token, decode_jwt_token, verify_jwt_token


class TestHealthEndpoint:
    """Tests for /health endpoint."""
    
    def test_health_check_returns_200(self, client):
        """Test that health check returns 200 OK."""
        response = client.get('/health')
        assert response.status_code == 200
    
    def test_health_check_returns_json(self, client):
        """Test that health check returns JSON."""
        response = client.get('/health')
        data = response.get_json()
        assert data is not None
        assert 'status' in data
        assert 'service' in data
    
    def test_health_check_includes_components(self, client):
        """Test that health check includes component status."""
        response = client.get('/health')
        data = response.get_json()
        assert 'components' in data
        assert 'database' in data['components']


class TestMetricsEndpoint:
    """Tests for /metrics endpoint."""
    
    def test_metrics_endpoint_accessible(self, client):
        """Test that metrics endpoint is accessible."""
        response = client.get('/metrics')
        assert response.status_code == 200
    
    def test_metrics_returns_prometheus_format(self, client):
        """Test that metrics returns Prometheus text format."""
        response = client.get('/metrics')
        assert response.content_type.startswith('text/plain')


class TestLoginEndpoint:
    """Tests for /login endpoint."""
    
    def test_login_with_valid_credentials(self, client):
        """Test login with valid credentials."""
        response = client.post(
            '/login',
            json={'username': 'admin', 'password': 'admin123'}
        )
        assert response.status_code == 200
        data = response.get_json()
        assert 'token' in data
        assert 'user' in data
        assert data['user']['username'] == 'admin'
    
    def test_login_with_invalid_password(self, client):
        """Test login with invalid password."""
        response = client.post(
            '/login',
            json={'username': 'admin', 'password': 'wrongpassword'}
        )
        assert response.status_code == 401
        data = response.get_json()
        assert 'error' in data
    
    def test_login_with_nonexistent_user(self, client):
        """Test login with non-existent username."""
        response = client.post(
            '/login',
            json={'username': 'nonexistent', 'password': 'password'}
        )
        assert response.status_code == 401
        data = response.get_json()
        assert 'error' in data
    
    def test_login_without_username(self, client):
        """Test login without username."""
        response = client.post(
            '/login',
            json={'password': 'password'}
        )
        assert response.status_code == 400
        data = response.get_json()
        assert 'error' in data
    
    def test_login_without_password(self, client):
        """Test login without password."""
        response = client.post(
            '/login',
            json={'username': 'admin'}
        )
        assert response.status_code == 400
        data = response.get_json()
        assert 'error' in data
    
    def test_login_without_body(self, client):
        """Test login without request body."""
        response = client.post('/login')
        assert response.status_code == 400
    
    def test_login_with_empty_json(self, client):
        """Test login with empty JSON body."""
        response = client.post('/login', json={})
        assert response.status_code == 400


class TestVerifyEndpoint:
    """Tests for /verify endpoint."""
    
    def test_verify_with_valid_token(self, client, auth_token):
        """Test verify with valid token."""
        response = client.get(f'/verify?token={auth_token}')
        assert response.status_code == 200
        data = response.get_json()
        assert data['valid'] is True
        assert 'payload' in data
    
    def test_verify_with_invalid_token(self, client):
        """Test verify with invalid token."""
        response = client.get('/verify?token=invalid.token.here')
        assert response.status_code == 401
        data = response.get_json()
        assert data['valid'] is False
    
    def test_verify_without_token(self, client):
        """Test verify without token."""
        response = client.get('/verify')
        assert response.status_code == 400
        data = response.get_json()
        assert data['valid'] is False
    
    def test_verify_with_bearer_header(self, client, auth_token):
        """Test verify with Bearer token in header."""
        response = client.get(
            '/verify',
            headers={'Authorization': f'Bearer {auth_token}'}
        )
        assert response.status_code == 200
        data = response.get_json()
        assert data['valid'] is True


class TestUsersEndpoint:
    """Tests for /users endpoint."""
    
    def test_users_with_valid_token(self, client, auth_headers):
        """Test users endpoint with valid authentication."""
        response = client.get('/users', headers=auth_headers)
        assert response.status_code == 200
        data = response.get_json()
        assert 'users' in data
        assert 'total' in data
        assert isinstance(data['users'], list)
    
    def test_users_without_token(self, client):
        """Test users endpoint without authentication."""
        response = client.get('/users')
        assert response.status_code == 401
    
    def test_users_with_invalid_token(self, client):
        """Test users endpoint with invalid token."""
        response = client.get(
            '/users',
            headers={'Authorization': 'Bearer invalid.token.here'}
        )
        assert response.status_code == 401
    
    def test_users_returns_user_list(self, client, auth_headers):
        """Test that users endpoint returns expected data structure."""
        response = client.get('/users', headers=auth_headers)
        data = response.get_json()
        assert len(data['users']) >= 3  # Should have seeded users
        
        # Check user structure
        user = data['users'][0]
        assert 'id' in user
        assert 'username' in user
        assert 'email' in user
        assert 'password_hash' not in user  # Should not expose password hash


class TestJWTTokens:
    """Tests for JWT token functionality."""
    
    def test_create_jwt_token(self):
        """Test JWT token creation."""
        token = create_jwt_token(1, 'testuser')
        assert token is not None
        assert isinstance(token, str)
        assert len(token) > 0
    
    def test_decode_jwt_token(self):
        """Test JWT token decoding."""
        token = create_jwt_token(1, 'testuser')
        payload = decode_jwt_token(token)
        assert payload['sub'] == '1'
        assert payload['username'] == 'testuser'
        assert 'exp' in payload
        assert 'iat' in payload
    
    def test_verify_valid_token(self):
        """Test verification of valid token."""
        token = create_jwt_token(1, 'testuser')
        is_valid, result = verify_jwt_token(token)
        assert is_valid is True
        assert result['username'] == 'testuser'
    
    def test_verify_invalid_token(self):
        """Test verification of invalid token."""
        is_valid, result = verify_jwt_token('invalid.token.here')
        assert is_valid is False
        assert isinstance(result, str)  # Error message


class TestRootEndpoint:
    """Tests for root (/) endpoint."""
    
    def test_root_endpoint_accessible(self, client):
        """Test that root endpoint is accessible."""
        response = client.get('/')
        assert response.status_code == 200
    
    def test_root_returns_service_info(self, client):
        """Test that root endpoint returns service information."""
        response = client.get('/')
        data = response.get_json()
        assert 'service' in data
        assert 'version' in data
        assert 'endpoints' in data
