"""
Prometheus metrics for application monitoring.

This module provides:
- Request metrics (count, duration, etc.)
- Business metrics (logins, users, etc.)
- System metrics (database queries, etc.)
"""

from prometheus_client import Counter, Histogram, Gauge, generate_latest, CONTENT_TYPE_LATEST
from flask import Response
from functools import wraps
import time


# Request metrics
request_count = Counter(
    'http_requests_total',
    'Total HTTP requests',
    ['method', 'endpoint', 'status_code']
)

request_duration = Histogram(
    'http_request_duration_seconds',
    'HTTP request duration in seconds',
    ['method', 'endpoint']
)

# Authentication metrics
login_attempts_total = Counter(
    'login_attempts_total',
    'Total login attempts',
    ['status']  # success or failure
)

active_tokens = Gauge(
    'active_jwt_tokens',
    'Number of active JWT tokens'
)

# Database metrics
database_queries_total = Counter(
    'database_queries_total',
    'Total database queries',
    ['operation']  # select, insert, update, delete
)

database_query_duration = Histogram(
    'database_query_duration_seconds',
    'Database query duration in seconds',
    ['operation']
)

database_errors_total = Counter(
    'database_errors_total',
    'Total database errors'
)

# Application metrics
users_total = Gauge(
    'users_total',
    'Total number of users'
)


def track_request_metrics(f):
    """
    Decorator to track request metrics.
    
    Usage:
        @app.route('/endpoint')
        @track_request_metrics
        def endpoint():
            return 'response'
    """
    @wraps(f)
    def decorated(*args, **kwargs):
        start_time = time.time()
        
        try:
            response = f(*args, **kwargs)
            status_code = 200
            if isinstance(response, tuple) and len(response) > 1:
                status_code = response[1]
            
            return response
        finally:
            duration = time.time() - start_time
            
            # Record metrics
            from flask import request
            request_count.labels(
                method=request.method,
                endpoint=request.endpoint or 'unknown',
                status_code=status_code
            ).inc()
            
            request_duration.labels(
                method=request.method,
                endpoint=request.endpoint or 'unknown'
            ).observe(duration)
    
    return decorated


def get_metrics():
    """
    Generate Prometheus metrics output.
    
    Returns:
        Response with metrics in Prometheus format
    """
    return Response(generate_latest(), mimetype=CONTENT_TYPE_LATEST)


def record_login_attempt(success: bool):
    """Record a login attempt."""
    status = 'success' if success else 'failure'
    login_attempts_total.labels(status=status).inc()


def record_database_query(operation: str, duration: float = None):
    """
    Record a database query.
    
    Args:
        operation: Query operation (select, insert, update, delete)
        duration: Query duration in seconds (optional)
    """
    database_queries_total.labels(operation=operation).inc()
    
    if duration is not None:
        database_query_duration.labels(operation=operation).observe(duration)


def record_database_error():
    """Record a database error."""
    database_errors_total.inc()


def update_users_count(count: int):
    """Update the total users gauge."""
    users_total.set(count)
