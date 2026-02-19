# Secure API Platform using Kong on Kubernetes

> A production-ready API platform demonstrating enterprise security patterns with Kong Gateway, Kubernetes, JWT authentication, rate limiting, and IP whitelisting.

[![Kubernetes](https://img.shields.io/badge/Kubernetes-326CE5?style=flat&logo=kubernetes&logoColor=white)](https://kubernetes.io/)
[![Kong](https://img.shields.io/badge/Kong-003459?style=flat&logo=kong&logoColor=white)](https://konghq.com/)
[![Python](https://img.shields.io/badge/Python-3.11-3776AB?style=flat&logo=python&logoColor=white)](https://www.python.org/)
[![Flask](https://img.shields.io/badge/Flask-3.0-000000?style=flat&logo=flask&logoColor=white)](https://flask.palletsprojects.com/)
[![Docker](https://img.shields.io/badge/Docker-2496ED?style=flat&logo=docker&logoColor=white)](https://www.docker.com/)
[![Helm](https://img.shields.io/badge/Helm-4.x-0F1689?style=flat&logo=helm&logoColor=white)](https://helm.sh/)

---

## 📋 Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Features](#features)
- [Technology Stack](#technology-stack)
- [Quick Start](#quick-start)
- [Deployment](#deployment)
- [API Documentation](#api-documentation)
- [Security](#security)
- [Testing](#testing)
- [Demo Guide](#demo-guide)
- [Project Structure](#project-structure)
- [Troubleshooting](#troubleshooting)

---

## Overview

This project implements a **secure, scalable API platform** on Kubernetes with Kong Gateway providing:

- ✅ **JWT Authentication** - Application-level token validation
- ✅ **Rate Limiting** - 10 requests/minute per IP (Kong plugin)
- ✅ **IP Whitelisting** - Restrict access to trusted networks (Kong plugin)
- ✅ **CORS Support** - Cross-origin resource sharing (Kong plugin)
- ✅ **Request/Response Transformation** - Header manipulation and logging (Kong plugins)
- ✅ **High Availability** - Multiple replicas with load balancing
- ✅ **Helm Charts** - Declarative Kubernetes deployments
- ✅ **Automated Testing** - Comprehensive test suites

### Use Cases

- **API Gateway Pattern** - Centralized entry point for microservices
- **Security Hardening** - Multiple layers of protection (JWT, rate limiting, IP filtering)
- **Production-Ready** - Kubernetes-native with Helm charts for reproducible deployments
- **Learning Platform** - Demonstrates best practices for API security and Kubernetes

---

## Architecture

### System Architecture

```mermaid
graph TB
    subgraph Client["Client Layer"]
        Browser[Web Browser]
        CLI[PowerShell/cURL]
        API[API Client]
    end

    subgraph Kubernetes["Kubernetes Cluster (api-platform namespace)"]
        subgraph Kong["Kong Gateway (1 Pod, 2 Containers)"]
            IC[Ingress Controller]
            Proxy[Kong Proxy]
            
            subgraph Plugins["Kong Plugins (7 Active)"]
                RateLimit[Rate Limiting<br/>10 req/min per IP]
                IPRestrict[IP Restriction<br/>Whitelist Local Networks]
                CORS[CORS<br/>Cross-Origin Support]
                ReqTrans[Request Transformer<br/>Add Headers]
                ResTrans[Response Transformer<br/>Add Headers]
                CorrelID[Correlation ID<br/>Request Tracking]
                SizeLimit[Request Size Limit<br/>10 MB Max]
            end
        end

        subgraph Ingress["Ingress Resources"]
            PublicRoute[Public Ingress<br/>/health, /login, /]
            ProtectedRoute[Protected Ingress<br/>/users JWT Required]
        end

        subgraph UserService["User Service (2 Pods)"]
            Flask1[Flask App 1<br/>Python 3.11]
            Flask2[Flask App 2<br/>Python 3.11]
            
            subgraph Endpoints["API Endpoints"]
                Health[GET /health]
                Login[POST /login]
                Users[GET /users<br/>JWT Required]
            end
        end

        subgraph Storage["Data Layer"]
            SQLite[(SQLite Database<br/>users.db)]
        end
    end

    Browser --> IC
    CLI --> IC
    API --> IC
    
    IC --> Proxy
    Proxy --> Plugins
    Plugins --> PublicRoute
    Plugins --> ProtectedRoute
    
    PublicRoute --> Flask1
    PublicRoute --> Flask2
    ProtectedRoute --> Flask1
    ProtectedRoute --> Flask2
    
    Flask1 --> SQLite
    Flask2 --> SQLite

    style Kong fill:#003459,color:#fff
    style UserService fill:#0066cc,color:#fff
    style Plugins fill:#ff6b35,color:#fff
    style Storage fill:#28a745,color:#fff
```

### Request Flow with Security Layers

```mermaid
sequenceDiagram
    participant Client
    participant Kong as Kong Gateway
    participant RateLimit as Rate Limiter
    participant IPFilter as IP Restriction
    participant CORS as CORS Plugin
    participant Transform as Transformers
    participant Service as User Service
    participant DB as SQLite DB

    Client->>Kong: HTTP Request
    Kong->>IPFilter: 1. Check IP Whitelist
    alt IP Not Allowed
        IPFilter-->>Client: 403 Forbidden
    end
    
    Kong->>RateLimit: 2. Check Rate Limit
    alt Rate Limit Exceeded
        RateLimit-->>Client: 429 Too Many Requests
    end
    
    Kong->>CORS: 3. Apply CORS Headers
    Kong->>Transform: 4. Add Custom Headers
    Transform->>Service: 5. Forward Request
    
    Service->>DB: Query/Write Data
    DB-->>Service: Result
    
    Service-->>Transform: Response
    Transform-->>Kong: Add Response Headers
    Kong-->>Client: Final Response with Headers
```

### JWT Authentication Flow

```mermaid
sequenceDiagram
    participant Client
    participant Kong as Kong Gateway
    participant Service as User Service
    participant DB as Database

    Note over Client,DB: Login Flow (Public Endpoint)
    Client->>Kong: POST /login<br/>{username, password}
    Kong->>Service: Forward Request
    Service->>DB: Verify Credentials
    DB-->>Service: User Found
    Service->>Service: Generate JWT Token<br/>(24h expiry)
    Service-->>Kong: {token: "eyJhbGc..."}
    Kong-->>Client: JWT Token

    Note over Client,DB: Protected Endpoint Access
    Client->>Kong: GET /users<br/>Authorization: Bearer <token>
    Kong->>Service: Forward with Token
    Service->>Service: Validate JWT<br/>- Check signature<br/>- Check expiry<br/>- Extract user info
    alt JWT Valid
        Service->>DB: Fetch Users
        DB-->>Service: User List
        Service-->>Kong: 200 OK + User Data
        Kong-->>Client: User List
    else JWT Invalid/Expired
        Service-->>Kong: 401 Unauthorized
        Kong-->>Client: 401 Unauthorized
    end
```

---

## Features

### ✅ Security Features

| Feature | Implementation | Configuration |
|---------|---------------|---------------|
| **JWT Authentication** | Application-level JWT validation | User service validates tokens |
| **Rate Limiting** | Kong plugin | 10 requests/minute per IP |
| **IP Whitelisting** | Kong plugin | 127.0.0.1, 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 |
| **CORS** | Kong plugin | Configured origins, methods, headers |
| **Request Size Limiting** | Kong plugin | 10 MB maximum payload |
| **Password Hashing** | Werkzeug (PBKDF2-SHA256) | Secure password storage |
| **Correlation ID** | Kong plugin | Request tracking across services |

### ✅ Infrastructure Features

| Feature | Technology | Description |
|---------|-----------|-------------|
| **Container Orchestration** | Kubernetes | Docker Desktop / Minikube / Kind |
| **API Gateway** | Kong 3.9 | Ingress Controller mode |
| **Package Management** | Helm 4.x | Declarative deployments |
| **Service Mesh Ready** | Kubernetes Services | Load balancing, service discovery |
| **High Availability** | 2 replicas | Automatic pod recovery |
| **Health Checks** | Kubernetes probes | Liveness and readiness checks |

### ✅ Observability

| Feature | Implementation | Endpoint |
|---------|---------------|----------|
| **Health Checks** | GET /health | Service status monitoring |
| **Structured Logging** | JSON logs | Application logs |
| **Request Tracking** | X-Request-ID headers | Correlation across services |
| **Kong Metrics** | Kong Admin API | Gateway performance metrics |

---

## Technology Stack

### Core Technologies

| Component | Version | Purpose |
|-----------|---------|---------|
| **Python** | 3.11 | Application runtime |
| **Flask** | 3.0.0 | Web framework |
| **Kong Gateway** | 3.9 | API Gateway (Ingress Controller mode) |
| **Kubernetes** | 1.28+ | Container orchestration |
| **Helm** | 4.x | Package manager |
| **Docker** | 20.10+ | Containerization |
| **SQLite** | 3.x | Embedded database |

### Python Dependencies

```
Flask==3.0.0
Flask-CORS==4.0.0
PyJWT==2.8.0
cryptography==41.0.7
werkzeug==3.0.1
```

### Kubernetes Resources Deployed

**Namespace:** `api-platform`

**Deployments:**
- kong-kong (1 replica, 2 containers: ingress-controller + proxy)
- user-service (2 replicas, 1 container each)

**Services:**
- kong-kong-proxy (LoadBalancer, port 80)
- user-service (ClusterIP, port 80)

**Ingress:**
- user-service-public (/health, /login, /)
- user-service-protected (/users with all security plugins)

**KongPlugins:** 7 active plugins (rate-limiting, ip-restriction, cors, request-transformer, response-transformer, correlation-id, request-size-limiting)

---

## Quick Start

### Prerequisites

| Tool | Version | Check Command | Install |
|------|---------|---------------|---------|
| Docker | 20.10+ | `docker --version` | [Install Docker](https://docs.docker.com/get-docker/) |
| Kubernetes | 1.28+ | `kubectl version` | Docker Desktop / Minikube / Kind |
| Helm | 4.x | `helm version` | [Install Helm](https://helm.sh/docs/intro/install/) |

### 1. Clone Repository

```bash
git clone <repository-url>
cd SecureAPI-using-kong-on-kubernetes
```

### 2. Build Application

```powershell
# PowerShell (Windows)
cd microservice
docker build -t user-service:latest .
cd ..
```

### 3. Deploy to Kubernetes

```powershell
# Create namespace
kubectl create namespace api-platform

# Deploy user-service
helm upgrade --install user-service ./helm/user-service -n api-platform --wait

# Add Kong Helm repository
helm repo add kong https://charts.konghq.com
helm repo update

# Deploy Kong Gateway (Ingress Controller mode)
helm upgrade --install kong kong/kong -n api-platform -f helm/kong/values.yaml --wait

# Apply Kong plugins
kubectl apply -f kong/kong-plugins-safe.yaml
kubectl apply -f kong/kong-plugins-transformers.yaml

# Apply Ingress resources
kubectl apply -f kong/user-service-ingress-simple.yaml
```

### 4. Verify Deployment

```powershell
# Check all pods are running
kubectl get pods -n api-platform

# Expected output:
# NAME                            READY   STATUS    RESTARTS   AGE
# kong-kong-7f666c78cd-xxxxx      2/2     Running   0          2m
# user-service-7645b47cbc-xxxxx   1/1     Running   0          3m
# user-service-7645b47cbc-xxxxx   1/1     Running   0          3m
```

### 5. Test API

```powershell
# Health check
Invoke-RestMethod http://localhost/health

# Login
$login = Invoke-RestMethod -Uri http://localhost/login `
  -Method POST `
  -ContentType "application/json" `
  -Body '{"username":"admin","password":"admin123"}'

# Access protected endpoint
$headers = @{ Authorization = "Bearer $($login.token)" }
Invoke-RestMethod -Uri http://localhost/users -Headers $headers
```

**📖 Detailed Guides:**
- **[DEMO_GUIDE.md](DEMO_GUIDE.md)** - Step-by-step demo script with architecture diagrams
- **[QUICK_START.md](QUICK_START.md)** - Quick start guide (Docker or Kubernetes)
- **[TROUBLESHOOTING.md](TROUBLESHOOTING.md)** - Complete troubleshooting guide

---

## Deployment

### Deployment Architecture

**Kubernetes Cluster:** `api-platform` namespace

**Components:**
1. **Kong Gateway**: 1 pod with ingress-controller + proxy containers
2. **User Service**: 2 pods for high availability
3. **Kong Plugins**: 7 active plugins for security and transformation
4. **Ingress Resources**: 2 Ingress (public + protected routes)

### Files Overview

| File | Purpose |
|------|---------|
| `helm/kong/values.yaml` | Kong configuration (Ingress Controller mode) |
| `kong/kong-plugins-safe.yaml` | Safe plugins (CORS, rate limiting, etc.) |
| `kong/kong-plugins-transformers.yaml` | Transformer plugins |
| `kong/user-service-ingress-simple.yaml` | Ingress resources with plugin annotations |

**Note:** Kong operates in **Ingress Controller mode** (not declarative DB-less mode). Configuration is done via KongPlugin CRDs and Ingress resources.

---

## API Documentation

### Base URL

- **Local**: `http://localhost` (Kong proxy on port 80)
- **Kubernetes**: Kong proxy service LoadBalancer IP

### Endpoints

#### 1. Health Check ✅ Public

**Endpoint:** `GET /health`  
**Authentication:** None  
**Kong Plugins:** rate-limiting, ip-restriction, cors, request-transformer, response-transformer, correlation-id, request-size-limiting

**Response:**
```json
{
  "status": "healthy",
  "service": "user-service",
  "version": "1.0.0",
  "components": {
    "database": "ok"
  }
}
```

**Example:**
```powershell
Invoke-RestMethod http://localhost/health
```

#### 2. Login ✅ Public

**Endpoint:** `POST /login`  
**Authentication:** None  
**Kong Plugins:** rate-limiting, ip-restriction, cors, request-transformer, response-transformer, correlation-id, request-size-limiting

**Request:**
```json
{
  "username": "admin",
  "password": "admin123"
}
```

**Response:**
```json
{
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "user": {
    "id": 1,
    "username": "admin",
    "email": "admin@example.com"
  }
}
```

**Example:**
```powershell
$login = Invoke-RestMethod -Uri http://localhost/login `
  -Method POST `
  -ContentType "application/json" `
  -Body '{"username":"admin","password":"admin123"}'
$login.token
```

#### 3. List Users 🔒 Protected

**Endpoint:** `GET /users`  
**Authentication:** Bearer token (required)  
**Kong Plugins:** rate-limiting, ip-restriction, cors, request-transformer, response-transformer, correlation-id, request-size-limiting

**Headers:**
```
Authorization: Bearer <token>
```

**Response:**
```json
{
  "total": 3,
  "users": [
    {
      "id": 1,
      "username": "admin",
      "email": "admin@example.com",
      "created_at": "2026-02-19 10:00:00"
    }
  ],
  "requested_by": "admin"
}
```

**Example:**
```powershell
$headers = @{ Authorization = "Bearer $($login.token)" }
Invoke-RestMethod -Uri http://localhost/users -Headers $headers
```

### Test Users

| Username | Password | Email |
|----------|----------|-------|
| admin | admin123 | admin@example.com |
| user1 | password1 | user1@example.com |
| user2 | password2 | user2@example.com |

---

## Security

### Security Architecture

```
┌─────────────────────────────────────────────────────────────┐
│ Layer 1: Network Security (Kong IP Restriction)             │
│ - Whitelist: 127.0.0.1, 10.0.0.0/8, 172.16.0.0/12          │
│ - Status: 403 Forbidden if IP not whitelisted              │
└─────────────────────────────────────────────────────────────┘
                             ▼
┌─────────────────────────────────────────────────────────────┐
│ Layer 2: Rate Limiting (Kong Rate Limiting Plugin)          │
│ - Limit: 10 requests/minute per IP                         │
│ - Policy: local (per-pod, in-memory)                       │
│ - Status: 429 Too Many Requests if exceeded                │
└─────────────────────────────────────────────────────────────┘
                             ▼
┌─────────────────────────────────────────────────────────────┐
│ Layer 3: Application Authentication (JWT)                   │
│ - Token validation (signature, expiry)                     │
│ - Expiry: 24 hours                                         │
│ - Algorithm: HS256                                         │
│ - Status: 401 Unauthorized if invalid/missing              │
└─────────────────────────────────────────────────────────────┘
                             ▼
┌─────────────────────────────────────────────────────────────┐
│ Layer 4: Data Protection                                    │
│ - Password hashing: PBKDF2-SHA256 (Werkzeug)              │
│ - Database: SQLite with parameterized queries              │
└─────────────────────────────────────────────────────────────┘
```

### Security Implementation Details

#### Kong Plugins (7 Active)

1. **rate-limiting**: 10 requests/minute per IP
2. **ip-restriction**: Whitelist local networks
3. **cors**: Cross-origin resource sharing
4. **request-transformer**: Adds X-Kong-Gateway, X-Forwarded-Proto headers
5. **response-transformer**: Adds X-Powered-By, X-Service headers
6. **correlation-id**: Request tracking (X-Request-ID)
7. **request-size-limiting**: 10 MB max payload

#### Application Security

- **JWT Tokens**: HS256 signature, 24-hour expiry
- **Password Hashing**: Werkzeug PBKDF2-SHA256
- **SQL Injection Prevention**: Parameterized queries
- **Environment Variables**: Secrets via Kubernetes Secrets

### Known Limitations (Demo Environment)

⚠️ **Rate Limiting**: Local policy (per-pod counters). Use Redis for distributed rate limiting in production.  
⚠️ **HTTPS**: Not enabled. TLS/SSL required for production.  
⚠️ **Database**: SQLite is for demo. Use PostgreSQL/MySQL for production.  
⚠️ **JWT Secret**: Use strong, rotated secrets in production (not hardcoded).

---

## Testing

### Automated Test Suite

```powershell
# Run comprehensive tests
.\scripts\test-kong-final.ps1

# Expected output:
# ✅ Health endpoint working
# ✅ Login/JWT working
# ✅ Protected endpoint requires auth
# ✅ CORS headers present
# ✅ Kong headers present
# ✅ Kong plugins configured
# ✅ All 10 tests PASSED
```

### Manual Testing

```powershell
# 1. Health check
Invoke-RestMethod http://localhost/health

# 2. Login
$login = Invoke-RestMethod -Uri http://localhost/login `
  -Method POST `
  -ContentType "application/json" `
  -Body '{"username":"admin","password":"admin123"}'

# 3. Test unauthorized access (should fail)
try {
    Invoke-RestMethod http://localhost/users
} catch {
    Write-Host "✅ Correctly blocked unauthorized access" -ForegroundColor Green
}

# 4. Test authorized access (should succeed)
$headers = @{ Authorization = "Bearer $($login.token)" }
Invoke-RestMethod -Uri http://localhost/users -Headers $headers

# 5. Test Kong headers
$response = Invoke-WebRequest http://localhost/health -UseBasicParsing
$response.Headers | Where-Object { $_.Key -like 'X-*' }
```

**Complete Testing Guide:** [TESTING_GUIDE.md](TESTING_GUIDE.md)

---

## Demo Guide

See **[DEMO_GUIDE.md](DEMO_GUIDE.md)** for complete demo script with:
- Architecture diagrams
- Step-by-step demo flow
- Expected outputs
- Recording tips

### Quick Demo Commands

```powershell
# 1. Show infrastructure
kubectl get all -n api-platform

# 2. Show Kong plugins
kubectl get kongplugins -n api-platform

# 3. Test public endpoint
Invoke-RestMethod http://localhost/health

# 4. Test protected endpoint (blocked)
Invoke-RestMethod http://localhost/users  # Should return 401

# 5. Login and get token
$login = Invoke-RestMethod -Uri http://localhost/login -Method POST -ContentType "application/json" -Body '{"username":"admin","password":"admin123"}'

# 6. Access protected endpoint (allowed)
$headers = @{ Authorization = "Bearer $($login.token)" }
Invoke-RestMethod -Uri http://localhost/users -Headers $headers
```

---

## Project Structure

```
SecureAPI-using-kong-on-kubernetes/
├── microservice/                      # Flask application
│   ├── app/
│   │   ├── __init__.py               # App initialization
│   │   ├── auth.py                   # JWT authentication
│   │   ├── config.py                 # Configuration
│   │   ├── database.py               # SQLite database
│   │   ├── main.py                   # Flask app entry
│   │   └── routes.py                 # API endpoints
│   ├── Dockerfile                    # Container image
│   └── requirements.txt              # Python dependencies
│
├── helm/                              # Helm charts
│   ├── user-service/                 # User service chart
│   │   ├── Chart.yaml
│   │   ├── values.yaml
│   │   └── templates/                # K8s manifests
│   └── kong/                         # Kong values
│       ├── Chart.yaml
│       └── values.yaml               # Ingress Controller config
│
├── kong/                              # Kong configuration
│   ├── kong-plugins-safe.yaml        # Safe plugins
│   ├── kong-plugins-transformers.yaml # Transformers
│   ├── kong-jwt.yaml                 # JWT plugin (not used)
│   └── user-service-ingress-simple.yaml # Ingress resources
│
├── k8s/                               # Kubernetes manifests
│   ├── namespace.yaml
│   ├── deployment.yaml
│   └── user-service-deployment.yaml
│
├── scripts/                           # Automation scripts
│   ├── setup-local.sh                # Setup (Linux/Mac)
│   ├── test-all.sh                   # Tests (Linux/Mac)
│   └── test-kong-final.ps1           # Tests (Windows)
│
├── terraform/                         # Infrastructure as Code
│   ├── main.tf
│   ├── variables.tf
│   └── helm.tf
│
├── Documentation Files
├── README.md                          # This file
├── DEMO_GUIDE.md                     # Demo instructions
├── QUICK_START.md                    # Quick start guide
├── TESTING_GUIDE.md                  # Testing documentation
├── TROUBLESHOOTING.md                # Troubleshooting guide
└── ai-usage.md                       # AI usage documentation
```

---

## Troubleshooting

See **[TROUBLESHOOTING.md](TROUBLESHOOTING.md)** for complete troubleshooting guide.

### Quick Fixes

**Kong Pods Not Ready:**
```powershell
# Check logs
kubectl logs -l app.kubernetes.io/name=kong -n api-platform -c proxy --tail=50

# Common fix: Ensure no declarative config conflict
# helm/kong/values.yaml should NOT have declarative_config environment variable
```

**Cannot Access Kong:**
```powershell
# Check service
kubectl get svc kong-kong-proxy -n api-platform

# Verify Kong is running
kubectl get pods -n api-platform -l app.kubernetes.io/name=kong
```

**JWT Not Working:**
```powershell
# Check user-service logs
kubectl logs -l app.kubernetes.io/name=user-service -n api-platform --tail=50

# Verify secret
kubectl get secret user-service-secret -n api-platform -o yaml
```

---

## Resources

- **Kong Documentation**: https://docs.konghq.com/
- **Kubernetes Documentation**: https://kubernetes.io/docs/
- **Helm Documentation**: https://helm.sh/docs/
- **Flask Documentation**: https://flask.palletsprojects.com/
- **JWT.io**: https://jwt.io/

---

## License

This project is for educational and demonstration purposes.

---

**Built with ❤️ for learning Kubernetes, Kong Gateway, and API security patterns**
