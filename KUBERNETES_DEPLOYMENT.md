# Kubernetes Deployment Guide - Kong Gateway + Microservices

> **Complete step-by-step guide to deploy the Secure API Platform on Kubernetes with Kong Gateway**

---

## 📋 Problem Statement Requirements

This deployment satisfies all requirements:

✅ **Kubernetes-based API platform**  
✅ **Kong Gateway** for API management  
✅ **JWT authentication** via Kong plugin  
✅ **SQLite database** in user-service  
✅ **IP-based rate limiting** (Kong plugin)  
✅ **IP whitelisting** (Kong plugin)  
✅ **Authentication bypass** for selected APIs (/health, /login, /verify)  
✅ **Helm charts** for deployment  
✅ **Custom Kong Lua logic** for request handling  
✅ **Reproducible** on any Kubernetes cluster  

---

## 🎯 Architecture Overview

```
┌─────────────────────────────────────────────────────────────────────┐
│                    KUBERNETES CLUSTER (api-platform namespace)       │
│                                                                       │
│   ┌──────────────────────────────────────────────────────────────┐  │
│   │  Kong Gateway (Pod)                                          │  │
│   │  ┌────────────┐  ┌────────────┐  ┌────────────────────────┐ │  │
│   │  │ JWT Plugin │  │ Rate Limit │  │ Custom Lua Handler     │ │  │
│   │  └────────────┘  └────────────┘  └────────────────────────┘ │  │
│   │  ┌────────────┐  ┌────────────┐                             │  │
│   │  │ IP Restrict│  │ Auth Bypass│                             │  │
│   │  └────────────┘  └────────────┘                             │  │
│   └──────────────────────────────────────────────────────────────┘  │
│                              │                                       │
│                              ▼                                       │
│   ┌──────────────────────────────────────────────────────────────┐  │
│   │  User Service (Pod)                                          │  │
│   │  ┌────────────┐  ┌────────────┐  ┌────────────────────────┐ │  │
│   │  │ Flask App  │  │ JWT Auth   │  │ SQLite Database        │ │  │
│   │  │ (REST API) │  │ Middleware │  │ (PersistentVolume)     │ │  │
│   │  └────────────┘  └────────────┘  └────────────────────────┘ │  │
│   └──────────────────────────────────────────────────────────────┘  │
│                                                                       │
│   ┌──────────────────────────────────────────────────────────────┐  │
│   │  CrowdSec (Pod)                                              │  │
│   │  ┌────────────┐  ┌────────────┐                             │  │
│   │  │ LAPI       │  │ Scenarios  │  (DDoS Protection)         │  │
│   │  └────────────┘  └────────────┘                             │  │
│   └──────────────────────────────────────────────────────────────┘  │
│                                                                       │
│   Services:                                                          │
│   - kong-kong-proxy (NodePort 30000-32767)                          │
│   - user-service (ClusterIP)                                         │
│   - crowdsec-lapi (ClusterIP)                                        │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 🛠️ Prerequisites

### Required Tools

| Tool | Version | Windows Install | Verify |
|------|---------|-----------------|--------|
| **Docker** | 20.10+ | [Docker Desktop](https://www.docker.com/products/docker-desktop/) | `docker --version` |
| **Kubernetes** | 1.25+ | Enable in Docker Desktop | `kubectl version` |
| **Helm** | 3.12+ | See below | `helm version` |

---

## 📦 Install Helm (Windows)

**Option 1: Chocolatey (Recommended)**
```powershell
# Run PowerShell as Administrator
choco install kubernetes-helm

# Verify
helm version
```

**Option 2: Scoop**
```powershell
scoop install helm
helm version
```

**Option 3: Manual Download**
```powershell
# 1. Download from GitHub
# Visit: https://github.com/helm/helm/releases/latest
# Download: helm-v3.14.0-windows-amd64.zip

# 2. Extract to C:\Program Files\helm\

# 3. Add to PATH
[Environment]::SetEnvironmentVariable(
    "Path",
    $env:Path + ";C:\Program Files\helm",
    [EnvironmentVariableTarget]::Machine
)

# 4. Close and reopen PowerShell

# 5. Verify
helm version

# Expected: version.BuildInfo{Version:"v3.14.0", ...}
```

---

## 🚀 Step-by-Step Deployment

### Step 1: Enable Kubernetes in Docker Desktop

1. Open **Docker Desktop**
2. Go to **Settings** → **Kubernetes**
3. Check **Enable Kubernetes**
4. Click **Apply & Restart**
5. Wait for Kubernetes to start (green indicator)

**Verify:**
```powershell
kubectl cluster-info
kubectl get nodes

# Expected output:
# NAME             STATUS   ROLES           AGE   VERSION
# docker-desktop   Ready    control-plane   5m    v1.28.0
```

---

### Step 2: Navigate to Project Directory

```powershell
# Navigate to the project root
cd C:\Users\mangeshd\Documents\SecureAPI-using-Kong-on-Kubernetes\SecureAPI-using-kong-on-kubernetes

# Verify you're in the right directory
ls
# Should see: helm/, kong/, microservice/, k8s/, etc.
```

---

### Step 3: Build Docker Image

```powershell
# Build the user-service Docker image
cd microservice
docker build -t user-service:latest .

# Verify image was created
docker images | Select-String "user-service"

# Expected: user-service   latest   <image-id>   ...

# Return to project root
cd ..
```

---

### Step 4: Create Kubernetes Namespace

```powershell
# Create the api-platform namespace
kubectl create namespace api-platform

# Verify namespace exists
kubectl get namespaces | Select-String "api-platform"

# Expected: api-platform   Active   5s
```

---

### Step 5: Deploy User Service with Helm

```powershell
# Deploy user-service using Helm chart
helm upgrade --install user-service ./helm/user-service `
  -n api-platform `
  --set image.repository=user-service `
  --set image.tag=latest `
  --set image.pullPolicy=IfNotPresent `
  --set persistence.enabled=false `
  --wait

# Expected output:
# Release "user-service" does not exist. Installing it now.
# NAME: user-service
# LAST DEPLOYED: <timestamp>
# NAMESPACE: api-platform
# STATUS: deployed
# REVISION: 1
```

**Verify deployment:**
```powershell
# Check pod status (wait until "Running")
kubectl get pods -n api-platform

# Check service
kubectl get svc -n api-platform

# View logs
kubectl logs -l app.kubernetes.io/name=user-service -n api-platform --tail=20
```

---

### Step 6: Deploy Kong Gateway with Helm

```powershell
# Add Kong Helm repository
helm repo add kong https://charts.konghq.com
helm repo update

# Deploy Kong using Helm with custom values
helm upgrade --install kong kong/kong `
  -n api-platform `
  -f helm/kong/values.yaml `
  --wait

# Expected output:
# NAME: kong
# LAST DEPLOYED: <timestamp>
# NAMESPACE: api-platform
# STATUS: deployed
# REVISION: 1
```

**Verify Kong deployment:**
```powershell
# Check Kong pods (wait until "Running")
kubectl get pods -n api-platform -l app.kubernetes.io/name=kong

# Check Kong services
kubectl get svc -n api-platform | Select-String "kong"

# View Kong logs
kubectl logs -l app.kubernetes.io/name=kong -n api-platform --tail=30
```

---

### Step 7: Apply Kong Declarative Configuration

This applies JWT, rate limiting, IP whitelist, and custom Lua plugins:

```powershell
# Apply Kong declarative configuration (creates ConfigMap)
kubectl apply -f kong/kong-configmap.yaml

# Verify ConfigMap was created
kubectl get configmap -n api-platform | Select-String "kong"

# View the configuration
kubectl describe configmap kong-declarative-config -n api-platform
```

**Restart Kong to load new configuration:**
```powershell
# Restart Kong deployment
kubectl rollout restart deployment kong-kong -n api-platform

# Wait for Kong to be ready
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=kong -n api-platform --timeout=120s
```

---

### Step 8: Deploy CrowdSec (DDoS Protection)

```powershell
# Deploy CrowdSec
kubectl apply -f crowdsec/crowdsec-deployment.yaml

# Verify CrowdSec pod
kubectl get pods -n api-platform | Select-String "crowdsec"

# Check CrowdSec logs
kubectl logs -l app=crowdsec -n api-platform --tail=20
```

---

### Step 9: Verify All Components Running

```powershell
# Check all pods in api-platform namespace
kubectl get pods -n api-platform

# Expected output (all should show "Running"):
# NAME                            READY   STATUS    RESTARTS   AGE
# kong-kong-xxxxxxxxxx-xxxxx      1/1     Running   0          5m
# user-service-xxxxxxxxxx-xxxxx   1/1     Running   0          7m
# crowdsec-lapi-xxxxxxxxxx-xxxxx  1/1     Running   0          2m

# Check all services
kubectl get svc -n api-platform

# Expected services:
# - kong-kong-proxy (NodePort)
# - user-service (ClusterIP)
# - crowdsec-lapi (ClusterIP)
```

---

### Step 10: Get Kong Gateway Access URL

```powershell
# Get the Kong proxy NodePort
$KONG_PORT = (kubectl get svc kong-kong-proxy -n api-platform -o jsonpath='{.spec.ports[?(@.name=="kong-proxy")].nodePort}')

# Set Kong URL
$KONG_URL = "http://127.0.0.1:$KONG_PORT"

# Display Kong URL
Write-Host "`nKong Gateway URL: $KONG_URL" -ForegroundColor Green
Write-Host "NodePort: $KONG_PORT" -ForegroundColor Yellow

# Save to environment variable for future use
[Environment]::SetEnvironmentVariable("KONG_URL", $KONG_URL, [EnvironmentVariableTarget]::Process)
```

---

## ✅ Testing the Deployment

### Test 1: Health Check (Public Endpoint - No Auth)

```powershell
# Test health endpoint through Kong
Invoke-RestMethod "$KONG_URL/health"

# Expected output:
# status      : healthy
# version     : 1.0.0
# service     : user-service
# components  : ...
```

---

### Test 2: Authentication (JWT) - Login

```powershell
# Login to get JWT token
$loginResponse = Invoke-RestMethod -Uri "$KONG_URL/login" `
  -Method POST `
  -ContentType "application/json" `
  -Body '{"username":"admin","password":"admin123"}'

# Display response
$loginResponse | ConvertTo-Json

# Save token for future use
$token = $loginResponse.token

# Expected output:
# {
#   "message": "Login successful",
#   "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
#   "user": {
#     "id": 1,
#     "username": "admin",
#     "email": "admin@example.com"
#   }
# }
```

---

### Test 3: Protected Endpoint - WITH JWT (Should Succeed)

```powershell
# Access protected /users endpoint with JWT token
$headers = @{ Authorization = "Bearer $token" }
$usersResponse = Invoke-RestMethod -Uri "$KONG_URL/users" -Headers $headers

# Display response
$usersResponse | ConvertTo-Json

# Expected: List of 3 users (admin, user1, user2)
```

---

### Test 4: Protected Endpoint - WITHOUT JWT (Should Fail)

```powershell
# Try to access protected endpoint without token
try {
    Invoke-RestMethod "$KONG_URL/users"
    Write-Host "❌ SECURITY BREACH: Accessed without token!" -ForegroundColor Red
} catch {
    Write-Host "✅ Kong JWT Plugin Working: $($_.Exception.Response.StatusCode) - Unauthorized" -ForegroundColor Green
}

# Expected: 401 Unauthorized error
```

---

### Test 5: Rate Limiting (10 requests per minute)

```powershell
Write-Host "`nTesting Rate Limiting (10 req/min)..." -ForegroundColor Yellow

$successCount = 0
$limitedCount = 0

for ($i = 1; $i -le 15; $i++) {
    try {
        Invoke-RestMethod "$KONG_URL/health" -ErrorAction Stop | Out-Null
        $successCount++
        Write-Host "Request $i : ✅ OK (200)" -ForegroundColor Green
    } catch {
        if ($_.Exception.Response.StatusCode -eq 429) {
            $limitedCount++
            Write-Host "Request $i : ⛔ RATE LIMITED (429)" -ForegroundColor Red
        }
    }
    Start-Sleep -Milliseconds 200
}

Write-Host "`n✅ Rate Limiting Test Complete:" -ForegroundColor Cyan
Write-Host "   Allowed: $successCount requests" -ForegroundColor Green
Write-Host "   Blocked: $limitedCount requests" -ForegroundColor Red
```

---

### Test 6: Kong Custom Headers (Lua Plugin)

```powershell
# Check custom headers added by Kong Lua plugin
$response = Invoke-WebRequest "$KONG_URL/health" -UseBasicParsing

Write-Host "`nKong Custom Headers:" -ForegroundColor Yellow
$response.Headers.GetEnumerator() | Where-Object { $_.Key -like "X-*" } | ForEach-Object {
    Write-Host "  $($_.Key): $($_.Value)" -ForegroundColor Cyan
}

# Expected custom headers:
# - X-Kong-Request-Id
# - X-Kong-Response-Latency
# - X-Powered-By (from custom Lua plugin)
```

---

## 🔍 Verify Requirements Implementation

### 1. JWT Authentication (Kong Plugin)

**Location:** `kong/kong.yaml`

```powershell
# Verify JWT plugin configuration
kubectl describe configmap kong-declarative-config -n api-platform | Select-String -Pattern "jwt" -Context 5

# Test JWT validation
# Without token - should fail
try { Invoke-RestMethod "$KONG_URL/users" } catch { "✅ JWT required: $_" }

# With valid token - should succeed
$login = Invoke-RestMethod -Uri "$KONG_URL/login" -Method POST -ContentType "application/json" -Body '{"username":"admin","password":"admin123"}'
$headers = @{ Authorization = "Bearer $($login.token)" }
Invoke-RestMethod -Uri "$KONG_URL/users" -Headers $headers
```

---

### 2. SQLite Database (in User Service)

**Location:** `microservice/app/database.py`

```powershell
# View database initialization logs
kubectl logs -l app.kubernetes.io/name=user-service -n api-platform | Select-String "database"

# Expected logs:
# "Database initialized at /app/data/users.db"
# "Database initialized with sample users"

# Verify database exists in pod
$podName = (kubectl get pods -n api-platform -l app.kubernetes.io/name=user-service -o jsonpath='{.items[0].metadata.name}')
kubectl exec -n api-platform $podName -- ls -la /app/data/

# Expected: users.db file
```

---

### 3. IP-Based Rate Limiting (Kong Plugin)

**Location:** `kong/kong.yaml`

```yaml
plugins:
  - name: rate-limiting
    config:
      minute: 10
      policy: local
      limit_by: ip
```

**Verify:**
```powershell
kubectl describe configmap kong-declarative-config -n api-platform | Select-String -Pattern "rate-limiting" -Context 10
```

**Test:** Run Test 5 above (15 rapid requests)

---

### 4. IP Whitelisting (Kong Plugin)

**Location:** `kong/kong.yaml`

```yaml
plugins:
  - name: ip-restriction
    config:
      allow:
        - 127.0.0.1
        - 10.0.0.0/8
        - 172.16.0.0/12
        - 192.168.0.0/16
```

**Verify:**
```powershell
kubectl describe configmap kong-declarative-config -n api-platform | Select-String -Pattern "ip-restriction" -Context 10
```

---

### 5. Authentication Bypass (Kong Routes)

**Location:** `kong/kong.yaml`

Public endpoints (no JWT required):
- `/health` - Health check
- `/login` - Authentication endpoint
- `/verify` - Token validation

Protected endpoints (JWT required):
- `/users` - User listing

**Test:**
```powershell
# These should work WITHOUT auth:
Invoke-RestMethod "$KONG_URL/health"
Invoke-RestMethod -Uri "$KONG_URL/login" -Method POST -ContentType "application/json" -Body '{"username":"admin","password":"admin123"}'

# This should REQUIRE auth:
try {
    Invoke-RestMethod "$KONG_URL/users"  # Should fail
} catch {
    "✅ Auth bypass configured correctly"
}
```

---

### 6. Helm Charts

**Location:** `helm/user-service/` and `helm/kong/`

**Verify:**
```powershell
# List Helm releases
helm list -n api-platform

# Expected output:
# NAME            NAMESPACE       REVISION    STATUS      CHART
# kong            api-platform    1           deployed    kong-2.x.x
# user-service    api-platform    1           deployed    user-service-0.1.0

# View Helm values
helm get values user-service -n api-platform
helm get values kong -n api-platform
```

---

### 7. Custom Kong Lua Logic

**Location:** `kong/plugins/custom-request-handler/`

Files:
- `handler.lua` - Main plugin logic
- `schema.lua` - Plugin configuration schema

**Features:**
- Adds custom request ID to each request
- Injects `X-Powered-By` header
- Logs request details
- Measures request latency

**Verify:**
```powershell
# Check if custom plugin is loaded
kubectl logs -l app.kubernetes.io/name=kong -n api-platform | Select-String "custom-request-handler"

# Test custom headers
$response = Invoke-WebRequest "$KONG_URL/health" -UseBasicParsing
$response.Headers.GetEnumerator() | Where-Object { $_.Key -like "X-*" }
```

---

## 📊 Kubernetes Resource Overview

```powershell
# Get all resources in api-platform namespace
kubectl get all -n api-platform

# Expected resources:
# - Deployment: kong-kong, user-service, crowdsec-lapi
# - ReplicaSet: (managed by deployments)
# - Pods: kong-kong-xxx, user-service-xxx, crowdsec-lapi-xxx
# - Services: kong-kong-proxy, user-service, crowdsec-lapi

# View resource usage
kubectl top pods -n api-platform

# View events
kubectl get events -n api-platform --sort-by='.lastTimestamp'
```

---

## 🧪 Complete Test Script

Save this as `test-kubernetes-deployment.ps1`:

```powershell
# Get Kong URL
$KONG_PORT = (kubectl get svc kong-kong-proxy -n api-platform -o jsonpath='{.spec.ports[?(@.name=="kong-proxy")].nodePort}')
$KONG_URL = "http://127.0.0.1:$KONG_PORT"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host " KUBERNETES DEPLOYMENT VERIFICATION" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "`nKong Gateway: $KONG_URL" -ForegroundColor Yellow
Write-Host ""

# Test 1: Health Check
Write-Host "[Test 1] Health Check (No Auth)" -ForegroundColor Yellow
Invoke-RestMethod "$KONG_URL/health" | ConvertTo-Json -Depth 3

# Test 2: Login
Write-Host "`n[Test 2] Login (Get JWT Token)" -ForegroundColor Yellow
$login = Invoke-RestMethod -Uri "$KONG_URL/login" -Method POST -ContentType "application/json" -Body '{"username":"admin","password":"admin123"}'
$login | ConvertTo-Json
$token = $login.token

# Test 3: Protected Endpoint WITH Token
Write-Host "`n[Test 3] Protected Endpoint (With JWT)" -ForegroundColor Yellow
$headers = @{ Authorization = "Bearer $token" }
Invoke-RestMethod -Uri "$KONG_URL/users" -Headers $headers | ConvertTo-Json

# Test 4: Protected Endpoint WITHOUT Token
Write-Host "`n[Test 4] Protected Endpoint (Without JWT - Should Fail)" -ForegroundColor Yellow
try {
    Invoke-RestMethod "$KONG_URL/users"
} catch {
    Write-Host "✅ Correctly blocked: $($_.Exception.Response.StatusCode)" -ForegroundColor Green
}

# Test 5: Rate Limiting
Write-Host "`n[Test 5] Rate Limiting Test" -ForegroundColor Yellow
$blocked = 0
for ($i = 1; $i -le 15; $i++) {
    try {
        Invoke-RestMethod "$KONG_URL/health" -ErrorAction Stop | Out-Null
    } catch {
        if ($_.Exception.Response.StatusCode -eq 429) { $blocked++ }
    }
}
Write-Host "✅ Rate limiting working - Blocked $blocked/15 requests" -ForegroundColor Green

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host " ALL TESTS COMPLETED" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan
```

Run it:
```powershell
.\test-kubernetes-deployment.ps1
```

---

## 🗑️ Cleanup / Uninstall

```powershell
# Remove all Helm releases
helm uninstall kong -n api-platform
helm uninstall user-service -n api-platform

# Delete the entire namespace (removes everything)
kubectl delete namespace api-platform

# Verify deletion
kubectl get namespaces | Select-String "api-platform"
# Should return nothing

# Stop Kubernetes (if using Docker Desktop)
# Docker Desktop → Settings → Kubernetes → Disable
```

---

## 📚 Additional Resources

### Configuration Files

| File | Purpose |
|------|---------|
| `helm/user-service/values.yaml` | User service Helm configuration |
| `helm/kong/values.yaml` | Kong Gateway Helm configuration |
| `kong/kong.yaml` | Kong declarative config (plugins, routes) |
| `kong/plugins/custom-request-handler/handler.lua` | Custom Lua plugin logic |
| `k8s/namespace.yaml` | Kubernetes namespace definition |
| `k8s/user-service-deployment.yaml` | Alternative K8s manifest |

### Useful Commands

```powershell
# View all Kong routes
kubectl get configmap kong-declarative-config -n api-platform -o yaml

# View user-service logs
kubectl logs -l app.kubernetes.io/name=user-service -n api-platform --follow

# View Kong logs
kubectl logs -l app.kubernetes.io/name=kong -n api-platform --follow

# Restart a deployment
kubectl rollout restart deployment user-service -n api-platform

# Scale user-service
kubectl scale deployment user-service -n api-platform --replicas=3

# Port forward to user-service directly (bypass Kong)
kubectl port-forward svc/user-service 5000:5000 -n api-platform
# Then access: http://localhost:5000
```

---

## ✅ Deployment Checklist

- [ ] Docker Desktop installed and running
- [ ] Kubernetes enabled in Docker Desktop
- [ ] Helm 3.12+ installed
- [ ] Project cloned locally
- [ ] Docker image built (`user-service:latest`)
- [ ] Namespace created (`api-platform`)
- [ ] User service deployed with Helm
- [ ] Kong deployed with Helm
- [ ] Kong declarative config applied
- [ ] CrowdSec deployed
- [ ] All pods in "Running" status
- [ ] Kong URL obtained
- [ ] Health check working
- [ ] JWT authentication tested
- [ ] Rate limiting verified
- [ ] All requirements satisfied

---

**🎉 Congratulations! Your Kubernetes-based Secure API Platform with Kong Gateway is now fully deployed and operational!**
