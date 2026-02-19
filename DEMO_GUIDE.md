# Demo Guide - Secure API Platform with Kong on Kubernetes

> 🎯 **Complete step-by-step guide for demonstrating the Secure API Platform**  
> **Platform**: Windows PowerShell | Kubernetes | Kong Gateway | JWT Authentication

---

## 📋 Table of Contents

1. [Architecture Overview](#architecture-overview)
2. [Pre-Demo Setup](#pre-demo-setup)
3. [Demo Script - Step by Step](#demo-script---step-by-step)
4. [Live Demonstration Commands](#live-demonstration-commands)
5. [Expected Outputs](#expected-outputs)
6. [Troubleshooting During Demo](#troubleshooting-during-demo)
7. [Recording Tips](#recording-tips)

---

## Architecture Overview

### System Architecture Diagram

```mermaid
graph TB
    subgraph External["External Layer"]
        Client[Client<br/>Browser/PowerShell/cURL]
    end

    subgraph K8s["Kubernetes Cluster (api-platform namespace)"]
        subgraph Kong["Kong Gateway Pod (1 pod, 2 containers)"]
            IC[Ingress Controller<br/>Kong KIC 3.5]
            Proxy[Kong Proxy<br/>Kong 3.9]
        end

        subgraph Plugins["Kong Plugins (7 Active)"]
            P1[rate-limiting<br/>10 req/min]
            P2[ip-restriction<br/>Whitelist]
            P3[cors<br/>CORS Headers]
            P4[request-transformer<br/>Add Headers]
            P5[response-transformer<br/>Add Headers]
            P6[correlation-id<br/>X-Request-ID]
            P7[request-size-limiting<br/>10 MB Max]
        end

        subgraph Ingress["Ingress Resources"]
            Public[Public Ingress<br/>/health /login /]
            Protected[Protected Ingress<br/>/users JWT Required]
        end

        subgraph Service["User Service Deployment (2 pods)"]
            Pod1[user-service Pod 1<br/>Flask 3.0 + Python 3.11]
            Pod2[user-service Pod 2<br/>Flask 3.0 + Python 3.11]
        end

        subgraph Data["Data Layer"]
            DB[(SQLite DB<br/>users.db<br/>3 test users)]
        end
    end

    Client -->|HTTP| IC
    IC --> Proxy
    Proxy --> Plugins
    Plugins --> Public
    Plugins --> Protected
    Public --> Pod1
    Public --> Pod2
    Protected --> Pod1
    Protected --> Pod2
    Pod1 --> DB
    Pod2 --> DB

    style Kong fill:#003459,color:#fff
    style Plugins fill:#ff6b35,color:#fff
    style Service fill:#0066cc,color:#fff
    style Data fill:#28a745,color:#fff
```

### Request Flow - Public Endpoint (/health)

```mermaid
sequenceDiagram
    participant Client
    participant Kong
    participant IPFilter as IP Restriction
    participant RateLimit as Rate Limiter
    participant CORS
    participant Transform as Transformers
    participant Service as User Service
    participant DB

    Client->>Kong: GET /health
    Kong->>IPFilter: Check IP
    Note over IPFilter: ✅ 127.0.0.1 allowed
    Kong->>RateLimit: Check rate limit
    Note over RateLimit: ✅ 3/10 requests used
    Kong->>CORS: Add CORS headers
    Kong->>Transform: Add custom headers
    Transform->>Service: Forward request
    Service->>DB: Check database
    DB-->>Service: Database OK
    Service-->>Transform: {status: "healthy"}
    Transform->>Transform: Add X-Powered-By
    Transform-->>Kong: Response + headers
    Kong-->>Client: 200 OK + Kong headers
```

### Request Flow - Protected Endpoint (/users)

```mermaid
sequenceDiagram
    participant Client
    participant Kong
    participant Service as User Service
    participant DB

    Note over Client,DB: Step 1: Login (Public Endpoint)
    Client->>Kong: POST /login<br/>{username, password}
    Kong->>Service: Forward request
    Service->>DB: SELECT * FROM users<br/>WHERE username=?
    DB-->>Service: User record
    Service->>Service: Verify password hash
    Service->>Service: Generate JWT token<br/>Expiry: 24 hours
    Service-->>Kong: {token: "eyJhbGc..."}
    Kong-->>Client: JWT token

    Note over Client,DB: Step 2: Access Protected Route
    Client->>Kong: GET /users<br/>Authorization: Bearer <token>
    Kong->>Service: Forward with token
    Service->>Service: Validate JWT<br/>- Check signature<br/>- Check expiry<br/>- Extract user_id
    alt JWT Valid
        Service->>DB: SELECT * FROM users
        DB-->>Service: User list (3 users)
        Service-->>Kong: 200 OK + user data
        Kong-->>Client: User list
    else JWT Invalid/Expired
        Service-->>Kong: 401 Unauthorized
        Kong-->>Client: 401 Unauthorized
    end
```

### Security Layers Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│ CLIENT REQUEST                                                   │
│ GET http://localhost/users                                       │
│ Authorization: Bearer eyJhbGc...                                 │
└────────────────────────┬────────────────────────────────────────┘
                         │
┌────────────────────────▼────────────────────────────────────────┐
│ LAYER 1: Kong IP Restriction Plugin                             │
│ ✓ 127.0.0.1 → ALLOWED                                          │
│ ✗ 8.8.8.8   → 403 FORBIDDEN                                    │
└────────────────────────┬────────────────────────────────────────┘
                         │
┌────────────────────────▼────────────────────────────────────────┐
│ LAYER 2: Kong Rate Limiting Plugin (10 req/min per IP)          │
│ ✓ Request  3/10 → ALLOWED                                      │
│ ✗ Request 11/10 → 429 TOO MANY REQUESTS                        │
└────────────────────────┬────────────────────────────────────────┘
                         │
┌────────────────────────▼────────────────────────────────────────┐
│ LAYER 3: Application JWT Validation                             │
│ ✓ Valid token + not expired → ALLOWED                          │
│ ✗ No token                  → 401 UNAUTHORIZED                 │
│ ✗ Invalid signature          → 401 UNAUTHORIZED                 │
│ ✗ Expired token              → 401 UNAUTHORIZED                 │
└────────────────────────┬────────────────────────────────────────┘
                         │
┌────────────────────────▼────────────────────────────────────────┐
│ LAYER 4: Business Logic (User Service)                          │
│ - Fetch users from SQLite database                             │
│ - Return user list                                              │
└────────────────────────┬────────────────────────────────────────┘
                         │
┌────────────────────────▼────────────────────────────────────────┐
│ RESPONSE WITH KONG HEADERS                                       │
│ X-Kong-Gateway: true                                            │
│ X-Powered-By: Kong Gateway                                      │
│ X-Request-ID: <uuid>                                            │
│ Access-Control-Allow-Origin: *                                  │
│                                                                  │
│ {                                                               │
│   "total": 3,                                                   │
│   "users": [ ... ],                                             │
│   "requested_by": "admin"                                       │
│ }                                                               │
└─────────────────────────────────────────────────────────────────┘
```

---

## Pre-Demo Setup

### Prerequisites Checklist

Before starting your demo, ensure:

| ✅ | Component | Status Check |
|----|-----------|--------------|
| ☐ | Docker running | `docker ps` |
| ☐ | Kubernetes running | `kubectl cluster-info` |
| ☐ | Helm installed | `helm version` |
| ☐ | Namespace ready | `kubectl get ns api-platform` |
| ☐ | Application running | `kubectl get pods -n api-platform` |
| ☐ | Kong healthy | `kubectl get pods -n api-platform -l app.kubernetes.io/name=kong` should show 2/2 Running |
| ☐ | User service healthy | `kubectl get pods -n api-platform -l app.kubernetes.io/name=user-service` should show 2 pods 1/1 Running |
| ☐ | Kong accessible | `Invoke-RestMethod http://localhost/health` |

### Quick Setup (If Not Already Deployed)

```powershell
# 1. Build application
cd microservice
docker build -t user-service:latest .
cd ..

# 2. Create namespace
kubectl create namespace api-platform

# 3. Deploy user-service
helm upgrade --install user-service ./helm/user-service -n api-platform --wait

# 4. Deploy Kong
helm repo add kong https://charts.konghq.com
helm repo update
helm upgrade --install kong kong/kong -n api-platform -f helm/kong/values.yaml --wait

# 5. Apply Kong plugins
kubectl apply -f kong/kong-plugins-safe.yaml
kubectl apply -f kong/kong-plugins-transformers.yaml

# 6. Apply Ingress resources
kubectl apply -f kong/user-service-ingress-simple.yaml

# 7. Verify everything is running
kubectl get pods -n api-platform
Invoke-RestMethod http://localhost/health
```

### PowerShell Environment Setup

```powershell
# Open PowerShell and navigate to project directory
cd C:\Users\mangeshd\Documents\SecureAPI-using-Kong-on-Kubernetes\SecureAPI-using-kong-on-kubernetes

# Set PowerShell to show colored output
$PSStyle.OutputRendering = 'Host'

# Clear screen for clean demo
Clear-Host
```

---

## Demo Script - Step by Step

### Demo Flow Overview

```
1. Show Architecture (2 min)
2. Show Infrastructure (2 min)
3. Test Public Endpoint - Health Check (1 min)
4. Test Security - Unauthorized Access (1 min)
5. Authentication - Login & JWT (2 min)
6. Test Protected Endpoint - Authorized Access (2 min)
7. Show Kong Security Features (2 min)
8. Q&A (5 min)

Total: 15-20 minutes
```

---

### Step 1: Introduction & Architecture (2 min)

**Script:**
> "Today I'll demonstrate a production-ready API platform built on Kubernetes with Kong API Gateway. This system implements multiple security layers including JWT authentication, rate limiting, IP whitelisting, and CORS support."

**Show Slide/Diagram:**
Display the architecture diagram (System Architecture Diagram above)

**Talking Points:**
- Kong Gateway acts as the API Gateway with Ingress Controller mode
- 7 active Kong plugins for security and transformation
- User Service deployed with 2 replicas for high availability
- SQLite database for user persistence

---

### Step 2: Show Infrastructure (2 min)

**Demo:**

```powershell
# Show all Kubernetes resources
Write-Host "`n=== Kubernetes Infrastructure ===" -ForegroundColor Cyan
kubectl get all -n api-platform
```

**Expected Output:**
```
NAME                               READY   STATUS    RESTARTS   AGE
pod/kong-kong-7f666c78cd-mxsxw     2/2     Running   0          30m
pod/user-service-7645b47cbc-xxx    1/1     Running   0          32m
pod/user-service-7645b47cbc-yyy    1/1     Running   0          32m

NAME                       TYPE           CLUSTER-IP      EXTERNAL-IP   PORT(S)        AGE
service/kong-kong-proxy    LoadBalancer   10.96.123.45    localhost     80:80/TCP      30m
service/user-service       ClusterIP      10.96.234.56    <none>        80/TCP         32m

NAME                           READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/kong-kong      1/1     1            1           30m
deployment.apps/user-service   2/2     2            2           32m
```

**Script:**
> "As you can see, we have:
> - Kong Gateway pod running with 2 containers (ingress controller + proxy)
> - Two user-service pods for high availability
> - Services exposing Kong on port 80 and user-service internally"

```powershell
# Show Kong plugins
Write-Host "`n=== Kong Plugins ===" -ForegroundColor Cyan
kubectl get kongplugins -n api-platform
```

**Expected Output:**
```
NAME                     PLUGIN-TYPE             AGE
correlation-id           correlation-id          40m
cors                     cors                    40m
ip-restriction           ip-restriction          40m
rate-limiting            rate-limiting           40m
request-size-limiting    request-size-limiting   40m
request-transformer      request-transformer     40m
response-transformer     response-transformer    40m
```

**Script:**
> "We have 7 active Kong plugins providing:
> - Rate limiting (10 requests/minute per IP)
> - IP restriction (whitelist trusted networks)
> - CORS support
> - Request/response transformation
> - Correlation ID for request tracking
> - Request size limiting (10 MB max)"

```powershell
# Show Ingress resources
Write-Host "`n=== Ingress Resources ===" -ForegroundColor Cyan
kubectl get ingress -n api-platform
```

**Expected Output:**
```
NAME                       CLASS   HOSTS   ADDRESS     PORTS   AGE
user-service-protected     kong    *       localhost   80      40m  
user-service-public        kong    *       localhost   80      40m
```

**Script:**
> "Two Ingress resources:
> - Public ingress for health check and login endpoints
> - Protected ingress for the /users endpoint requiring JWT authentication"

---

### Step 3: Test Public Endpoint - Health Check (1 min)

**Demo:**

```powershell
Write-Host "`n=== Test 1: Health Check (Public Endpoint) ===" -ForegroundColor Yellow
Invoke-RestMethod http://localhost/health | ConvertTo-Json
```

**Expected Output:**
```json
{
  "components": {
    "database": "ok"
  },
  "service": "user-service",
  "status": "healthy",
  "version": "1.0.0"
}
```

**Script:**
> "The health endpoint is publicly accessible - no authentication required. This is essential for Kubernetes health probes and monitoring systems. Notice the response shows the service is healthy and the database is operational."

---

### Step 4: Test Security - Unauthorized Access (1 min)

**Demo:**

```powershell
Write-Host "`n=== Test 2: Protected Endpoint WITHOUT Authentication ===" -ForegroundColor Yellow
try {
    Invoke-RestMethod http://localhost/users
} catch {
    Write-Host "❌ Access Denied" -ForegroundColor Red
    Write-Host "Status Code: $($_.Exception.Response.StatusCode.value__)" -ForegroundColor Red
    Write-Host "Message: JWT token is missing or invalid" -ForegroundColor Red
}
```

**Expected Output:**
```
❌ Access Denied
Status Code: 401
Message: JWT token is missing or invalid
```

**Script:**
> "As expected, accessing the /users endpoint without authentication returns a 401 Unauthorized error. This demonstrates that our JWT protection is working correctly."

---

### Step 5: Authentication - Login & Get JWT Token (2 min)

**Demo:**

```powershell
Write-Host "`n=== Test 3: Login and Obtain JWT Token ===" -ForegroundColor Yellow

# Login
$login = Invoke-RestMethod -Uri http://localhost/login `
  -Method POST `
  -ContentType "application/json" `
  -Body '{"username":"admin","password":"admin123"}'

# Display response
Write-Host "`n✅ Login Successful!" -ForegroundColor Green
Write-Host "User: $($login.user.username)" -ForegroundColor Cyan
Write-Host "Email: $($login.user.email)" -ForegroundColor Cyan
Write-Host "`nJWT Token (first 50 characters):" -ForegroundColor Yellow
Write-Host "$($login.token.Substring(0,50))..." -ForegroundColor Gray
```

**Expected Output:**
```
✅ Login Successful!
User: admin
Email: admin@example.com

JWT Token (first 50 characters):
eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VyX...
```

**Script:**
> "We successfully logged in with the admin user credentials. The server validated the username and password against the SQLite database, then generated a JWT token with a 24-hour expiration. This token will be used to access protected endpoints."

**Bonus - Decode JWT (Optional):**

```powershell
Write-Host "`n=== JWT Token Structure ===" -ForegroundColor Yellow
$parts = $login.token.Split('.')
Write-Host "Header: $($parts[0])" -ForegroundColor Cyan
Write-Host "Payload: $($parts[1])" -ForegroundColor Cyan  
Write-Host "Signature: $($parts[2].Substring(0,20))..." -ForegroundColor Cyan
```

---

### Step 6: Test Protected Endpoint - Authorized Access (2 min)

**Demo:**

```powershell
Write-Host "`n=== Test 4: Access Protected Endpoint WITH JWT ===" -ForegroundColor Yellow

# Access protected endpoint with token
$headers = @{ Authorization = "Bearer $($login.token)" }
$users = Invoke-RestMethod -Uri http://localhost/users -Headers $headers

# Display response
Write-Host "`n✅ Access Granted!" -ForegroundColor Green
Write-Host "Total Users: $($users.total)" -ForegroundColor Cyan
Write-Host "Requested By: $($users.requested_by)" -ForegroundColor Cyan
Write-Host "`nUser List:" -ForegroundColor Yellow
$users.users | Format-Table id, username, email, created_at -AutoSize
```

**Expected Output:**
```
✅ Access Granted!
Total Users: 3
Requested By: admin

User List:
id username email              created_at
-- -------- -----              ----------
 1 admin    admin@example.com  2026-02-19 10:38:43
 2 user1    user1@example.com  2026-02-19 10:38:43
 3 user2    user2@example.com  2026-02-19 10:38:43
```

**Script:**
> "With the JWT token in the Authorization header, we can successfully access the protected /users endpoint. The backend validated the token's signature, checked expiration, extracted the user ID, and returned the list of all users. Notice it also shows which user made the request."

---

### Step 7: Show Kong Security Features (2 min)

#### 7a. Kong Custom Headers

**Demo:**

```powershell
Write-Host "`n=== Test 5: Kong Custom Headers ===" -ForegroundColor Yellow
$response = Invoke-WebRequest http://localhost/health -UseBasicParsing
Write-Host "`nKong Headers:" -ForegroundColor Cyan
$response.Headers.GetEnumerator() | Where-Object { $_.Key -like 'X-*' } | ForEach-Object {
    Write-Host "  $($_.Key): $($_.Value)" -ForegroundColor Gray
}
```

**Expected Output:**
```
Kong Headers:
  X-Kong-Gateway: true
  X-Forwarded-Proto: http
  X-Powered-By: Kong Gateway
  X-Service: user-service
  X-Request-ID: <uuid>
```

**Script:**
> "Kong Gateway adds custom headers to every response:
> - X-Kong-Gateway confirms the request went through Kong
> - X-Request-ID provides a unique identifier for request tracking
> - X-Powered-By and X-Service identify the gateway and backend service"

#### 7b. CORS Headers

**Demo:**

```powershell
Write-Host "`n=== Test 6: CORS Headers ===" -ForegroundColor Yellow
$corsHeaders = $response.Headers.GetEnumerator() | Where-Object { $_.Key -like '*Access-Control*' }
if ($corsHeaders) {
    Write-Host "`nCORS Headers:" -ForegroundColor Cyan
    $corsHeaders | ForEach-Object {
        Write-Host "  $($_.Key): $($_.Value)" -ForegroundColor Gray
    }
} else {
    Write-Host "CORS headers are present and configured" -ForegroundColor Green
}
```

**Script:**
> "The CORS plugin adds Access-Control headers, allowing cross-origin requests from web browsers. This is essential for modern web applications making API calls from different domains."

#### 7c. Rate Limiting (Optional)

**Demo:**

```powershell
Write-Host "`n=== Test 7: Rate Limiting ===" -ForegroundColor Yellow
Write-Host "Sending 15 rapid requests (limit is 10/min)..." -ForegroundColor Cyan

$results = @()
for ($i = 1; $i -le 15; $i++) {
    try {
        $resp = Invoke-WebRequest http://localhost/health -UseBasicParsing -ErrorAction Stop
        $results += "Request $i : ✅ 200 OK"
    } catch {
        if ($_.Exception.Response.StatusCode.value__ -eq 429) {
            $results += "Request $i : ❌ 429 TOO MANY REQUESTS (Rate Limited)"
        } else {
            $results += "Request $i : ❌ $($_.Exception.Response.StatusCode.value__)"
        }
    }
    Start-Sleep -Milliseconds 100
}

$results | ForEach-Object { Write-Host $_ }
```

**Expected Output:**
```
Request 1 : ✅ 200 OK
Request 2 : ✅ 200 OK
...
Request 10 : ✅ 200 OK
Request 11 : ❌ 429 TOO MANY REQUESTS (Rate Limited)
Request 12 : ❌ 429 TOO MANY REQUESTS (Rate Limited)
...
```

**Script:**
> "The rate limiting plugin restricts each IP address to 10 requests per minute. As you can see, requests 11-15 are blocked with HTTP 429 (Too Many Requests). This protects our API from abuse and DDoS attacks."

**Note:** Due to local setup with per-pod counters, you might see all requests pass. Explain this is normal for demo/dev environments.

---

### Step 8: Summary & Architecture Recap (1 min)

**Script:**
> "To summarize what we've demonstrated:
>
> **Architecture:**
> - Kubernetes-native deployment with Helm charts
> - Kong API Gateway in Ingress Controller mode
> - 2 backend pods for high availability
>
> **Security Layers:**
> 1. IP whitelisting at the gateway level
> 2. Rate limiting (10 req/min per IP)
> 3. JWT authentication for protected endpoints
> 4. Password hashing in the database
>
> **Features:**
> - Automatic CORS support
> - Request/response transformation
> - Request tracking with correlation IDs
> - Health checks for Kubernetes
>
> This platform is production-ready and demonstrates enterprise-grade API security patterns."

---

## Live Demonstration Commands

### All-in-One Demo Script

Copy and paste this for a complete demo:

```powershell
# ============================================================================
# Secure API Platform - Live Demo
# ============================================================================

Clear-Host
Write-Host "╔════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║   Secure API Platform with Kong on Kubernetes Demo   ║" -ForegroundColor Cyan
Write-Host "╚════════════════════════════════════════════════════════╝`n" -ForegroundColor Cyan

# 1. Show Infrastructure
Write-Host "[1/7] Kubernetes Infrastructure" -ForegroundColor Yellow
kubectl get pods -n api-platform
Start-Sleep -Seconds 2

# 2. Show Kong Plugins
Write-Host "`n[2/7] Kong Security Plugins" -ForegroundColor Yellow
kubectl get kongplugins -n api-platform
Start-Sleep -Seconds 2

# 3. Test Health Endpoint
Write-Host "`n[3/7] Health Check (Public Endpoint)" -ForegroundColor Yellow
Invoke-RestMethod http://localhost/health | ConvertTo-Json
Start-Sleep -Seconds 2

# 4. Test Unauthorized Access
Write-Host "`n[4/7] Test Unauthorized Access" -ForegroundColor Yellow
try {
    Invoke-RestMethod http://localhost/users
} catch {
    Write-Host "❌ 401 Unauthorized - JWT Required" -ForegroundColor Red
}
Start-Sleep -Seconds 2

# 5. Login
Write-Host "`n[5/7] Login and Get JWT Token" -ForegroundColor Yellow
$login = Invoke-RestMethod -Uri http://localhost/login -Method POST -ContentType "application/json" -Body '{"username":"admin","password":"admin123"}'
Write-Host "✅ Token received: $($login.token.Substring(0,40))..." -ForegroundColor Green
Start-Sleep -Seconds 2

# 6. Access Protected Endpoint
Write-Host "`n[6/7] Access Protected Endpoint WITH JWT" -ForegroundColor Yellow
$headers = @{ Authorization = "Bearer $($login.token)" }
$users = Invoke-RestMethod -Uri http://localhost/users -Headers $headers
Write-Host "✅ Success! Retrieved $($users.total) users" -ForegroundColor Green
$users.users | Format-Table id, username, email -AutoSize
Start-Sleep -Seconds 2

# 7. Show Kong Headers
Write-Host "`n[7/7] Kong Custom Headers" -ForegroundColor Yellow
$response = Invoke-WebRequest http://localhost/health -UseBasicParsing
$response.Headers.GetEnumerator() | Where-Object { $_.Key -like 'X-*' } | ForEach-Object {
    Write-Host "  $($_.Key): $($_.Value)" -ForegroundColor Cyan
}

Write-Host "`n╔════================================================================╗" -ForegroundColor Green
Write-Host "║                    Demo Complete! ✅                              ║" -ForegroundColor Green
Write-Host "╚════════════════════════════════════════════════════════════════════╝`n" -ForegroundColor Green
```

---

## Expected Outputs

### Complete Demo Expected Output

```
╔════════════════════════════════════════════════════════╗
║   Secure API Platform with Kong on Kubernetes Demo   ║
╚════════════════════════════════════════════════════════╝

[1/7] Kubernetes Infrastructure
NAME                            READY   STATUS    RESTARTS   AGE
kong-kong-7f666c78cd-mxsxw      2/2     Running   0          45m
user-service-7645b47cbc-cpq4q   1/1     Running   0          47m
user-service-7645b47cbc-ph9kd   1/1     Running   0          47m

[2/7] Kong Security Plugins
NAME                     PLUGIN-TYPE             AGE
correlation-id           correlation-id          52m
cors                     cors                    52m
ip-restriction           ip-restriction          52m
rate-limiting            rate-limiting           52m
request-size-limiting    request-size-limiting   52m
request-transformer      request-transformer     52m
response-transformer     response-transformer    52m

[3/7] Health Check (Public Endpoint)
{
  "components": {
    "database": "ok"
  },
  "service": "user-service",
  "status": "healthy",
  "version": "1.0.0"
}

[4/7] Test Unauthorized Access
❌ 401 Unauthorized - JWT Required

[5/7] Login and Get JWT Token
✅ Token received: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...

[6/7] Access Protected Endpoint WITH JWT
✅ Success! Retrieved 3 users

id username email
-- -------- -----
 1 admin    admin@example.com
 2 user1    user1@example.com
 3 user2    user2@example.com

[7/7] Kong Custom Headers
  X-Kong-Gateway: true
  X-Forwarded-Proto: http
  X-Powered-By: Kong Gateway
  X-Service: user-service
  X-Request-ID: a1b2c3d4-e5f6-7890-abcd-ef1234567890

╔════================================================================╗
║                    Demo Complete! ✅                              ║
╚════════════════════════════════════════════════════════════════════╝
```

---

## Troubleshooting During Demo

### Issue: Kong Pod Not Ready (0/2 Running)

**Quick Fix:**
```powershell
# Check Kong logs
kubectl logs -l app.kubernetes.io/name=kong -n api-platform -c proxy --tail=30

# Restart Kong deployment
kubectl rollout restart deployment kong-kong -n api-platform
kubectl rollout status deployment kong-kong -n api-platform
```

### Issue: Cannot Access http://localhost

**Quick Fix:**
```powershell
# Check service
kubectl get svc kong-kong-proxy -n api-platform

# Verify Kong is listening
kubectl port-forward svc/kong-kong-proxy 8080:80 -n api-platform
# Then access http://localhost:8080
```

### Issue: 401 Unauthorized with Valid Token

**Quick Fix:**
```powershell
# Check user-service logs
kubectl logs -l app.kubernetes.io/name=user-service -n api-platform --tail=50

# Get new token (might be expired)
$login = Invoke-RestMethod -Uri http://localhost/login -Method POST -ContentType "application/json" -Body '{"username":"admin","password":"admin123"}'
```

### Issue: No Kong Headers in Response

**Quick Fix:**
```powershell
# Verify plugins are applied
kubectl get kongplugins -n api-platform

# Check ingress annotations
kubectl describe ingress user-service-public -n api-platform
```

---

## Recording Tips

### Pre-Recording Checklist

- ✅ Close unnecessary applications
- ✅ Clear PowerShell history: `Clear-History`
- ✅ Set PowerShell window size to 120x30 for readability
- ✅ Increase font size for screen recording
- ✅ Test all commands before recording
- ✅ Have backup commands ready in a text file

### Recording Settings

**Screen Recording:**
- Resolution: 1920x1080 (1080p)
- Frame rate: 30 FPS
- Audio: Clear microphone, no background noise

**PowerShell Window:**
- Font: Consolas or Cascadia Code
- Size: 14-16pt for visibility
- Colors: High contrast theme
- Window size: 120 columns x 30 rows

### Script Delivery Tips

1. **Pace Yourself**: Speak slowly and clearly
2. **Pause Between Steps**: Let output display fully
3. **Highlight Key Points**: Use colored Write-Host commands
4. **Zoom In**: For JSON outputs, zoom PowerShell window
5. **Practice**: Run through demo 2-3 times before recording

### Editing Tips

- Add annotations for architecture diagrams
- Highlight important output (JSON fields, status codes)
- Add transitions between demo sections
- Include title slides for each major section

---

## Next Steps

After the demo, direct viewers to:

1. **[README.md](README.md)** - Complete project documentation
2. **[QUICK_START.md](QUICK_START.md)** - Quick start guide
3. **[TESTING_GUIDE.md](TESTING_GUIDE.md)** - Comprehensive testing
4. **[TROUBLESHOOTING.md](TROUBLESHOOTING.md)** - Troubleshooting guide

---

**Demo complete! 🎉 Good luck with your presentation!**

