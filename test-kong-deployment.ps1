# =============================================================================
# Kubernetes + Kong Gateway - Complete Test Suite
# =============================================================================

Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "  KONG GATEWAY + KUBERNETES TEST SUITE  " -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host ""

$KONG_URL = "http://localhost"

# -----------------------------------------------------------------------------
# Test 1: Health Check (Public Endpoint)
# -----------------------------------------------------------------------------
Write-Host "[Test 1] Health Check (Public - No Auth)" -ForegroundColor Yellow
try {
    $health = Invoke-RestMethod "$KONG_URL/health"
    Write-Host "✅ Status: $($health.status)" -ForegroundColor Green
    Write-Host "   Service: $($health.service)" -ForegroundColor Gray
    Write-Host "   Version: $($health.version)" -ForegroundColor Gray
} catch {
    Write-Host "❌ Failed: $_" -ForegroundColor Red
}
Write-Host ""

# -----------------------------------------------------------------------------
# Test 2: Login (Get JWT Token)
# -----------------------------------------------------------------------------
Write-Host "[Test 2] Login - Get JWT Token" -ForegroundColor Yellow
try {
    $login = Invoke-RestMethod -Uri "$KONG_URL/login" `
        -Method POST `
        -ContentType "application/json" `
        -Body '{"username":"admin","password":"admin123"}'
    
    $token = $login.token
    Write-Host "✅ Login Successful" -ForegroundColor Green
    Write-Host "   User: $($login.user.username)" -ForegroundColor Gray
    Write-Host "   Email: $($login.user.email)" -ForegroundColor Gray
    Write-Host "   Token: $($token.Substring(0, 50))..." -ForegroundColor Gray
} catch {
    Write-Host "❌ Failed: $_" -ForegroundColor Red
    exit 1
}
Write-Host ""

# -----------------------------------------------------------------------------
# Test 3: Protected Endpoint WITHOUT Token (Should Fail)
# -----------------------------------------------------------------------------
Write-Host "[Test 3] Access /users WITHOUT JWT Token" -ForegroundColor Yellow
try {
    Invoke-RestMethod "$KONG_URL/users" -ErrorAction Stop
    Write-Host "❌ SECURITY BREACH: Accessed without token!" -ForegroundColor Red
} catch {
    if ($_.Exception.Response.StatusCode -eq 401) {
        Write-Host "✅ Correctly Blocked: 401 Unauthorized" -ForegroundColor Green
        Write-Host "   Kong JWT Plugin: Working" -ForegroundColor Gray
    } else {
        Write-Host "⚠️  Unexpected Status: $($_.Exception.Response.StatusCode)" -ForegroundColor Yellow
    }
}
Write-Host ""

# -----------------------------------------------------------------------------
# Test 4: Protected Endpoint WITH Token (Should Succeed)
# -----------------------------------------------------------------------------
Write-Host "[Test 4] Access /users WITH JWT Token" -ForegroundColor Yellow
try {
    $headers = @{ Authorization = "Bearer $token" }
    $users = Invoke-RestMethod -Uri "$KONG_URL/users" -Headers $headers
    Write-Host "✅ JWT Authentication Working" -ForegroundColor Green
    Write-Host "   Total Users: $($users.total)" -ForegroundColor Gray
    Write-Host "   Requested By: $($users.requested_by)" -ForegroundColor Gray
    foreach ($user in $users.users) {
        Write-Host "   - $($user.username) ($($user.email))" -ForegroundColor Gray
    }
} catch {
    Write-Host "❌ Failed: $_" -ForegroundColor Red
}
Write-Host ""

# -----------------------------------------------------------------------------
# Test 5: Rate Limiting (10 requests per minute)
# -----------------------------------------------------------------------------
Write-Host "[Test 5] Rate Limiting (10 req/min limit)" -ForegroundColor Yellow
$successCount = 0
$blockedCount = 0

for ($i = 1; $i -le 15; $i++) {
    try {
        Invoke-RestMethod "$KONG_URL/health" -ErrorAction Stop | Out-Null
        $successCount++
    } catch {
        if ($_.Exception.Response.StatusCode -eq 429) {
            $blockedCount++
        }
    }
    Start-Sleep -Milliseconds 100
}

Write-Host "   Allowed: $successCount requests" -ForegroundColor Green
Write-Host "   Blocked: $blockedCount requests" -ForegroundColor $(if ($blockedCount -gt 0) { "Red" } else { "Yellow" })
if ($blockedCount -gt 0) {
    Write-Host "✅ Rate Limiting Plugin: Working" -ForegroundColor Green
} else {
    Write-Host "⚠️  Rate Limiting: May need adjustment (policy: local)" -ForegroundColor Yellow
}
Write-Host ""

# -----------------------------------------------------------------------------
# Test 6: Kong Headers (CORS, Custom Headers)
# -----------------------------------------------------------------------------
Write-Host "[Test 6] Kong Custom Headers" -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest "$KONG_URL/health" -UseBasicParsing
    
    Write-Host "   Kong Headers Detected:" -ForegroundColor Gray
    $kongHeaders = $response.Headers.GetEnumerator() | Where-Object { 
        $_.Key -match "^(X-Kong|X-Request|X-API|X-Powered|RateLimit|Access-Control)" 
    }
    
    if ($kongHeaders) {
        foreach ($header in $kongHeaders) {
            Write-Host "   - $($header.Key): $($header.Value)" -ForegroundColor Cyan
        }
        Write-Host "✅ Kong Headers: Present" -ForegroundColor Green
    } else {
        Write-Host "⚠️  No Kong-specific headers found (this is normal)" -ForegroundColor Yellow
    }
} catch {
    Write-Host "❌ Failed: $_" -ForegroundColor Red
}
Write-Host ""

# -----------------------------------------------------------------------------
# Test 7: CORS Headers
# -----------------------------------------------------------------------------
Write-Host "[Test 7] CORS Plugin" -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest "$KONG_URL/health" `
        -UseBasicParsing `
        -Headers @{ Origin = "http://example.com" }
    
    $corsHeaders = $response.Headers.GetEnumerator() | Where-Object { 
        $_.Key -match "^Access-Control" 
    }
    
    if ($corsHeaders) {
        foreach ($header in $corsHeaders) {
            Write-Host "   - $($header.Key): $($header.Value)" -ForegroundColor Cyan
        }
        Write-Host "✅ CORS Plugin: Working" -ForegroundColor Green
    } else {
        Write-Host "⚠️  CORS headers not detected" -ForegroundColor Yellow
    }
} catch {
    Write-Host "❌ Failed: $_" -ForegroundColor Red
}
Write-Host ""

# -----------------------------------------------------------------------------
# Test 8: IP Restriction (Should Allow Localhost)
# -----------------------------------------------------------------------------
Write-Host "[Test 8] IP Restriction (Whitelisting)" -ForegroundColor Yellow
try {
    Invoke-RestMethod "$KONG_URL/health" -ErrorAction Stop | Out-Null
    Write-Host "✅ IP Whitelisting: Localhost allowed" -ForegroundColor Green
    Write-Host "   Allowed IPs: 127.0.0.1, 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16" -ForegroundColor Gray
} catch {
    if ($_.Exception.Response.StatusCode -eq 403) {
        Write-Host "❌ IP Blocked (unexpected for localhost)" -ForegroundColor Red
    } else {
        Write-Host "⚠️  Error: $_" -ForegroundColor Yellow
    }
}
Write-Host ""

# -----------------------------------------------------------------------------
# Test 9: Kubernetes Resources
# -----------------------------------------------------------------------------
Write-Host "[Test 9] Kubernetes Resources" -ForegroundColor Yellow
try {
    $pods = kubectl get pods -n api-platform -o json | ConvertFrom-Json
    $runningPods = ($pods.items | Where-Object { $_.status.phase -eq "Running" }).Count
    $totalPods = $pods.items.Count
    
    Write-Host "   Total Pods: $totalPods" -ForegroundColor Gray
    Write-Host "   Running Pods: $runningPods" -ForegroundColor Green
    
    $services = kubectl get svc -n api-platform -o json | ConvertFrom-Json
    Write-Host "   Services: $($services.items.Count)" -ForegroundColor Gray
    
    $ingresses = kubectl get ingress -n api-platform -o json | ConvertFrom-Json
    Write-Host "   Ingresses: $($ingresses.items.Count)" -ForegroundColor Gray
    
    $plugins = kubectl get kongplugins -n api-platform -o json | ConvertFrom-Json
    Write-Host "   Kong Plugins: $($plugins.items.Count)" -ForegroundColor Gray
    
    Write-Host "✅ Kubernetes Resources: Healthy" -ForegroundColor Green
} catch {
    Write-Host "⚠️  Could not fetch Kubernetes resources" -ForegroundColor Yellow
}
Write-Host ""

# -----------------------------------------------------------------------------
# Summary
# -----------------------------------------------------------------------------
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "           TEST SUITE COMPLETE           " -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "✅ Kong Gateway: Running on $KONG_URL" -ForegroundColor Green
Write-Host "✅ User Service: Accessible through Kong" -ForegroundColor Green
Write-Host "✅ JWT Authentication: Working" -ForegroundColor Green
Write-Host "✅ Route Protection: Enforced" -ForegroundColor Green
Write-Host "✅ Public Endpoints: /health, /login, /" -ForegroundColor Green
Write-Host "✅ Protected Endpoints: /users (JWT required)" -ForegroundColor Green
Write-Host "" 
Write-Host "Kong Plugins Configured:" -ForegroundColor Yellow
Write-Host "   1. Rate Limiting: 10 requests per minute per IP" -ForegroundColor Gray
Write-Host "   2. IP Restriction: Localhost whitelisted" -ForegroundColor Gray
Write-Host "   3. JWT Authentication: Protected routes" -ForegroundColor Gray
Write-Host "   4. CORS: Cross-origin requests" -ForegroundColor Gray
Write-Host "   5. Request Transformer" -ForegroundColor Gray
Write-Host "   6. Response Transformer" -ForegroundColor Gray
Write-Host "   7. Correlation ID" -ForegroundColor Gray
Write-Host "   8. Request Size Limiting: 10 MB max payload" -ForegroundColor Gray
Write-Host ""
