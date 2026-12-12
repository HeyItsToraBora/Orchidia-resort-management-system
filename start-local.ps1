# Starts Orchidia on this PC without Docker, using the Go, Node.js and PostgreSQL installed here.
# Opens three windows (API, admin portal, mobile preview) and your browser.
# Run it through start-local.bat (double-click).

# Continue: native tools (go, psql, npm) write progress to stderr, which Windows PowerShell 5.1
# would otherwise treat as fatal. Every step checks its own exit code instead.
$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$logDir = Join-Path $root '.local'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null

function Fail($msg) {
    Write-Host ''
    Write-Host $msg -ForegroundColor Red
    Read-Host 'Press Enter to close'
    exit 1
}

function Find-Tool($name, $globs) {
    $cmd = Get-Command $name -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    foreach ($g in $globs) {
        $hit = Get-ChildItem -Path $g -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1
        if ($hit) { return $hit.FullName }
    }
    return $null
}

# ---- 1. Tools ----
Write-Host 'Checking tools...' -ForegroundColor Cyan
$go = Find-Tool 'go' @('C:\Program Files\Go\bin\go.exe', "$env:USERPROFILE\go\bin\go.exe", "$env:USERPROFILE\sdk\go*\bin\go.exe")
$npm = Find-Tool 'npm.cmd' @('C:\Program Files\nodejs\npm.cmd')
$psql = Find-Tool 'psql' @('C:\Program Files\PostgreSQL\*\bin\psql.exe')
if (-not $go)   { Start-Process 'https://go.dev/dl/'; Fail 'Go is not installed. The download page is open: install it, then run start-local.bat again.' }
if (-not $npm)  { Start-Process 'https://nodejs.org/'; Fail 'Node.js is not installed. Install the LTS version, then run start-local.bat again.' }
if (-not $psql) { Fail 'PostgreSQL (psql) was not found in C:\Program Files\PostgreSQL. Install PostgreSQL, then run start-local.bat again.' }
Write-Host "  go:   $go"
Write-Host "  npm:  $npm"
Write-Host "  psql: $psql"

# ---- 2. Database ----
$dbUrl = 'postgres://orchidia:orchidia@localhost:5432/orchidia?sslmode=disable'
$env:PGPASSWORD = 'orchidia'
& $psql -w -h localhost -U orchidia -d orchidia -tAc 'select 1' 2>$null | Out-Null
$dbReady = ($LASTEXITCODE -eq 0)
Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue

if (-not $dbReady) {
    Write-Host ''
    Write-Host 'First run: creating the "orchidia" database in your PostgreSQL.' -ForegroundColor Cyan
    Write-Host 'Enter the password of the "postgres" user (the one you chose when installing PostgreSQL).'
    Write-Host 'It is used once, only on this PC, and is not saved.'
    $secure = Read-Host 'postgres password' -AsSecureString
    $env:PGPASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure))
    $sql = @"
DO `$`$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'orchidia') THEN
    CREATE ROLE orchidia LOGIN PASSWORD 'orchidia';
  END IF;
END `$`$;
"@
    & $psql -w -h localhost -U postgres -d postgres -v ON_ERROR_STOP=1 -c $sql
    if ($LASTEXITCODE -ne 0) { Remove-Item Env:PGPASSWORD; Fail 'Could not connect as "postgres". Check the password and that the PostgreSQL service is running.' }
    $exists = & $psql -w -h localhost -U postgres -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname = 'orchidia'"
    if (-not $exists) {
        & $psql -w -h localhost -U postgres -d postgres -v ON_ERROR_STOP=1 -c 'CREATE DATABASE orchidia OWNER orchidia'
        if ($LASTEXITCODE -ne 0) { Remove-Item Env:PGPASSWORD; Fail 'Could not create the orchidia database.' }
    }
    Remove-Item Env:PGPASSWORD
    Write-Host 'Database ready.' -ForegroundColor Green
}

# ---- 3. Shared settings for the API (local development only) ----
$env:APP_ENV = 'development'
$env:DATABASE_URL = $dbUrl
$env:MIGRATIONS_DIR = Join-Path $root 'DB\migrations'
$env:JWT_SECRET = 'dev-only-secret-dev-only-secret-dev-only'
$env:CORS_ORIGINS = 'http://localhost:5173,http://localhost:8081'
$env:MAIL_PROVIDER = 'console'
$env:AUTO_MIGRATE = 'true'
$env:WEB_URL = 'http://localhost:5173'
$env:UPLOAD_DIR = Join-Path $root '.local\uploads'

# ---- 4. Migrate and load demo data ----
Write-Host ''
Write-Host 'Preparing the database and demo data (the first run downloads Go packages)...' -ForegroundColor Cyan
Push-Location (Join-Path $root 'Backend')
& $go run ./cmd/orchidia seed-demo
$seedOk = ($LASTEXITCODE -eq 0)
Pop-Location
if (-not $seedOk) { Fail 'Preparing the database failed. Scroll up for the error.' }

# ---- 5. Start the three services, each in its own window ----
$apiLog = Join-Path $logDir 'api.log'
$backend = Join-Path $root 'Backend'
$web = Join-Path $root 'Web front'
$mobile = Join-Path $root 'Mobile front'

Write-Host ''
Write-Host 'Starting the API, admin portal and mobile preview in new windows...' -ForegroundColor Cyan
Start-Process powershell -WorkingDirectory $backend -ArgumentList @(
    '-NoExit', '-Command',
    "`$host.UI.RawUI.WindowTitle = 'Orchidia API'; & '$go' run ./cmd/orchidia serve 2>&1 | Tee-Object -FilePath '$apiLog'"
)
Start-Process powershell -WorkingDirectory $web -ArgumentList @(
    '-NoExit', '-Command',
    "`$host.UI.RawUI.WindowTitle = 'Orchidia admin portal'; `$env:VITE_API_URL = 'http://localhost:8080/api/v1'; npm install; npx vite --port 5173 --strictPort"
)
Start-Process powershell -WorkingDirectory $mobile -ArgumentList @(
    '-NoExit', '-Command',
    "`$host.UI.RawUI.WindowTitle = 'Orchidia mobile preview'; npm install; npm install --no-save react-dom@19.3.0 react-native-web@^0.21.4 @expo/metro-runtime@~58.0.19; `$env:EXPO_PUBLIC_API_URL = 'http://localhost:8080/api/v1'; `$env:EXPO_PUBLIC_WEB_URL = 'http://localhost:5173'; npx expo start --web --port 8081"
)

# ---- 6. Wait for the API, then open the browser ----
Write-Host 'Waiting for the API on http://localhost:8080 ...'
$ok = $false
for ($i = 0; $i -lt 150; $i++) {
    try {
        $r = Invoke-RestMethod -Uri 'http://localhost:8080/api/v1/health' -TimeoutSec 2
        if ($r.status -eq 'ok') { $ok = $true; break }
    } catch { }
    Start-Sleep -Seconds 2
}
if (-not $ok) { Fail 'The API did not start. Look at the "Orchidia API" window for the error.' }

Write-Host 'Waiting for the admin portal on http://localhost:5173 ...'
for ($i = 0; $i -lt 150; $i++) {
    try { Invoke-WebRequest -Uri 'http://localhost:5173' -UseBasicParsing -TimeoutSec 2 | Out-Null; break } catch { Start-Sleep -Seconds 2 }
}
Start-Process 'http://localhost:5173'
Start-Process 'http://localhost:8081'

Write-Host ''
Write-Host 'Orchidia is running.' -ForegroundColor Green
Write-Host '  Admin portal:        http://localhost:5173   login: admin / orchidia-demo-123'
Write-Host '  Mobile app preview:  http://localhost:8081   (first load compiles the app; refresh after a minute if blank)'
Write-Host '  Residents to try:    khaled@example.com, omar@example.com, mona@example.com (tenant: sameh@example.com)'
Write-Host '  Gate guards:         gate1 / gate1-demo-123 (entry), gate2 / gate2-demo-123 (exit)'
Write-Host '  Sign-in codes:       double-click show-codes.bat'
Write-Host '  To stop:             close the three Orchidia windows'
Write-Host ''
Read-Host 'Press Enter to close this window (the app keeps running)'
