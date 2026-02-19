# Secure API Platform - Comprehensive Verification
# This script tests all endpoints and functionality

$ErrorActionPreference = "Continue"
$baseUrl = "http://localhost:5000"

Write-Host ""
Write-Host "================================" -ForegroundColor Cyan
Write-Host " API VERIFICATION TESTS" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

# Test Counter
$passed = 0
$failed = 0

# Test 1: Root Endpoint
Write-Host "[Test 1] Root Endpoint" -ForegroundColor Yellow
try {
    $resp = Invoke-RestMethod -Uri "$baseUrl/"
    Write-Host "  SUCCESS - Service: $($resp.service) v$($resp.version)" -ForegroundColor Green
    $passed++
} catch {
    Write-Host "  FAILED - $($_.Exception.Message)" -ForegroundColor Red
    $failed++
}

# Test 2: Health Check
Write-Host "`n[Test 2] Health Check" -ForegroundColor Yellow
try {
    $resp = Invoke-RestMethod -Uri "$baseUrl/health"
    if ($resp.status -eq "healthy") {
        Write-Host "  SUCCESS - Status: $($resp.status)" -ForegroundColor Green
        Write-Host "  Database: $($resp.components.database.status)" -ForegroundColor Gray
        $passed++
    } else {
        Write-Host "  FAILED - Unhealthy status" -ForegroundColor Red
        $failed++
    }
} catch {
    Write-Host "  FAILED - $($_.Exception.Message)" -ForegroundColor Red
    $failed++
}

# Test 3: Login with Valid Credentials
Write-Host "`n[Test 3] Login with Valid Credentials" -ForegroundColor Yellow
try {
    $body = '{"username":"admin","password":"admin123"}'
    $resp = Invoke-RestMethod -Uri "$baseUrl/login" -Method POST -ContentType "application/json" -Body $body
    
    if ($resp.token) {
        $global:authToken = $resp.token
        Write-Host "  SUCCESS - Token received" -ForegroundColor Green
        Write-Host "  User: $($resp.user.username) Email: $($resp.user.email)" -ForegroundColor Gray
        $tokenPreview = $resp.token.Substring(0, [Math]::Min(40, $resp.token.Length))
        Write-Host "  Token preview: $tokenPreview..." -ForegroundColor Gray
        $passed++
    } else {
        Write-Host "  FAILED - No token in response" -ForegroundColor Red
        $failed++
    }
} catch {
    Write-Host "  FAILED - $($_.Exception.Message)" -ForegroundColor Red
    $failed++
}

# Test 4: Login with Invalid Credentials
Write-Host "`n[Test 4] Login with Invalid Credentials" -ForegroundColor Yellow
try {
    $body = '{"username":"admin","password":"wrongpassword"}'
    $resp = Invoke-RestMethod -Uri "$baseUrl/login" -Method POST -ContentType "application/json" -Body $body
    Write-Host "  FAILED - Should have rejected invalid credentials" -ForegroundColor Red
    $failed++
} catch {
    $statusCode = $_.Exception.Response.StatusCode.value__
    if ($statusCode -eq 401) {
        Write-Host "  SUCCESS - Correctly rejected with 401 Unauthorized" -ForegroundColor Green
        $passed++
    } else {
        Write-Host "  FAILED - Wrong status code: $statusCode" -ForegroundColor Red
        $failed++
    }
}

# Test 5: Verify Token
Write-Host "`n[Test 5] Verify Token Endpoint" -ForegroundColor Yellow
try {
    $resp = Invoke-RestMethod -Uri "$baseUrl/verify?token=$global:authToken"
    if ($resp.valid -eq $true) {
        Write-Host "  SUCCESS - Token is valid" -ForegroundColor Green
        Write-Host "  Username: $($resp.payload.username)" -ForegroundColor Gray
        Write-Host "  User ID: $($resp.payload.user_id)" -ForegroundColor Gray
        $passed++
    } else {
        Write-Host "  FAILED - Token marked as invalid" -ForegroundColor Red
        $failed++
    }
} catch {
    Write-Host "  FAILED - $($_.Exception.Message)" -ForegroundColor Red
    $failed++
}

# Test 6: Protected Endpoint WITH Token
Write-Host "`n[Test 6] Protected Endpoint WITH Valid Token" -ForegroundColor Yellow
try {
    $headers = @{ "Authorization" = "Bearer $global:authToken" }
    $resp = Invoke-RestMethod -Uri "$baseUrl/users" -Headers $headers
    
    if ($resp.users) {
        Write-Host "  SUCCESS - Retrieved $($resp.total) users" -ForegroundColor Green
        Write-Host "  Users:" -ForegroundColor Gray
        foreach ($user in $resp.users) {
            Write-Host "    - $($user.username) Email: $($user.email)" -ForegroundColor Gray
        }
        $passed++
    } else {
        Write-Host "  FAILED - No users in response" -ForegroundColor Red
        $failed++
    }
} catch {
    Write-Host "  FAILED - $($_.Exception.Message)" -ForegroundColor Red
    $failed++
}

# Test 7: Protected Endpoint WITHOUT Token
Write-Host "`n[Test 7] Protected Endpoint WITHOUT Token" -ForegroundColor Yellow
try {
    $resp = Invoke-RestMethod -Uri "$baseUrl/users"
    Write-Host "  FAILED - Should have rejected request without token" -ForegroundColor Red
    $failed++
} catch {
    $statusCode = $_.Exception.Response.StatusCode.value__
    if ($statusCode -eq 401) {
        Write-Host "  SUCCESS - Correctly rejected with 401 Unauthorized" -ForegroundColor Green
        $passed++
    } else {
        Write-Host "  FAILED - Wrong status code: $statusCode" -ForegroundColor Red
        $failed++
    }
}

# Test 8: Protected Endpoint WITH Invalid Token
Write-Host "`n[Test 8] Protected Endpoint WITH Invalid Token" -ForegroundColor Yellow
try {
    $headers = @{ "Authorization" = "Bearer invalid.token.here" }
    $resp = Invoke-RestMethod -Uri "$baseUrl/users" -Headers $headers
    Write-Host "  FAILED - Should have rejected invalid token" -ForegroundColor Red
    $failed++
} catch {
    $statusCode = $_.Exception.Response.StatusCode.value__
    if ($statusCode -eq 401) {
        Write-Host "  SUCCESS - Correctly rejected with 401 Unauthorized" -ForegroundColor Green
        $passed++
    } else {
        Write-Host "  FAILED - Wrong status code: $statusCode" -ForegroundColor Red
        $failed++
    }
}

# Test 9: Metrics Endpoint
Write-Host "`n[Test 9] Prometheus Metrics Endpoint" -ForegroundColor Yellow
try {
    $resp = Invoke-WebRequest -Uri "$baseUrl/metrics" -UseBasicParsing
    
    if ($resp.Content -match "http_requests_total" -and $resp.Content -match "login_attempts_total") {
        Write-Host "  SUCCESS - Metrics endpoint working" -ForegroundColor Green
        Write-Host "  Found: http_requests_total, login_attempts_total" -ForegroundColor Gray
        $passed++
    } else {
        Write-Host "  FAILED - Expected metrics not found" -ForegroundColor Red
        $failed++
    }
} catch {
    Write-Host "  FAILED - $($_.Exception.Message)" -ForegroundColor Red
    $failed++
}

# Test 10: Input Validation
Write-Host "`n[Test 10] Input Validation - Missing Required Fields" -ForegroundColor Yellow
try {
    $body = '{"username":"admin"}'
    $resp = Invoke-RestMethod -Uri "$baseUrl/login" -Method POST -ContentType "application/json" -Body $body
    Write-Host "  FAILED - Should have rejected missing password" -ForegroundColor Red
    $failed++
} catch {
    $statusCode = $_.Exception.Response.StatusCode.value__
    if ($statusCode -eq 400) {
        Write-Host "  SUCCESS - Correctly rejected with 400 Bad Request" -ForegroundColor Green
        $passed++
    } else {
        Write-Host "  FAILED - Wrong status code: $statusCode" -ForegroundColor Red
        $failed++
    }
}

# Test 11: Structured JSON Logging
Write-Host "`n[Test 11] Verify Structured JSON Logging" -ForegroundColor Yellow
try {
    $logs = docker logs user-service --tail 50 2>&1
    $jsonLogCount = ($logs | Select-String -Pattern '"timestamp"' -AllMatches).Matches.Count
    
    if ($jsonLogCount -gt 0) {
        Write-Host "  SUCCESS - Found $jsonLogCount structured JSON log entries" -ForegroundColor Green
        $passed++
    } else {
        Write-Host "  FAILED - No structured JSON logs found" -ForegroundColor Red
        $failed++
    }
} catch {
    Write-Host "  FAILED - $($_.Exception.Message)" -ForegroundColor Red
    $failed++
}

# Test 12: Database Functionality
Write-Host "`n[Test 12] Database Functionality" -ForegroundColor Yellow
try {
    $resp = Invoke-RestMethod -Uri "$baseUrl/health"
    
    if ($resp.components.database.status -eq "healthy") {
        Write-Host "  SUCCESS - Database is operational" -ForegroundColor Green
        Write-Host "  Tables: $($resp.components.database.table_count)" -ForegroundColor Gray
        Write-Host "  Path: $($resp.components.database.database_path)" -ForegroundColor Gray
        $passed++
    } else {
        Write-Host "  FAILED - Database is not healthy" -ForegroundColor Red
        $failed++
    }
} catch {
    Write-Host "  FAILED - $($_.Exception.Message)" -ForegroundColor Red
    $failed++
}

# Summary
Write-Host ""
Write-Host "================================" -ForegroundColor Cyan
Write-Host " TEST SUMMARY" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

$total = $passed + $failed
if ($total -gt 0) {
    $passRate = [math]::Round(($passed / $total) * 100, 1)
} else {
    $passRate = 0
}

Write-Host "Total Tests:  $total" -ForegroundColor White
Write-Host "Passed:       $passed" -ForegroundColor Green
Write-Host "Failed:       $failed" -ForegroundColor Red
Write-Host "Pass Rate:    $passRate%" -ForegroundColor $(if ($passRate -ge 90) { "Green" } elseif ($passRate -ge 70) { "Yellow" } else { "Red" })
Write-Host ""

if ($failed -eq 0) {
    Write-Host "All tests passed! Application is working perfectly!" -ForegroundColor Green
} elseif ($passRate -ge 70) {
    Write-Host "Most tests passed, but some issues detected." -ForegroundColor Yellow
} else {
    Write-Host "Multiple test failures. Application needs attention." -ForegroundColor Red
}

Write-Host ""
