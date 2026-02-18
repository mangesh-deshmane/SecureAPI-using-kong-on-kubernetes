"""
Health check utilities for monitoring application and dependencies.

This module provides:
- Database health checks
- System health status
- Detailed component health reporting
"""

import sqlite3
from typing import Dict, Any, Tuple
from .config import Config
from .logger import logger


class HealthStatus:
    """Health status constants."""
    HEALTHY = "healthy"
    UNHEALTHY = "unhealthy"
    DEGRADED = "degraded"


def check_database_health() -> Tuple[str, Dict[str, Any]]:
    """
    Check database connectivity and health.
    
    Returns:
        Tuple of (status, details)
    """
    try:
        conn = sqlite3.connect(Config.DATABASE_PATH)
        cursor = conn.cursor()
        
        # Test basic query
        cursor.execute('SELECT 1')
        result = cursor.fetchone()
        
        if result and result[0] == 1:
            # Get table count as additional health metric
            cursor.execute("SELECT COUNT(*) FROM sqlite_master WHERE type='table'")
            table_count = cursor.fetchone()[0]
            
            conn.close()
            
            return HealthStatus.HEALTHY, {
                'status': HealthStatus.HEALTHY,
                'message': 'Database is accessible',
                'table_count': table_count,
                'database_path': Config.DATABASE_PATH
            }
        else:
            conn.close()
            return HealthStatus.UNHEALTHY, {
                'status': HealthStatus.UNHEALTHY,
                'message': 'Database query returned unexpected result'
            }
            
    except sqlite3.Error as e:
        logger.error(f"Database health check failed: {str(e)}")
        return HealthStatus.UNHEALTHY, {
            'status': HealthStatus.UNHEALTHY,
            'message': f'Database error: {str(e)}'
        }
    except Exception as e:
        logger.error(f"Unexpected error in database health check: {str(e)}")
        return HealthStatus.UNHEALTHY, {
            'status': HealthStatus.UNHEALTHY,
            'message': f'Unexpected error: {str(e)}'
        }


def get_overall_health() -> Tuple[str, Dict[str, Any], int]:
    """
    Get overall application health status.
    
    Returns:
        Tuple of (status, health_data, http_status_code)
    """
    components = {}
    
    # Check database
    db_status, db_details = check_database_health()
    components['database'] = db_details
    
    # Determine overall status
    if all(comp['status'] == HealthStatus.HEALTHY for comp in components.values()):
        overall_status = HealthStatus.HEALTHY
        http_status = 200
    elif any(comp['status'] == HealthStatus.UNHEALTHY for comp in components.values()):
        overall_status = HealthStatus.UNHEALTHY
        http_status = 503  # Service Unavailable
    else:
        overall_status = HealthStatus.DEGRADED
        http_status = 200  # Still operational but degraded
    
    health_data = {
        'status': overall_status,
        'service': 'user-service',
        'version': '1.0.0',
        'components': components
    }
    
    return overall_status, health_data, http_status
