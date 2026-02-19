# Demo Setup Checklist

> 📋 **Quick checklist to prepare for your demo/presentation**

---

## ✅ Pre-Demo Checklist (5 minutes before)

### Infrastructure Status

```powershell
# Run this quick health check
Write-Host "`n=== Infrastructure Health Check ===" -ForegroundColor Cyan

# 1. Kong pods
$kongPods = kubectl get pods -n api-platform -l app.kubernetes.io/name=kong -o json | ConvertFrom-Json
$kongReady = ($kongPods.items | Where-Object { $_.status.phase -eq "Running" }).Count
Write-Host "Kong Pods: $kongReady/1 Running $(if($kongReady -eq 1){'✅'}else{'❌'})" -ForegroundColor $(if($kongReady -eq 1){'Green'}else{'Red'})

# 2. User service pods
$userPods = kubectl get pods -n api-platform -l app.kubernetes.io/name=user-service -o json | ConvertFrom-Json
$userReady = ($userPods.items | Where-Object { $_.status.phase -eq "Running" }).Count
Write-Host "User Service Pods: $userReady/2 Running $(if($userReady -eq 2){'✅'}else{'❌'})" -ForegroundColor $(if($userReady -eq 2){'Green'}else{'Red'})

# 3. Test health endpoint
try {
    $health = Invoke-RestMethod http://localhost/health -ErrorAction Stop
    Write-Host "Health Endpoint: Accessible ✅" -ForegroundColor Green
} catch {
    Write-Host "Health Endpoint: NOT Accessible ❌" -ForegroundColor Red
}

# 4. Test login
try {
    $login = Invoke-RestMethod -Uri http://localhost/login -Method POST -ContentType "application/json" -Body '{"username":"admin","password":"admin123"}' -ErrorAction Stop
    Write-Host "Login Endpoint: Working ✅" -ForegroundColor Green
} catch {
    Write-Host "Login Endpoint: NOT Working ❌" -ForegroundColor Red
}

Write-Host "`n"
```

**Expected:** All checks should show ✅

---

## 📖 Documentation Review

| File | Purpose | Review Before Demo |
|------|---------|-------------------|
| [README.md](README.md) | Overview + Architecture | ✅ Review architecture diagrams |
| [DEMO_GUIDE.md](DEMO_GUIDE.md) | Demo script | ✅ Practice demo flow |
| [TROUBLESHOOTING.md](TROUBLESHOOTING.md) | Quick fixes | ✅ Know backup plans |

---

## 🎯 Demo Flow (Copy this to notes)

### 15-Minute Demo Structure

```
Time  | Section                        | Command File
------|--------------------------------|------------------
0:00  | 1. Introduction                | DEMO_GUIDE.md Step 1
0:02  | 2. Show Infrastructure         | DEMO_GUIDE.md Step 2
0:04  | 3. Health Check                | DEMO_GUIDE.md Step 3
0:05  | 4. Unauthorized Access Test    | DEMO_GUIDE.md Step 4
0:06  | 5. Login & Get JWT             | DEMO_GUIDE.md Step 5
0:08  | 6. Authorized Access           | DEMO_GUIDE.md Step 6
0:10  | 7. Kong Security Features      | DEMO_GUIDE.md Step 7
0:12  | 8. Summary                     | DEMO_GUIDE.md Step 8
0:15  | Q&A                            | -
```

---

## 🖥️ PowerShell Setup

### Before Opening PowerShell

1. ✅ Close unnecessary applications
2. ✅ Set screen recording software ready
3. ✅ Have backup terminal window open
4. ✅ Clear desktop clutter

### PowerShell Window Setup

```powershell
# Run these commands to prepare PowerShell
Clear-Host
Set-Location "C:\Users\mangeshd\Documents\SecureAPI-using-Kong-on-Kubernetes\SecureAPI-using-kong-on-kubernetes"
$PSStyle.OutputRendering = 'Host'

# Increase visibility (optional)
$host.UI.RawUI.WindowSize = New-Object System.Management.Automation.Host.Size(120, 30)
$host.UI.RawUI.ForegroundColor = "White"
$host.UI.RawUI.BackgroundColor = "Black"
```

---

## 🎬 Recording Setup

### Screen Recording Settings

| Setting | Value |
|---------|-------|
| **Resolution** | 1920x1080 (1080p) |
| **Frame Rate** | 30 FPS |
| **Audio** | Microphone ON, System Audio OFF |
| **Window Size** | PowerShell maximized |

### PowerShell Font Settings

```powershell
# Ideal settings for recording
# Font: Consolas or Cascadia Code
# Size: 14-16pt
# Colors: High contrast (White on Black)
```

---

## 🚀 Quick Demo Commands (Copy-Paste Ready)

### Option 1: Full Demo Script

Open [DEMO_GUIDE.md](DEMO_GUIDE.md) and use the **All-in-One Demo Script** at the bottom.

### Option 2: Individual Commands

```powershell
# 1. Infrastructure
kubectl get pods -n api-platform

# 2. Kong Plugins
kubectl get kongplugins -n api-platform

# 3. Health Check
Invoke-RestMethod http://localhost/health | ConvertTo-Json

# 4. Unauthorized Access (should fail)
try { Invoke-RestMethod http://localhost/users } catch { Write-Host "❌ 401 Unauthorized" -ForegroundColor Red }

# 5. Login
$login = Invoke-RestMethod -Uri http://localhost/login -Method POST -ContentType "application/json" -Body '{"username":"admin","password":"admin123"}'

# 6. Authorized Access
$headers = @{ Authorization = "Bearer $($login.token)" }
Invoke-RestMethod -Uri http://localhost/users -Headers $headers | ConvertTo-Json

# 7. Kong Headers
$response = Invoke-WebRequest http://localhost/health -UseBasicParsing
$response.Headers.GetEnumerator() | Where-Object { $_.Key -like 'X-*' }
```

---

## 🔧 Emergency Fixes (If Something Breaks)

### Kong Pod Not Ready

```powershell
# Quick restart
kubectl rollout restart deployment kong-kong -n api-platform
kubectl rollout status deployment kong-kong -n api-platform --timeout=120s
```

### Health Endpoint Not Accessible

```powershell
# Check service
kubectl get svc kong-kong-proxy -n api-platform

# Port forward as backup
kubectl port-forward svc/kong-kong-proxy 8080:80 -n api-platform
# Then use http://localhost:8080
```

### Login Not Working

```powershell
# Check user-service logs
kubectl logs -l app.kubernetes.io/name=user-service -n api-platform --tail=30

# Restart user-service
kubectl rollout restart deployment user-service -n api-platform
```

---

## 📊 Architecture Diagrams Location

### For Showing During Demo

**README.md** contains 3 Mermaid diagrams:
1. System Architecture - Shows all components (Line ~95)
2. Request Flow with Security Layers - Sequence diagram (Line ~140)
3. JWT Authentication Flow - Login and protected routes (Line ~175)

**DEMO_GUIDE.md** contains 3 Mermaid diagrams + 1 ASCII:
1. System Architecture Diagram - Component view (Line ~20)
2. Request Flow - Public Endpoint - Health check (Line ~65)
3. Request Flow - Protected Endpoint - JWT flow (Line ~90)
4. Security Layers Diagram - ASCII art (Line ~125)

**To Display:**
- Open in VS Code and click "Open Preview" (Ctrl+Shift+V)
- Or open in GitHub (renders Mermaid automatically)

---

## 💡 Presentation Tips

### Speaking Points

**Introduction (30 seconds):**
> "I'll demonstrate a production-ready API platform on Kubernetes with Kong Gateway, implementing enterprise-grade security patterns including JWT authentication, rate limiting, and IP whitelisting."

**Architecture (1 minute):**
> "The system uses Kong as an Ingress Controller with 7 security plugins. Behind Kong, we have a Flask-based user service deployed with 2 replicas for high availability."

**Security Layers (1 minute):**
> "Every request goes through 4 security layers: IP whitelisting at the gateway, rate limiting to prevent abuse, JWT authentication for protected endpoints, and password hashing in the database."

**Demo (5-7 minutes):**
- Show infrastructure → Explain pods and services
- Test public endpoint → No auth required
- Test protected endpoint → 401 without token
- Login → Get JWT token
- Test protected endpoint → 200 with token
- Show Kong headers → Transformation plugins

**Summary (30 seconds):**
> "This demonstrates a complete API security stack with Kubernetes-native deployment using Helm charts, production-ready for enterprise use."

### Things to Avoid

❌ Don't apologize for UI or command line  
❌ Don't show errors without explaining them  
❌ Don't rush through outputs  
❌ Don't skip explaining architecture  
❌ Don't forget to pause between commands  

### Things to Do

✅ Explain what you're typing before typing  
✅ Pause after outputs to let audience read  
✅ Highlight important JSON fields  
✅ Show enthusiasm for your work  
✅ Have a backup plan for every step  

---

## ✅ Final Checklist

### 5 Minutes Before Demo

- [ ] All pods running (2 user-service + 1 kong-kong)
- [ ] Health endpoint accessible
- [ ] Login working
- [ ] Protected endpoint accessible with token
- [ ] Kong headers visible in responses
- [ ] PowerShell window sized correctly
- [ ] Screen recording software ready
- [ ] DEMO_GUIDE.md open in second monitor
- [ ] Backup terminal window open
- [ ] Phone on silent

### During Demo

- [ ] Speak clearly and slowly
- [ ] Explain before typing
- [ ] Pause after outputs
- [ ] Highlight key information
- [ ] Stay calm if errors occur
- [ ] Have backup commands ready

---

## 📚 Resources to Have Open

1. **Primary:** [DEMO_GUIDE.md](DEMO_GUIDE.md) - Demo script
2. **Backup:** [TROUBLESHOOTING.md](TROUBLESHOOTING.md) - Quick fixes
3. **Reference:** [README.md](README.md) - Architecture diagrams
4. **Fallback:** Text file with all commands

---

**You're ready! Good luck with your demo! 🎉**

**Last minute prep:**
```powershell
# Run this 30 seconds before starting
Clear-Host
Write-Host "`n✅ Ready to Demo!" -ForegroundColor Green
Write-Host "Starting in 3..." -ForegroundColor Cyan
Start-Sleep 1
Write-Host "2..." -ForegroundColor Cyan
Start-Sleep 1
Write-Host "1..." -ForegroundColor Cyan
Start-Sleep 1
Clear-Host
```
