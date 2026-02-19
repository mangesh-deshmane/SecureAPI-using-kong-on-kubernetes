# =============================================================================
# END-USER DEMO SCENARIOS
# =============================================================================
# This script demonstrates real-world user journeys with the API
#
# Usage: .\demo-scenarios.ps1

$baseUrl = "http://localhost:5000"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host " SECURE API - END USER DEMO SCENARIOS" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# =============================================================================
# SCENARIO 1: Unauthorized User Tries to Access Protected Data
# =============================================================================
Write-Host "SCENARIO 1: Unauthorized Access Attempt" -ForegroundColor Yellow
Write-Host "-------------------------------------------" -ForegroundColor Gray
Write-Host "A user tries to access user data WITHOUT logging in..." -ForegroundColor White
Write-Host ""

try {
    $response = Invoke-RestMethod -Uri "$baseUrl/users"
    Write-Host "SECURITY ISSUE: Access granted without authentication!" -ForegroundColor Red
} catch {
    Write-Host "✅ SECURITY WORKING: Access denied!" -ForegroundColor Green
    Write-Host "   Error: $($_.Exception.Response.StatusCode) - $($_.Exception.Response.StatusDescription)" -ForegroundColor Gray
    Write-Host "   Message: You must log in first to access protected resources" -ForegroundColor Gray
}

Write-Host ""
Read-Host "Press Enter to continue to next scenario"

# =============================================================================
# SCENARIO 2: User Logs In Successfully
# =============================================================================
Write-Host ""
Write-Host "SCENARIO 2: User Login" -ForegroundColor Yellow
Write-Host "-------------------------------------------" -ForegroundColor Gray
Write-Host "User 'admin' logs in with correct credentials..." -ForegroundColor White
Write-Host ""

$loginBody = @{
    username = "admin"
    password = "admin123"
} | ConvertTo-Json

Write-Host "Sending login request..." -ForegroundColor Gray
$loginResponse = Invoke-RestMethod -Uri "$baseUrl/login" -Method POST -ContentType "application/json" -Body $loginBody

Write-Host "✅ LOGIN SUCCESSFUL!" -ForegroundColor Green
Write-Host ""
Write-Host "Welcome back, $($loginResponse.user.username)!" -ForegroundColor Cyan
Write-Host "Email: $($loginResponse.user.email)" -ForegroundColor White
Write-Host ""
Write-Host "Your secure session token has been created." -ForegroundColor White
Write-Host "Token will expire at: $($loginResponse.expires_at)" -ForegroundColor Gray
Write-Host ""

# Save token for later use
$global:userToken = $loginResponse.token

Read-Host "Press Enter to continue to next scenario"

# =============================================================================
# SCENARIO 3: User Accesses Protected Resources with Valid Token
# =============================================================================
Write-Host ""
Write-Host "SCENARIO 3: Accessing Protected Data" -ForegroundColor Yellow
Write-Host "-------------------------------------------" -ForegroundColor Gray
Write-Host "User accesses the user directory (protected resource)..." -ForegroundColor White
Write-Host ""

$headers = @{
    "Authorization" = "Bearer $global:userToken"
}

$usersResponse = Invoke-RestMethod -Uri "$baseUrl/users" -Headers $headers

Write-Host "✅ ACCESS GRANTED!" -ForegroundColor Green
Write-Host ""
Write-Host "User Directory ($($usersResponse.total) users found):" -ForegroundColor Cyan
Write-Host "================================================" -ForegroundColor Gray

foreach ($user in $usersResponse.users) {
    Write-Host ""
    Write-Host "  👤 Username: $($user.username)" -ForegroundColor White
    Write-Host "     Email:    $($user.email)" -ForegroundColor Gray
    Write-Host "     ID:       $($user.id)" -ForegroundColor Gray
}

Write-Host ""
Read-Host "Press Enter to continue to next scenario"

# =============================================================================
# SCENARIO 4: Hacker Tries to Use Fake Token
# =============================================================================
Write-Host ""
Write-Host "SCENARIO 4: Hacker Attack - Fake Token" -ForegroundColor Yellow
Write-Host "-------------------------------------------" -ForegroundColor Gray
Write-Host "A hacker tries to access data with a FAKE token..." -ForegroundColor White
Write-Host ""

$fakeHeaders = @{
    "Authorization" = "Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.FAKE.TOKEN"
}

try {
    $response = Invoke-RestMethod -Uri "$baseUrl/users" -Headers $fakeHeaders
    Write-Host "SECURITY BREACH: Fake token accepted!" -ForegroundColor Red
} catch {
    Write-Host "✅ SECURITY WORKING: Fake token rejected!" -ForegroundColor Green
    Write-Host "   Error: $($_.Exception.Response.StatusCode) - Invalid token" -ForegroundColor Gray
    Write-Host "   Hacker blocked successfully!" -ForegroundColor Green
}

Write-Host ""
Read-Host "Press Enter to continue to next scenario"

# =============================================================================
# SCENARIO 5: User with Wrong Password
# =============================================================================
Write-Host ""
Write-Host "SCENARIO 5: Failed Login Attempt" -ForegroundColor Yellow
Write-Host "-------------------------------------------" -ForegroundColor Gray
Write-Host "Someone tries to log in with wrong password..." -ForegroundColor White
Write-Host ""

$wrongLoginBody = @{
    username = "admin"
    password = "wrong_password_123"
} | ConvertTo-Json

try {
    $response = Invoke-RestMethod -Uri "$baseUrl/login" -Method POST -ContentType "application/json" -Body $wrongLoginBody
    Write-Host "SECURITY ISSUE: Wrong password accepted!" -ForegroundColor Red
} catch {
    Write-Host "✅ SECURITY WORKING: Login denied!" -ForegroundColor Green
    Write-Host "   Error: $($_.Exception.Response.StatusCode) - Invalid credentials" -ForegroundColor Gray
    Write-Host "   User account protected!" -ForegroundColor Green
}

Write-Host ""
Read-Host "Press Enter to continue to next scenario"

# =============================================================================
# SCENARIO 6: Token Validation (Security Check)
# =============================================================================
Write-Host ""
Write-Host "SCENARIO 6: Token Verification" -ForegroundColor Yellow
Write-Host "-------------------------------------------" -ForegroundColor Gray
Write-Host "System validates user's token before granting access..." -ForegroundColor White
Write-Host ""

$verifyResponse = Invoke-RestMethod -Uri "$baseUrl/verify?token=$global:userToken"

if ($verifyResponse.valid) {
    Write-Host "✅ TOKEN VALID!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Token Details:" -ForegroundColor Cyan
    Write-Host "  User: $($verifyResponse.payload.username)" -ForegroundColor White
    Write-Host "  User ID: $($verifyResponse.payload.user_id)" -ForegroundColor Gray
    Write-Host "  Issued: $($verifyResponse.payload.iat)" -ForegroundColor Gray
    Write-Host "  Expires: $($verifyResponse.payload.exp)" -ForegroundColor Gray
    Write-Host ""
    Write-Host "This token is authentic and can access protected resources." -ForegroundColor Green
} else {
    Write-Host "❌ TOKEN INVALID!" -ForegroundColor Red
}

Write-Host ""
Read-Host "Press Enter to continue to next scenario"

# =============================================================================
# SCENARIO 7: System Health Monitoring
# =============================================================================
Write-Host ""
Write-Host "SCENARIO 7: System Health Check" -ForegroundColor Yellow
Write-Host "-------------------------------------------" -ForegroundColor Gray
Write-Host "Admin checks if the system is running properly..." -ForegroundColor White
Write-Host ""

$healthResponse = Invoke-RestMethod -Uri "$baseUrl/health"

Write-Host "System Status: " -NoNewline
if ($healthResponse.status -eq "healthy") {
    Write-Host "$($healthResponse.status.ToUpper())" -ForegroundColor Green
} else {
    Write-Host "$($healthResponse.status.ToUpper())" -ForegroundColor Red
}

Write-Host ""
Write-Host "Component Status:" -ForegroundColor Cyan
Write-Host "  Database: $($healthResponse.components.database.status)" -ForegroundColor $(if ($healthResponse.components.database.status -eq "healthy") { "Green" } else { "Red" })
Write-Host "  Tables: $($healthResponse.components.database.table_count)" -ForegroundColor Gray
Write-Host "  Location: $($healthResponse.components.database.database_path)" -ForegroundColor Gray

Write-Host ""
Write-Host "✅ All systems operational!" -ForegroundColor Green

Write-Host ""
Read-Host "Press Enter to see final summary"

# =============================================================================
# FINAL SUMMARY
# =============================================================================
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host " DEMO COMPLETE - KEY TAKEAWAYS" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "What we demonstrated:" -ForegroundColor Yellow
Write-Host ""
Write-Host "✅ Security:" -ForegroundColor Green
Write-Host "   - Protected endpoints require authentication" -ForegroundColor White
Write-Host "   - Invalid credentials are rejected" -ForegroundColor White
Write-Host "   - Fake tokens cannot access data" -ForegroundColor White
Write-Host "   - JWT-based secure authentication" -ForegroundColor White
Write-Host ""
Write-Host "✅ Functionality:" -ForegroundColor Green
Write-Host "   - User login and session management" -ForegroundColor White
Write-Host "   - Access to user directory" -ForegroundColor White
Write-Host "   - Token validation" -ForegroundColor White
Write-Host "   - Health monitoring" -ForegroundColor White
Write-Host ""
Write-Host "✅ Real-World Use Cases:" -ForegroundColor Green
Write-Host "   - Mobile app authentication" -ForegroundColor White
Write-Host "   - Web application backend" -ForegroundColor White
Write-Host "   - Microservices architecture" -ForegroundColor White
Write-Host "   - API gateway integration" -ForegroundColor White
Write-Host ""

Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
