<#
.SYNOPSIS
    Starts the local Smart Inventory technical demonstration stack
    (Fastify + SQLite Backend on port 4000 and React Web Admin on port 5173).

.DESCRIPTION
    Zero-secret developer convenience launcher for local technical demonstrations.
    Uses local SQLite persistence in backend/data/smart_inventory.db and never
    embeds credentials or production keys. For seeded demo user accounts, inspect
    backend/src/db/seed.js locally.

.EXAMPLE
    .\scripts\start_local_demo.ps1
    .\scripts\start_local_demo.ps1 -BackendOnly
#>
[CmdletBinding()]
param(
    [switch]$BackendOnly,
    [int]$BackendPort = 4000,
    [int]$WebPort = 5173
)

$ErrorActionPreference = 'Stop'

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$BackendDir  = Join-Path $ProjectRoot 'backend'
$WebAdminDir = Join-Path $ProjectRoot 'web_admin'

Write-Host '=== Smart Inventory — Local Demo Stack Launcher ===' -ForegroundColor Cyan
Write-Host "Project Root : $ProjectRoot"

if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    Write-Error 'Node.js is required on PATH to start the backend and web admin.'
    exit 1
}

if (-not (Test-Path (Join-Path $BackendDir 'node_modules'))) {
    Write-Error "Backend dependencies missing. Run 'npm install' inside $BackendDir first."
    exit 1
}

$backendListener = Get-NetTCPConnection -LocalPort $BackendPort -State Listen -ErrorAction SilentlyContinue
if ($backendListener) {
    Write-Warning "Port $BackendPort is already in use (PID $($backendListener[0].OwningProcess)). Stop the existing listener before launching."
    exit 1
}

Write-Host "Starting Backend API (Fastify + SQLite) on http://localhost:$BackendPort ..." -ForegroundColor Green
$backendProc = Start-Process -FilePath 'node' `
    -ArgumentList 'src/server.js' `
    -WorkingDirectory $BackendDir `
    -PassThru

Start-Sleep -Seconds 2

try {
    $health = Invoke-RestMethod -Uri "http://127.0.0.1:$BackendPort/api/v1/health" -TimeoutSec 5
    Write-Host "Backend Health OK: status=$($health.status), service=$($health.service)" -ForegroundColor Green
} catch {
    Write-Warning "Backend health check did not respond yet on port $BackendPort. Check backend window/logs."
}

$webProc = $null
if (-not $BackendOnly) {
    if (-not (Test-Path (Join-Path $WebAdminDir 'node_modules'))) {
        Write-Warning "Web Admin dependencies missing in $WebAdminDir. Skipping Web Admin startup."
    } else {
        Write-Host "Starting Web Admin (React + Vite) on http://localhost:$WebPort ..." -ForegroundColor Green
        $webProc = Start-Process -FilePath 'npm.cmd' `
            -ArgumentList @('run', 'dev', '--', '--port', "$WebPort") `
            -WorkingDirectory $WebAdminDir `
            -PassThru
    }
}

Write-Host ''
Write-Host 'Local Demo Endpoints:' -ForegroundColor Cyan
Write-Host "  Backend API (Host)     : http://localhost:$BackendPort/api/v1"
Write-Host "  Backend API (Emulator) : http://10.0.2.2:$BackendPort/api/v1"
if ($webProc) {
    Write-Host "  Web Admin Portal       : http://localhost:$WebPort"
}
Write-Host '  Demo Accounts          : See backend/src/db/seed.js (credentials intentionally omitted from scripts/docs)'
Write-Host ''
Write-Host 'Press Ctrl+C to stop launched processes, or close this window.' -ForegroundColor Yellow

try {
    Wait-Process -Id $backendProc.Id
} finally {
    if ($backendProc -and -not $backendProc.HasExited) {
        Stop-Process -Id $backendProc.Id -Force -ErrorAction SilentlyContinue
    }
    if ($webProc -and -not $webProc.HasExited) {
        Stop-Process -Id $webProc.Id -Force -ErrorAction SilentlyContinue
    }
    Write-Host 'Stopped local Smart Inventory demo services.' -ForegroundColor Cyan
}
