"""
Unit tests for input validation.
"""

import pytest
from app.validators import (
    Validator,
    ValidationError,
    validate_login_request,
    validate_registration_request,
)


class TestValidateRequiredFields:
    """Tests for required field validation."""
    
    def test_all_required_fields_present(self):
        """Test validation passes when all fields are present."""
        data = {'username': 'test', 'password': 'pass'}
        Validator.validate_required_fields(data, ['username', 'password'])
        # Should not raise exception
    
    def test_missing_required_field(self):
        """Test validation fails when field is missing."""
        data = {'username': 'test'}
        with pytest.raises(ValidationError) as exc_info:
            Validator.validate_required_fields(data, ['username', 'password'])
        assert 'password' in str(exc_info.value.message)
    
    def test_empty_required_field(self):
        """Test validation fails when field is empty."""
        data = {'username': 'test', 'password': ''}
        with pytest.raises(ValidationError):
            Validator.validate_required_fields(data, ['username', 'password'])


class TestValidateStringLength:
    """Tests for string length validation."""
    
    def test_valid_string_length(self):
        """Test validation passes for valid length."""
        Validator.validate_string_length('test', 'field', 1, 10)
        # Should not raise exception
    
    def test_string_too_short(self):
        """Test validation fails for too short string."""
        with pytest.raises(ValidationError) as exc_info:
            Validator.validate_string_length('ab', 'field', 3, 10)
        assert 'at least 3' in exc_info.value.message
    
    def test_string_too_long(self):
        """Test validation fails for too long string."""
        with pytest.raises(ValidationError) as exc_info:
            Validator.validate_string_length('a' * 11, 'field', 1, 10)
        assert 'at most 10' in exc_info.value.message
    
    def test_non_string_value(self):
        """Test validation fails for non-string value."""
        with pytest.raises(ValidationError) as exc_info:
            Validator.validate_string_length(123, 'field', 1, 10)
        assert 'must be a string' in exc_info.value.message


class TestValidateUsername:
    """Tests for username validation."""
    
    def test_valid_username(self):
        """Test validation passes for valid username."""
        Validator.validate_username('user123')
        Validator.validate_username('test_user')
        Validator.validate_username('test-user')
        # Should not raise exceptions
    
    def test_username_too_short(self):
        """Test validation fails for too short username."""
        with pytest.raises(ValidationError):
            Validator.validate_username('ab')
    
    def test_username_too_long(self):
        """Test validation fails for too long username."""
        with pytest.raises(ValidationError):
            Validator.validate_username('a' * 51)
    
    def test_username_invalid_start(self):
        """Test validation fails when username doesn't start with letter."""
        with pytest.raises(ValidationError):
            Validator.validate_username('123user')
    
    def test_username_invalid_characters(self):
        """Test validation fails for invalid characters."""
        with pytest.raises(ValidationError):
            Validator.validate_username('user@name')
        with pytest.raises(ValidationError):
            Validator.validate_username('user name')


class TestValidateEmail:
    """Tests for email validation."""
    
    def test_valid_email(self):
        """Test validation passes for valid email."""
        Validator.validate_email('test@example.com')
        Validator.validate_email('user.name@domain.co.uk')
        # Should not raise exceptions
    
    def test_invalid_email_format(self):
        """Test validation fails for invalid email format."""
        with pytest.raises(ValidationError):
            Validator.validate_email('invalid.email')
        with pytest.raises(ValidationError):
            Validator.validate_email('invalid@')
        with pytest.raises(ValidationError):
            Validator.validate_email('@domain.com')
    
    def test_email_too_short(self):
        """Test validation fails for too short email."""
        with pytest.raises(ValidationError):
            Validator.validate_email('a@')


class TestValidatePassword:
    """Tests for password validation."""
    
    def test_valid_password(self):
        """Test validation passes for valid password."""
        Validator.validate_password('Password123')
        Validator.validate_password('MySecurePass1')
        # Should not raise exceptions
    
    def test_password_too_short(self):
        """Test validation fails for too short password."""
        with pytest.raises(ValidationError) as exc_info:
            Validator.validate_password('Pass1')
        assert 'at least 8' in exc_info.value.message
    
    def test_password_no_uppercase(self):
        """Test validation fails without uppercase letter."""
        with pytest.raises(ValidationError) as exc_info:
            Validator.validate_password('password123')
        assert 'uppercase' in exc_info.value.message
    
    def test_password_no_lowercase(self):
        """Test validation fails without lowercase letter."""
        with pytest.raises(ValidationError) as exc_info:
            Validator.validate_password('PASSWORD123')
        assert 'lowercase' in exc_info.value.message
    
    def test_password_no_digit(self):
        """Test validation fails without digit."""
        with pytest.raises(ValidationError) as exc_info:
            Validator.validate_password('PasswordOnly')
        assert 'digit' in exc_info.value.message


class TestSanitizeString:
    """Tests for string sanitization."""
    
    def test_sanitize_removes_whitespace(self):
        """Test that sanitization removes leading/trailing whitespace."""
        result = Validator.sanitize_string('  test  ')
        assert result == 'test'
    
    def test_sanitize_truncates_to_max_length(self):
        """Test that sanitization truncates to max length."""
        result = Validator.sanitize_string('a' * 300, max_length=10)
        assert len(result) == 10
    
    def test_sanitize_handles_non_string(self):
        """Test that sanitization converts non-string to string."""
        result = Validator.sanitize_string(123)
        assert result == '123'


class TestValidateLoginRequest:
    """Tests for login request validation."""
    
    def test_valid_login_request(self):
        """Test validation passes for valid login request."""
        data = {'username': 'testuser', 'password': 'password123'}
        username, password = validate_login_request(data)
        assert username == 'testuser'
        assert password == 'password123'
    
    def test_login_request_sanitizes_username(self):
        """Test that username is sanitized."""
        data = {'username': '  testuser  ', 'password': 'password123'}
        username, password = validate_login_request(data)
        assert username == 'testuser'
    
    def test_login_request_missing_fields(self):
        """Test validation fails for missing fields."""
        with pytest.raises(ValidationError):
            validate_login_request({'username': 'test'})
        with pytest.raises(ValidationError):
            validate_login_request({'password': 'pass'})


class TestValidateRegistrationRequest:
    """Tests for registration request validation."""
    
    def test_valid_registration_request(self):
        """Test validation passes for valid registration."""
        data = {
            'username': 'newuser',
            'email': 'new@example.com',
            'password': 'SecurePass123'
        }
        username, email, password = validate_registration_request(data)
        assert username == 'newuser'
        assert email == 'new@example.com'
        assert password == 'SecurePass123'
    
    def test_registration_normalizes_email(self):
        """Test that email is converted to lowercase."""
        data = {
            'username': 'newuser',
            'email': 'NEW@EXAMPLE.COM',
            'password': 'SecurePass123'
        }
        username, email, password = validate_registration_request(data)
        assert email == 'new@example.com'
    
    def test_registration_weak_password(self):
        """Test validation fails for weak password."""
        data = {
            'username': 'newuser',
            'email': 'new@example.com',
            'password': 'weak'
        }
        with pytest.raises(ValidationError):
            validate_registration_request(data)
    
    def test_registration_invalid_email(self):
        """Test validation fails for invalid email."""
        data = {
            'username': 'newuser',
            'email': 'invalid-email',
            'password': 'SecurePass123'
        }
        with pytest.raises(ValidationError):
            validate_registration_request(data)
    
    def test_registration_invalid_username(self):
        """Test validation fails for invalid username."""
        data = {
            'username': '12invalid',  # Can't start with digit
            'email': 'new@example.com',
            'password': 'SecurePass123'
        }
        with pytest.raises(ValidationError):
            validate_registration_request(data)
