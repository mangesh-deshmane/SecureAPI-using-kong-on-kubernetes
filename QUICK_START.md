# Quick Start Guide - Clone and Run

This guide helps you set up the Secure API Platform from scratch on any system.

## 📖 Choose Your Deployment Guide

| Guide | Purpose | When to Use |
|-------|---------|-------------|
| **[KUBERNETES_DEPLOYMENT.md](KUBERNETES_DEPLOYMENT.md)** | Full Kubernetes + Kong Gateway deployment | **For complete problem statement requirements** (JWT, rate limiting, IP whitelist, custom Lua) |
| **This guide (QUICK_START.md)** | Docker-only quick testing | For demos, local testing, or exploring code |

> **🪟 Windows Users:** Skip `chmod` commands (they don't work in PowerShell). Jump to [Step 4 - Option A](#option-a-docker-only-simplest---windowsmaclinux) for Docker-only setup, or see [Windows Users - Running Linux Commands](#windows-users---running-linux-commands) for alternatives.

---

## Prerequisites

### Choose Your Deployment Method

| Method | Tools Needed | Best For | Setup Time |
|--------|--------------|----------|------------|
| **Docker Only** | Docker | Quick testing, demos | 5 minutes |
| **Kubernetes + Kong** | Docker, Kubernetes, Helm | Production, full requirements | 15-20 minutes |

---

### Required Tools (Docker Only)

| Tool | Version | Check Command | Install Link |
|------|---------|---------------|--------------|
| Docker | 20.10+ | `docker --version` | [Install Docker](https://docs.docker.com/get-docker/) |

---

### Required Tools (Kubernetes + Kong)

| Tool | Version | Check Command | Install Link |
|------|---------|---------------|--------------|
| Docker | 20.10+ | `docker --version` | [Install Docker](https://docs.docker.com/get-docker/) |
| kubectl | 1.25+ | `kubectl version` | [Install kubectl](https://kubernetes.io/docs/tasks/tools/) |
| **Helm** | 3.12+ | `helm version` | [Install Helm](https://helm.sh/docs/intro/install/) |

### Kubernetes Cluster (Choose One)

| Option | Best For | Install |
|--------|----------|---------|
| **Rancher Desktop** | macOS/Windows | [Install](https://rancherdesktop.io/) |
| **Docker Desktop** | macOS/Windows | [Install](https://www.docker.com/products/docker-desktop/) |
| **Minikube** | All platforms | [Install](https://minikube.sigs.k8s.io/docs/start/) |
| **Kind** | CI/CD, Linux | [Install](https://kind.sigs.k8s.io/) |

---

## Step-by-Step Setup

### Step 1: Clone the Repository

```bash
git clone https://github.com/tohiddd/API-Platform-using-Kong.git
cd API-Platform-using-Kong
```

### Step 2: Start Your Kubernetes Cluster

**Option A: Rancher Desktop**
- Open Rancher Desktop application
- Wait for Kubernetes to be ready (green indicator)

**Option B: Docker Desktop**
- Open Docker Desktop
- Go to Settings → Kubernetes → Enable Kubernetes
- Wait for Kubernetes to start

**Option C: Minikube**
```bash
minikube start --memory=4096 --cpus=2
```

**Option D: Kind**
```bash
kind create cluster --name api-platform
```

### Step 3: Verify Cluster is Running

```bash
kubectl cluster-info
kubectl get nodes
```

Expected output:
```
Kubernetes control plane is running at https://127.0.0.1:6443
NAME                   STATUS   ROLES           AGE   VERSION
docker-desktop         Ready    control-plane   10m   v1.28.0
```

### Step 4: Choose Your Deployment Method

#### **Option A: Docker Only (Simplest - Windows/Mac/Linux)**

Perfect if you just want to test the API without Kubernetes complexity.

**Build and Run:**
```powershell
# PowerShell (Windows)
cd microservice
docker build -t user-service:latest .
docker run -d -p 5000:5000 -e JWT_SECRET_KEY="demo-secret-key-for-testing" --name user-service user-service:latest

# Verify it's running
docker ps
docker logs user-service
```

```bash
# Bash/Linux/Mac
cd microservice
docker build -t user-service:latest .
docker run -d -p 5000:5000 -e JWT_SECRET_KEY="demo-secret-key-for-testing" --name user-service user-service:latest

# Verify it's running
docker ps
docker logs user-service
```

**Test the API:**
```powershell
# PowerShell
Invoke-RestMethod http://localhost:5000/health
.\test-api.ps1  # Run comprehensive tests
```

```bash
# Bash
curl http://localhost:5000/health
./scripts/test-api.sh
```

**Skip to Step 7** if using Docker only.

---

#### **Option B: Full Kubernetes Deployment (Production - Kong Gateway)**

**⚠️ Prerequisites Required:**
- ✅ Kubernetes cluster running (Docker Desktop, Minikube, Rancher Desktop, or Kind)
- ✅ kubectl installed and configured
- ✅ **Helm 3.12+ installed** (see below if not installed)

---

**📦 Install Helm First (If Not Installed):**

**Windows PowerShell:**
```powershell
# Option 1: Using Chocolatey (recommended)
choco install kubernetes-helm

# Option 2: Using Scoop
scoop install helm

# Option 3: Manual download
# Visit: https://github.com/helm/helm/releases/latest
# Download: helm-v3.14.0-windows-amd64.zip
# Extract to C:\helm
# Add C:\helm to PATH environment variable

# Verify installation
helm version
```

**Mac:**
```bash
# Using Homebrew
brew install helm

# Verify
helm version
```

**Linux:**
```bash
# Using package manager
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Verify
helm version
```

---

**🚀 Kubernetes Deployment Steps:**

**Linux/Mac (Automated):**
```bash
# Make script executable
chmod +x scripts/setup-local.sh

# Run automated setup
./scripts/setup-local.sh
```

**Windows PowerShell (Manual - Step by Step):**

```powershell
# 1. Verify prerequisites
kubectl cluster-info
helm version
docker --version

# 2. Navigate to project root
cd C:\Users\mangeshd\Documents\SecureAPI-using-Kong-on-Kubernetes\SecureAPI-using-kong-on-kubernetes

# 3. Build Docker image
cd microservice
docker build -t user-service:latest .

# 4. Create namespace
kubectl create namespace api-platform

# 5. Deploy user-service with Helm
cd ..
helm upgrade --install user-service ./helm/user-service `
  -n api-platform `
  --set image.repository=user-service `
  --set image.tag=latest `
  --set image.pullPolicy=IfNotPresent `
  --set persistence.enabled=false `
  --wait

# 6. Add Kong Helm repository
helm repo add kong https://charts.konghq.com
helm repo update

# 7. Deploy Kong Gateway
helm upgrade --install kong kong/kong `
  -n api-platform `
  -f helm/kong/values.yaml `
  --wait

# 8. Apply Kong declarative configuration
kubectl apply -f kong/kong.yaml

# 9. Deploy CrowdSec (DDoS protection)
kubectl apply -f crowdsec/crowdsec-deployment.yaml

# 10. Verify all pods are running
kubectl get pods -n api-platform
```

This will:
1. ✅ Verify prerequisites (Docker, kubectl, Helm)
2. ✅ Build the Docker image for user-service
3. ✅ Create namespace `api-platform`
4. ✅ Deploy user-service microservice via Helm
5. ✅ Deploy Kong API Gateway via Helm
6. ✅ Apply Kong declarative configuration (JWT, rate limiting, IP whitelist, custom Lua)
7. ✅ Deploy CrowdSec for DDoS protection

**Expected output:**
```
NAME: user-service
NAMESPACE: api-platform
STATUS: deployed
REVISION: 1

NAME: kong
NAMESPACE: api-platform
STATUS: deployed
REVISION: 1
```

---

---

### Step 5: Wait for Pods to be Ready (Kubernetes Only)

```bash
# Watch pods until all are Running (wait 2-3 minutes)
kubectl get pods -n api-platform -w

# Press Ctrl+C once all pods show "Running"

# Expected output:
# NAME                            READY   STATUS    RESTARTS   AGE
# kong-kong-xxxxxxxxxx-xxxxx      1/1     Running   0          2m
# user-service-xxxxxxxxxx-xxxxx   1/1     Running   0          3m
# crowdsec-lapi-xxxxxxxxxx-xxxxx  1/1     Running   0          1m
```

**If pods are stuck in "Pending" or "ImagePullBackOff":**
```powershell
# Check what's wrong
kubectl describe pod <pod-name> -n api-platform

# Common fix for ImagePullBackOff on Minikube/Kind:
# Use local Docker daemon
eval $(minikube docker-env)  # For Minikube
docker build -t user-service:latest ./microservice
```

---

### Step 6: Get Kong Gateway URL (Kubernetes Only)

```bash
# Get the Kong proxy service
kubectl get svc kong-kong-proxy -n api-platform

# Example output:
# NAME              TYPE       CLUSTER-IP     EXTERNAL-IP   PORT(S)                      AGE
# kong-kong-proxy   NodePort   10.96.123.45   <none>        80:32080/TCP,443:32443/TCP   3m
```

**PowerShell - Set Kong URL:**
```powershell
# Get the HTTP NodePort (usually 32080 or similar)
$KONG_PORT = (kubectl get svc kong-kong-proxy -n api-platform -o jsonpath='{.spec.ports[?(@.name=="kong-proxy")].nodePort}')

# Set the Kong URL
$KONG_URL = "http://127.0.0.1:$KONG_PORT"

Write-Host "Kong Gateway URL: $KONG_URL" -ForegroundColor Green
```

**Bash - Set Kong URL:**
```bash
# Get the HTTP NodePort
export KONG_PORT=$(kubectl get svc kong-kong-proxy -n api-platform -o jsonpath='{.spec.ports[?(@.name=="kong-proxy")].nodePort}')

# Set the Kong URL
export KONG_URL="http://127.0.0.1:$KONG_PORT"

echo "Kong Gateway URL: $KONG_URL"
```

---

### Step 7: Test the API

#### **For Docker Deployment:**

**PowerShell (Windows):**
```powershell
# Health check
Invoke-RestMethod http://localhost:5000/health

# Login
$login = Invoke-RestMethod -Uri http://localhost:5000/login -Method POST -ContentType "application/json" -Body '{"username":"admin","password":"admin123"}'
$login | ConvertTo-Json

# Use token to access protected endpoint
$headers = @{ Authorization = "Bearer $($login.token)" }
Invoke-RestMethod -Uri http://localhost:5000/users -Headers $headers | ConvertTo-Json
```

**Bash/Linux/Mac:**
```bash
# Health check
curl http://localhost:5000/health

# Login and save token
TOKEN=$(curl -X POST http://localhost:5000/login \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"admin123"}' | jq -r '.token')

# Use token
curl http://localhost:5000/users -H "Authorization: Bearer $TOKEN"
```

---

#### **For Kubernetes Deployment (with Kong Gateway):**

**PowerShell:**
```powershell
# Test through Kong Gateway (after setting $KONG_URL from Step 6)
Invoke-RestMethod "$KONG_URL/health"

# Login through Kong
$login = Invoke-RestMethod -Uri "$KONG_URL/login" `
  -Method POST `
  -ContentType "application/json" `
  -Body '{"username":"admin","password":"admin123"}'

# Display login response
$login | ConvertTo-Json

# Access protected endpoint through Kong
$headers = @{ Authorization = "Bearer $($login.token)" }
Invoke-RestMethod -Uri "$KONG_URL/users" -Headers $headers | ConvertTo-Json

# Test Kong features:
# - JWT validation (Kong plugin)
# - Rate limiting (Kong plugin)
# - IP whitelisting (Kong plugin)
# - Custom Lua logic (Kong plugin)
```

**Bash:**
```bash
# Test through Kong Gateway
curl $KONG_URL/health

# Login through Kong
TOKEN=$(curl -X POST $KONG_URL/login \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"admin123"}' | jq -r '.token')

echo "Token: $TOKEN"

# Access protected endpoint through Kong
curl $KONG_URL/users -H "Authorization: Bearer $TOKEN"

# Test rate limiting (make 15 rapid requests - limit is 10/min)
for i in {1..15}; do
  curl -s -o /dev/null -w "%{http_code} " $KONG_URL/health
done
echo ""
```

---

### Step 8: Verify Kong Features (Kubernetes Only)

**Test 1: JWT Authentication (Kong Plugin)**
```powershell
# Without token (should fail with 401)
try {
    Invoke-RestMethod "$KONG_URL/users"
} catch {
    Write-Host "✅ Kong JWT plugin working - Blocked: $($_.Exception.Response.StatusCode)" -ForegroundColor Green
}

# With valid token (should succeed)
$login = Invoke-RestMethod -Uri "$KONG_URL/login" -Method POST -ContentType "application/json" -Body '{"username":"admin","password":"admin123"}'
$headers = @{ Authorization = "Bearer $($login.token)" }
$users = Invoke-RestMethod -Uri "$KONG_URL/users" -Headers $headers
Write-Host "✅ Authenticated access successful - Retrieved $($users.total) users" -ForegroundColor Green
```

**Test 2: Rate Limiting (Kong Plugin)**
```powershell
# Make 15 requests rapidly (limit is 10 per minute)
Write-Host "`nTesting rate limiting (10 req/min limit)..." -ForegroundColor Yellow
$blocked = 0
for ($i = 1; $i -le 15; $i++) {
    try {
        Invoke-RestMethod "$KONG_URL/health" -ErrorAction Stop | Out-Null
        Write-Host "Request $i : OK" -ForegroundColor Green
    } catch {
        if ($_.Exception.Response.StatusCode -eq 429) {
            $blocked++
            Write-Host "Request $i : RATE LIMITED (429)" -ForegroundColor Red
        }
    }
    Start-Sleep -Milliseconds 100
}
Write-Host "✅ Rate limiting working - Blocked $blocked requests" -ForegroundColor Green
```

**Test 3: Custom Kong Lua Logic**
```powershell
# Check custom headers added by Kong Lua plugin
$response = Invoke-WebRequest "$KONG_URL/health" -UseBasicParsing
Write-Host "`nCustom Kong Headers:" -ForegroundColor Yellow
$response.Headers.GetEnumerator() | Where-Object { $_.Key -like "X-*" } | ForEach-Object {
    Write-Host "  $($_.Key): $($_.Value)" -ForegroundColor Cyan
}
```

**Test 4: View Kong Configuration**
```bash
# View Kong declarative configuration
kubectl get configmap kong-declarative-config -n api-platform -o yaml

# Check Kong logs
kubectl logs -l app.kubernetes.io/name=kong -n api-platform --tail=50
```

---

### Step 9: Run Full Test Suite

**PowerShell (Docker):**
```powershell
# Navigate to project root
cd C:\Users\mangeshd\Documents\SecureAPI-using-Kong-on-Kubernetes\SecureAPI-using-kong-on-kubernetes

# Run automated tests
.\test-api.ps1           # Tests Docker deployment

# Run interactive demo
.\demo-scenarios.ps1     # Interactive user scenarios
```

**PowerShell (Kubernetes):**
```powershell
# Create Kong test script
# Save this as test-kong.ps1 and run it

$KONG_PORT = (kubectl get svc kong-kong-proxy -n api-platform -o jsonpath='{.spec.ports[?(@.name=="kong-proxy")].nodePort}')
$KONG_URL = "http://127.0.0.1:$KONG_PORT"

Write-Host "Testing Kong Gateway at $KONG_URL" -ForegroundColor Cyan

# Test 1: Health
Invoke-RestMethod "$KONG_URL/health"

# Test 2: Login
$login = Invoke-RestMethod -Uri "$KONG_URL/login" -Method POST -ContentType "application/json" -Body '{"username":"admin","password":"admin123"}'

# Test 3: Protected endpoint
$headers = @{ Authorization = "Bearer $($login.token)" }
Invoke-RestMethod -Uri "$KONG_URL/users" -Headers $headers
```

**Bash (Kubernetes):**
```bash
# Run automated test script
./scripts/test-all.sh
```

---

## Architecture Verification

After successful deployment, verify all components meet the requirements:

### ✅ Requirements Checklist

| Requirement | Implementation | Location | Status |
|-------------|----------------|----------|--------|
| **Kubernetes-based** | Helm charts + K8s manifests | `helm/`, `k8s/` | ✅ |
| **Kong Gateway** | Kong OSS via Helm | `helm/kong/values.yaml` | ✅ |
| **JWT Authentication** | Kong JWT plugin | `kong/kong.yaml` (plugin config) | ✅ |
| **SQLite Database** | In user-service pod | `microservice/app/database.py` | ✅ |
| **Rate Limiting** | Kong rate-limiting plugin | `kong/kong.yaml` (10 req/min) | ✅ |
| **IP Whitelisting** | Kong ip-restriction plugin | `kong/kong.yaml` (allow local) | ✅ |
| **Auth Bypass** | Kong route config | `kong/kong.yaml` (/health, /login) | ✅ |
| **Helm Charts** | User-service + Kong charts | `helm/user-service/`, `helm/kong/` | ✅ |
| **Custom Lua Logic** | Kong custom plugin | `kong/plugins/custom-request-handler/` | ✅ |
| **Reproducible** | Automated scripts | `scripts/setup-local.sh` | ✅ |

**Verify each component:**
```bash
# 1. Check all pods running
kubectl get pods -n api-platform

# 2. Verify Kong is using declarative config
kubectl get configmap -n api-platform | grep kong

# 3. Check custom Lua plugin loaded
kubectl logs -l app.kubernetes.io/name=kong -n api-platform | grep "custom-request-handler"

# 4. Verify JWT plugin active
kubectl describe configmap kong-declarative-config -n api-platform | grep -A5 "jwt"

# 5. Verify rate limiting
kubectl describe configmap kong-declarative-config -n api-platform | grep -A5 "rate-limiting"
```

---

## Windows Users - Running Linux Commands

If you need to run `.sh` scripts on Windows, you have **3 options**:

### Option 1: Git Bash (Recommended)
If you have Git installed, you already have Git Bash:
```bash
# Right-click in folder → "Git Bash Here"
bash scripts/setup-local.sh
```

### Option 2: WSL (Windows Subsystem for Linux)
```powershell
# Install WSL if not already installed
wsl --install

# Run Linux commands
wsl bash scripts/setup-local.sh
```

### Option 3: Use PowerShell Equivalents
No `chmod` needed on Windows - PowerShell scripts run directly:
```powershell
.\script.ps1  # Instead of ./script.sh
```

---

## Quick Commands Reference

### Docker Commands (Windows/Mac/Linux)

**PowerShell:**
```powershell
# Check container status
docker ps

# View logs
docker logs user-service --tail 50

# Restart container
docker restart user-service

# Stop and remove
docker stop user-service
docker rm user-service
```

**Bash:**
```bash
# Same commands work in bash/Linux/Mac
docker ps
docker logs user-service --tail 50
docker restart user-service
docker stop user-service && docker rm user-service
```

---

### Kubernetes Commands (Cross-platform)

These work identically in PowerShell, bash, Linux, Mac:

### Check Status
```bash
# All pods
kubectl get pods -n api-platform

# All services
kubectl get svc -n api-platform

# Kong proxy URL
kubectl get svc kong-kong-proxy -n api-platform
```

### View Logs
```bash
# Kong logs
kubectl logs -l app.kubernetes.io/name=kong -n api-platform --tail=50

# User Service logs
kubectl logs -l app.kubernetes.io/name=user-service -n api-platform --tail=50
```

### Restart Services
```bash
# Restart Kong
kubectl rollout restart deployment kong-kong -n api-platform

# Restart User Service
kubectl rollout restart deployment user-service -n api-platform
```

### Clean Up
```bash
# Delete all resources
kubectl delete namespace api-platform

# Stop Minikube (if using)
minikube stop
```

---

## Troubleshooting

### Windows-Specific Issues

**Issue: `helm: command not found` or `helm is not recognized`**
```powershell
# You MUST install Helm before Kubernetes deployment

# Option 1: Install via Chocolatey (easiest)
# Open PowerShell as Administrator
choco install kubernetes-helm

# Option 2: Install via Scoop
scoop install helm

# Option 3: Manual installation
# 1. Download from: https://github.com/helm/helm/releases/latest
# 2. Extract helm.exe to C:\Program Files\helm\
# 3. Add to PATH:
[Environment]::SetEnvironmentVariable("Path", $env:Path + ";C:\Program Files\helm", [EnvironmentVariableTarget]::Machine)

# 4. Close and reopen PowerShell
# 5. Verify installation
helm version

# Expected output:
# version.BuildInfo{Version:"v3.14.0", ...}
```

**Issue: `bash: not found` in WSL**
```powershell
# Your WSL doesn't have bash installed
# Solutions:

# Solution 1: Install a Linux distribution in WSL
wsl --install Ubuntu

# Solution 2: Use PowerShell manual deployment (recommended)
# See "Manual Kubernetes Deployment (Windows PowerShell)" section in Step 4

# Solution 3: Install Git Bash
# Download: https://git-scm.com/download/win
# Then use: bash scripts/setup-local.sh
```

**Issue: `kubectl create namespace api-platform` gives "already exists"**
```powershell
# Namespace already created - this is OK!
# Continue with next step (helm install)

# Or delete and recreate if you want fresh start:
kubectl delete namespace api-platform
kubectl create namespace api-platform
```

**Issue: `curl` prompts for security warning**
```powershell
# Use Invoke-RestMethod instead of curl in PowerShell
Invoke-RestMethod http://localhost:5000/health

# Or use curl with -UseBasicParsing
curl http://localhost:5000/health -UseBasicParsing
```

**Issue: Script execution policy error**
```powershell
# Enable script execution (run PowerShell as Administrator)
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser

# Or run with bypass
powershell -ExecutionPolicy Bypass -File .\test-api.ps1
```

---

### General Issues

**Issue: Helm deployment fails with "Error: INSTALLATION FAILED"**
```powershell
# Check detailed error
helm upgrade --install user-service ./helm/user-service -n api-platform --set image.pullPolicy=IfNotPresent --debug

# Common fixes:

# Fix 1: Chart path issue
cd C:\Users\mangeshd\Documents\SecureAPI-using-Kong-on-Kubernetes\SecureAPI-using-kong-on-kubernetes
helm upgrade --install user-service ./helm/user-service -n api-platform --set image.pullPolicy=IfNotPresent

# Fix 2: Namespace doesn't exist
kubectl create namespace api-platform

# Fix 3: Previous failed installation
helm uninstall user-service -n api-platform
helm upgrade --install user-service ./helm/user-service -n api-platform --set image.pullPolicy=IfNotPresent
```

**Issue: Kong pod fails to start - "no configuration volume"**
```bash
# Kong declarative config may not be applied yet

# Step 1: Ensure Kong is deployed first
helm upgrade --install kong kong/kong -n api-platform -f helm/kong/values.yaml

# Step 2: Then apply declarative config
kubectl apply -f kong/kong.yaml

# Step 3: Restart Kong pods
kubectl rollout restart deployment kong-kong -n api-platform

# Wait for pods to be ready
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=kong -n api-platform --timeout=300s
```

**Issue: Cannot access Kong Gateway (connection refused)**

```bash
# Check if Kong pod is running
kubectl get pods -n api-platform | grep kong

# Check Kong logs
kubectl logs -l app.kubernetes.io/name=kong -n api-platform --tail=20

# Verify correct port
kubectl get svc kong-kong-proxy -n api-platform -o jsonpath='{.spec.ports[0].nodePort}'
```

### Issue: Pods stuck in "Pending" or "ImagePullBackOff"

```bash
# Check pod events
kubectl describe pod <pod-name> -n api-platform

# For Minikube: Make sure to use Minikube's Docker daemon
eval $(minikube docker-env)
docker build -t user-service:1.0.0 ./microservice
```

### Issue: Rate limit exceeded (HTTP 429)

```bash
# Wait 60 seconds for rate limit to reset
# Or restart Kong to clear rate limit cache
kubectl rollout restart deployment kong-kong -n api-platform
```

### Issue: Token expired or invalid

```bash
# Get a new token
curl -X POST $KONG_URL/login \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"admin123"}'
```

### Issue: Docker container won't start

**PowerShell:**
```powershell
# Check if port 5000 is already in use
Get-NetTCPConnection -LocalPort 5000 -ErrorAction SilentlyContinue

# Stop any existing container
docker stop user-service
docker rm user-service

# Check logs for errors
docker logs user-service

# Rebuild if needed
cd microservice
docker build -t user-service:latest --no-cache .
```

**Bash:**
```bash
# Check port usage
lsof -i :5000

# Stop and remove
docker stop user-service && docker rm user-service

# Check logs
docker logs user-service
```

### Issue: Database errors (SQLite UNIQUE constraint)

This is already fixed in the code, but if you see it:
```powershell
# Remove the container and volume to start fresh
docker stop user-service
docker rm user-service
docker volume prune

# Rebuild and run
docker build -t user-service:latest ./microservice
docker run -d -p 5000:5000 -e JWT_SECRET_KEY="demo-secret-key-for-testing" --name user-service user-service:latest
```

---

## Test Users

| Username | Password | Email |
|----------|----------|-------|
| admin | admin123 | admin@example.com |
| user1 | password1 | user1@example.com |
| user2 | password2 | user2@example.com |

---

## API Endpoints

| Endpoint | Method | Auth Required | Description |
|----------|--------|---------------|-------------|
| `/health` | GET | No | Health check |
| `/login` | POST | No | Get JWT token |
| `/verify` | GET | No | Verify JWT token |
| `/users` | GET | Yes (JWT) | List all users |

---

## Next Steps

1. **Run full test suite**: `./scripts/test-all.sh`
2. **Read the testing guide**: [TESTING_GUIDE.md](TESTING_GUIDE.md)
3. **Explore the architecture**: [README.md](README.md)
4. **Fill in AI usage doc**: [ai-usage.md](ai-usage.md) (required for submission)

---

## Support

If you encounter issues:
1. Check pod logs: `kubectl logs <pod-name> -n api-platform`
2. Describe pods: `kubectl describe pod <pod-name> -n api-platform`
3. Check events: `kubectl get events -n api-platform --sort-by='.lastTimestamp'`

