# =============================================================================
# Comprehensive Application Verification Script
# =============================================================================
# This script tests all API endpoints and functionality
#
# Usage: .\verify-app.ps1

Write-Host "`n" -NoNewline
Write-Host "╔════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║     Secure API Platform - Verification Tests              ║" -ForegroundColor Cyan
Write-Host "╚════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

$baseUrl = "http://localhost:5000"
$testsPassed = 0
$testsFailed = 0

# =============================================================================
# Test 1: Root Endpoint
# =============================================================================
Write-Host "Test 1: Root Endpoint" -ForegroundColor Yellow
try {
    $response = Invoke-RestMethod -Uri "$baseUrl/"
    Write-Host "  ✅ PASS - Service: $($response.service) v$($response.version)" -ForegroundColor Green
    $testsPassed++
} catch {
    Write-Host "  ❌ FAIL - $_" -ForegroundColor Red
    $testsFailed++
}

# =============================================================================
# Test 2: Health Check
# =============================================================================
Write-Host "`nTest 2: Health Check" -ForegroundColor Yellow
try {
    $response = Invoke-RestMethod -Uri "$baseUrl/health"
    if ($response.status -eq "healthy") {
        Write-Host "  ✅ PASS - Status: $($response.status)" -ForegroundColor Green
        Write-Host "     Database: $($response.components.database.status)" -ForegroundColor Gray
        $testsPassed++
    } else {
        Write-Host "  ❌ FAIL - Unhealthy status" -ForegroundColor Red
        $testsFailed++
    }
} catch {
    Write-Host "  ❌ FAIL - $_" -ForegroundColor Red
    $testsFailed++
}

# =============================================================================
# Test 3: Login with Valid Credentials
# =============================================================================
Write-Host "`nTest 3: Login - Valid Credentials" -ForegroundColor Yellow
try {
    $loginBody = @{
        username = "admin"
        password = "admin123"
    } | ConvertTo-Json
    
    $response = Invoke-RestMethod -Uri "$baseUrl/login" `
        -Method POST `
        -ContentType "application/json" `
        -Body $loginBody
    
    if ($response.token) {
        $global:token = $response.token
        Write-Host "  ✅ PASS - Token received" -ForegroundColor Green
        Write-Host "     User: $($response.user.username) ($($response.user.email))" -ForegroundColor Gray
        Write-Host "     Token (first 40 chars): $($response.token.Substring(0,40))..." -ForegroundColor Gray
        $testsPassed++
    } else {
        Write-Host "  ❌ FAIL - No token in response" -ForegroundColor Red
        $testsFailed++
    }
} catch {
    Write-Host "  ❌ FAIL - $_" -ForegroundColor Red
    $testsFailed++
}

# =============================================================================
# Test 4: Login with Invalid Credentials
# =============================================================================
Write-Host "`nTest 4: Login - Invalid Credentials - Should Fail" -ForegroundColor Yellow
try {
    $loginBody = @{
        username = "admin"
        password = "wrongpassword"
    } | ConvertTo-Json
    
    $response = Invoke-RestMethod -Uri "$baseUrl/login" `
        -Method POST `
        -ContentType "application/json" `
        -Body $loginBody
    
    Write-Host "  ❌ FAIL - Should have rejected invalid credentials" -ForegroundColor Red
    $testsFailed++
} catch {
    if ($_.Exception.Response.StatusCode -eq 401) {
        Write-Host "  ✅ PASS - Correctly rejected invalid credentials (401)" -ForegroundColor Green
        $testsPassed++
    } else {
        Write-Host "  ❌ FAIL - Unexpected error: $_" -ForegroundColor Red
        $testsFailed++
    }
}

# =============================================================================
# Test 5: Verify Token
# =============================================================================
Write-Host "`nTest 5: Verify Token Endpoint" -ForegroundColor Yellow
try {
    $response = Invoke-RestMethod -Uri "$baseUrl/verify?token=$global:token"
    if ($response.valid -eq $true) {
        Write-Host "  ✅ PASS - Token is valid" -ForegroundColor Green
        Write-Host "     Username: $($response.payload.username)" -ForegroundColor Gray
        Write-Host "     User ID: $($response.payload.user_id)" -ForegroundColor Gray
        $testsPassed++
    } else {
        Write-Host "  ❌ FAIL - Token marked as invalid" -ForegroundColor Red
        $testsFailed++
    }
} catch {
    Write-Host "  ❌ FAIL - $_" -ForegroundColor Red
    $testsFailed++
}

# =============================================================================
# Test 6: Protected Endpoint WITH Valid Token
# =============================================================================
Write-Host "`nTest 6: Protected Endpoint /users - With Valid Token" -ForegroundColor Yellow
try {
    $headers = @{
        "Authorization" = "Bearer $global:token"
    }
    
    $response = Invoke-RestMethod -Uri "$baseUrl/users" -Headers $headers
    
    if ($response.users) {
        Write-Host "  ✅ PASS - Retrieved $($response.total) users" -ForegroundColor Green
        Write-Host "     Users:" -ForegroundColor Gray
        foreach ($user in $response.users) {
            Write-Host "       - $($user.username) ($($user.email))" -ForegroundColor Gray
        }
        $testsPassed++
    } else {
        Write-Host "  ❌ FAIL - No users in response" -ForegroundColor Red
        $testsFailed++
    }
} catch {
    Write-Host "  ❌ FAIL - $_" -ForegroundColor Red
    $testsFailed++
}

# =============================================================================
# Test 7: Protected Endpoint WITHOUT Token (Should Fail)
# =============================================================================
Write-Host "`nTest 7: Protected Endpoint /users - Without Token - Should Fail" -ForegroundColor Yellow
try {
    $response = Invoke-RestMethod -Uri "$baseUrl/users"
    Write-Host "  ❌ FAIL - Should have rejected request without token" -ForegroundColor Red
    $testsFailed++
} catch {
    if ($_.Exception.Response.StatusCode -eq 401) {
        Write-Host "  ✅ PASS - Correctly rejected request without token (401)" -ForegroundColor Green
        $testsPassed++
    } else {
        Write-Host "  ❌ FAIL - Unexpected error: $_" -ForegroundColor Red
        $testsFailed++
    }
}

# =============================================================================
# Test 8: Protected Endpoint WITH Invalid Token (Should Fail)
# =============================================================================
Write-Host "`nTest 8: Protected Endpoint /users - With Invalid Token - Should Fail" -ForegroundColor Yellow
try {
    $headers = @{
        "Authorization" = "Bearer invalid.token.here"
    }
    
    $response = Invoke-RestMethod -Uri "$baseUrl/users" -Headers $headers
    Write-Host "  ❌ FAIL - Should have rejected invalid token" -ForegroundColor Red
    $testsFailed++
} catch {
    if ($_.Exception.Response.StatusCode -eq 401) {
        Write-Host "  ✅ PASS - Correctly rejected invalid token (401)" -ForegroundColor Green
        $testsPassed++
    } else {
        Write-Host "  ❌ FAIL - Unexpected error: $_" -ForegroundColor Red
        $testsFailed++
    }
}

# =============================================================================
# Test 9: Prometheus Metrics Endpoint
# =============================================================================
Write-Host "`nTest 9: Prometheus Metrics Endpoint" -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest -Uri "$baseUrl/metrics" -UseBasicParsing
    
    if ($response.Content -match "http_requests_total" -and 
        $response.Content -match "login_attempts_total") {
        Write-Host "  ✅ PASS - Metrics endpoint working" -ForegroundColor Green
        
        # Parse some metrics
        $requestsTotal = ($response.Content | Select-String -Pattern 'http_requests_total\{.*\} (\d+)' -AllMatches).Matches | Select-Object -First 1
        if ($requestsTotal) {
            Write-Host "     Sample metric found: http_requests_total" -ForegroundColor Gray
        }
        $testsPassed++
    } else {
        Write-Host "  ❌ FAIL - Metrics format incorrect" -ForegroundColor Red
        $testsFailed++
    }
} catch {
    Write-Host "  ❌ FAIL - $_" -ForegroundColor Red
    $testsFailed++
}

# =============================================================================
# Test 10: Input Validation (Missing Fields)
# =============================================================================
Write-Host "`nTest 10: Input Validation - Missing Required Fields - Should Fail" -ForegroundColor Yellow
try {
    $invalidBody = @{
        username = "admin"
        # Missing password
    } | ConvertTo-Json
    
    $response = Invoke-RestMethod -Uri "$baseUrl/login" `
        -Method POST `
        -ContentType "application/json" `
        -Body $invalidBody
    
    Write-Host "  ❌ FAIL - Should have rejected request with missing fields" -ForegroundColor Red
    $testsFailed++
} catch {
    if ($_.Exception.Response.StatusCode -eq 400) {
        Write-Host "  ✅ PASS - Correctly rejected missing fields (400)" -ForegroundColor Green
        $testsPassed++
    } else {
        Write-Host "  ❌ FAIL - Unexpected status code" -ForegroundColor Red
        $testsFailed++
    }
}

# =============================================================================
# Test 11: Check Structured Logging
# =============================================================================
Write-Host "`nTest 11: Verify Structured JSON Logging" -ForegroundColor Yellow
try {
    $logs = docker logs user-service --tail 50 2>&1
    
    # Check if logs contain JSON structure
    $jsonLogCount = ($logs | Select-String -Pattern '"timestamp":.*"level":.*"message":' -AllMatches).Matches.Count
    
    if ($jsonLogCount -gt 0) {
        Write-Host "  ✅ PASS - Found $jsonLogCount structured JSON log entries" -ForegroundColor Green
        $testsPassed++
    } else {
        Write-Host "  ❌ FAIL - No structured JSON logs found" -ForegroundColor Red
        $testsFailed++
    }
} catch {
    Write-Host "  ❌ FAIL - $_" -ForegroundColor Red
    $testsFailed++
}

# =============================================================================
# Test 12: Check Database Functionality
# =============================================================================
Write-Host "`nTest 12: Database Functionality - via Health Check" -ForegroundColor Yellow
try {
    $response = Invoke-RestMethod -Uri "$baseUrl/health"
    
    if ($response.components.database.status -eq "healthy") {
        Write-Host "  ✅ PASS - Database is operational" -ForegroundColor Green
        Write-Host "     Tables: $($response.components.database.table_count)" -ForegroundColor Gray
        Write-Host "     Path: $($response.components.database.database_path)" -ForegroundColor Gray
        $testsPassed++
    } else {
        Write-Host "  ❌ FAIL - Database is not healthy" -ForegroundColor Red
        $testsFailed++
    }
} catch {
    Write-Host "  ❌ FAIL - $_" -ForegroundColor Red
    $testsFailed++
}

# =============================================================================
# Summary
# =============================================================================
Write-Host "`n" -NoNewline
Write-Host "╔════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║                    TEST SUMMARY                            ║" -ForegroundColor Cyan
Write-Host "╚════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan

$totalTests = $testsPassed + $testsFailed

if ($totalTests -gt 0) {
    $passRate = [math]::Round(($testsPassed / $totalTests) * 100, 1)
} else {
    $passRate = 0
}

Write-Host "`nTotal Tests:  $totalTests" -ForegroundColor White
Write-Host "Passed:       " -NoNewline
Write-Host "$testsPassed" -ForegroundColor Green
Write-Host "Failed:       " -NoNewline
Write-Host "$testsFailed" -ForegroundColor Red
Write-Host "Pass Rate:    " -NoNewline

if ($passRate -ge 90) {
    Write-Host "$passRate%" -ForegroundColor Green
} elseif ($passRate -ge 70) {
    Write-Host "$passRate%" -ForegroundColor Yellow
} else {
    Write-Host "$passRate%" -ForegroundColor Red
}

Write-Host ""

if ($testsFailed -eq 0) {
    Write-Host "🎉 All tests passed! Application is working perfectly!" -ForegroundColor Green
} elseif ($passRate -ge 70) {
    Write-Host "⚠️  Most tests passed, but some issues detected." -ForegroundColor Yellow
} else {
    Write-Host "❌ Multiple test failures. Application needs attention." -ForegroundColor Red
}

Write-Host ""

# Exit with appropriate code
exit $testsFailed
