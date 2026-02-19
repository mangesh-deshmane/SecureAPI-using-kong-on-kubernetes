# Kong Deployment - Issue Resolution

## Problem Summary
Kong pods were failing health checks with HTTP 400/500/503 errors after initial deployment.

## Root Cause
The Kong Helm chart values.yaml had a conflicting configuration:
- **Declarative DB-less mode**: `declarative_config: /kong-config/kong.yaml`
- **Ingress Controller mode**: Using KongPlugin CRDs + Ingress resources

These two modes are **incompatible** and cannot run simultaneously. Kong's Ingress Controller was trying to push configuration via the Admin API, but Kong expected a static declarative config file.

## Solution Implemented

### 1. **Removed Declarative Config Reference**
Updated [helm/kong/values.yaml](helm/kong/values.yaml):
```yaml
# BEFORE (WRONG):
env:
  database: "off"
  declarative_config: /kong-config/kong.yaml  # ❌ Conflicts with Ingress Controller

# AFTER (CORRECT):
env:
  database: "off"
  # No declarative_config - using Ingress Controller mode
```

### 2. **Clean Reinstall**
```powershell
# Uninstall Kong
helm uninstall kong -n api-platform --wait

# Reinstall with corrected configuration
helm install kong kong/kong -n api-platform -f helm/kong/values.yaml --wait
```

### 3. **Applied Plugins Incrementally**
Created separate plugin files to isolate issues:
- [kong/kong-plugins-safe.yaml](kong/kong-plugins-safe.yaml) - CORS, rate limiting, correlation-id, request size limiting
- [kong/kong-plugins-transformers.yaml](kong/kong-plugins-transformers.yaml) - IP restriction, request/response transformers
- [kong/kong-jwt.yaml](kong/kong-jwt.yaml) - JWT plugin + consumers (not used on endpoints)

### 4. **Updated Ingress Resources**
[kong/user-service-ingress-simple.yaml](kong/user-service-ingress-simple.yaml):
```yaml
# Public routes (health, login, /)
annotations:
  konghq.com/plugins: rate-limiting,ip-restriction,cors,request-transformer,response-transformer,correlation-id,request-size-limiting

# Protected routes (/users)
# Note: Kong JWT plugin NOT used - application handles JWT validation internally
annotations:
  konghq.com/plugins: rate-limiting,ip-restriction,cors,request-transformer,response-transformer,correlation-id,request-size-limiting
```

## Final Configuration

### Active Kong Plugins (7 total)
1. **rate-limiting**: 10 requests/minute per IP
2. **ip-restriction**: Whitelist localhost + private networks (127.0.0.1, 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16)
3. **cors**: Cross-origin resource sharing
4. **request-transformer**: Adds X-Kong-Gateway, X-Forwarded-Proto headers
5. **response-transformer**: Adds X-Powered-By, X-Service headers
6. **correlation-id**: Request tracking (X-Request-ID)
7. **request-size-limiting**: 10 MB max payload

### JWT Authentication
- **Kong JWT Plugin**: Configured but NOT applied to routes
- **Application JWT**: User-service generates/validates its own JWT tokens
- **Reason**: Kong's JWT plugin expects Kong-specific keys; our app already handles JWT natively

## Deployment Status

### ✅ All Healthy
```
Kong Pods:           1/1 Running (2/2 containers)
User-Service Pods:   2/2 Running (1/1 containers each)
Kong Plugins:        7 deployed
Ingress Resources:   2 (public + protected)
```

### ✅ Verified Functionality
- Health endpoint: ✅ Working
- Login endpoint: ✅ JWT generation working
- Protected /users: ✅ JWT validation working (app-level)
- CORS headers: ✅ Present in responses
- Kong headers: ✅ X-Kong-Gateway, X-Powered-By, X-Request-ID
- Rate limiting: ✅ Configured (local policy, per-pod counters)
- IP whitelisting: ✅ Localhost allowed

## Key Learnings

### ❌ Don't Mix Configuration Modes
```yaml
# WRONG - Cannot use both:
env:
  declarative_config: /kong-config/kong.yaml  # Declarative mode
# AND
KongPlugin CRDs + Ingress resources          # Ingress Controller mode
```

### ✅ Choose ONE Configuration Method
**Option 1: Declarative DB-less** (not recommended for dynamic environments)
- Static YAML file mounted as ConfigMap
- No Ingress Controller
- Manual updates require pod restart

**Option 2: Ingress Controller** (RECOMMENDED - what we're using)
- Dynamic configuration via Kubernetes CRDs
- KongPlugin, KongConsumer resources
- Ingress annotations
- Real-time updates without restarts

### ✅ Application JWT vs Kong JWT
- If your application already generates/validates JWT tokens
- Don't force Kong JWT plugin on top
- Use Kong for other security layers (rate limiting, IP whitelisting, CORS)
- Let your app handle authentication its own way

## Testing

### Quick Test
```powershell
# Health check
Invoke-RestMethod http://localhost/health

# Login
$login = Invoke-RestMethod -Uri http://localhost/login `
  -Method POST `
  -ContentType "application/json" `
  -Body '{"username":"admin","password":"admin123"}'

# Protected endpoint
$headers = @{ Authorization = "Bearer $($login.token)" }
Invoke-RestMethod -Uri http://localhost/users -Headers $headers
```

### Comprehensive Test Suite
```powershell
# Run full test suite
powershell -File .\scripts\test-kong-final.ps1
```

## Files Modified
1. [helm/kong/values.yaml](helm/kong/values.yaml) - Removed `declarative_config`
2. [kong/kong-plugins-safe.yaml](kong/kong-plugins-safe.yaml) - Safe plugins (CORS, rate limiting, etc.)
3. [kong/kong-plugins-transformers.yaml](kong/kong-plugins-transformers.yaml) - Transformer plugins
4. [kong/kong-jwt.yaml](kong/kong-jwt.yaml) - JWT plugin (configured but not applied to routes)
5. [kong/user-service-ingress-simple.yaml](kong/user-service-ingress-simple.yaml) - Ingress with plugin annotations
6. [scripts/test-kong-final.ps1](scripts/test-kong-final.ps1) - Comprehensive test suite

## Deployment Commands (Corrected)

```powershell
# 1. Deploy user-service
helm upgrade --install user-service ./helm/user-service -n api-platform --wait

# 2. Deploy Kong (corrected values.yaml)
helm upgrade --install kong kong/kong -n api-platform -f helm/kong/values.yaml --wait

# 3. Apply Kong plugins
kubectl apply -f kong/kong-plugins-safe.yaml
kubectl apply -f kong/kong-plugins-transformers.yaml
kubectl apply -f kong/kong-jwt.yaml

# 4. Apply Ingress resources
kubectl apply -f kong/user-service-ingress-simple.yaml

# 5. Verify
kubectl get pods -n api-platform
kubectl get kongplugins -n api-platform
kubectl get ingress -n api-platform
```

## Troubleshooting

### If Kong Pods Show 0/2 Running
```powershell
# Check logs
kubectl logs <pod-name> -n api-platform -c proxy --tail=50
kubectl logs <pod-name> -n api-platform -c ingress-controller --tail=50

# Look for "HTTP status 400" errors on /config endpoint
# This indicates declarative config conflict
```

### If Health Checks Fail
```powershell
# Verify no declarative ConfigMap exists
kubectl get configmaps -n api-platform

# Delete if found
kubectl delete configmap kong-declarative-config -n api-platform

# Force pod restart
kubectl delete pod <pod-name> -n api-platform
```

### If Plugins Not Working
```powershell
# Check plugin status
kubectl get kongplugins -n api-platform

# Check ingress annotations
kubectl describe ingress user-service-public -n api-platform

# Verify pod logs for plugin errors
kubectl logs <kong-pod> -n api-platform -c proxy --tail=100
```

---

**Issue Resolved**: Kong Gateway now runs in pure Ingress Controller mode with 7 active plugins and full functionality. ✅
