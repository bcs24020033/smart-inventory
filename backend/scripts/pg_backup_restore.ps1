<#
.SYNOPSIS
  Safe Supabase PostgreSQL 17 Backup & Restore helper for Smart Inventory (Free Plan).
  Supabase Free tier does NOT include automatic daily backups or PITR; run this script
  on a schedule (or before schema migrations) using a direct Session connection (:5432).

.DESCRIPTION
  Reads DATABASE_URL strictly from environment variables (never hardcodes secrets).
  Requires PostgreSQL client tools (pg_dump / pg_restore) installed locally.

.EXAMPLE
  $env:DATABASE_URL = "postgresql://postgres.<ref>:<pw>@aws-0-<region>.pooler.supabase.com:5432/postgres?sslmode=require"
  .\backend\scripts\pg_backup_restore.ps1 -Action Backup

.EXAMPLE
  .\backend\scripts\pg_backup_restore.ps1 -Action Restore -BackupFile ".\backend\backups\smart_inventory_20261216_120000.dump"
#>

param(
  [Parameter(Mandatory = $true)]
  [ValidateSet('Backup', 'Restore')]
  [string]$Action,

  [string]$OutputDir = (Join-Path $PSScriptRoot '..\backups'),

  [string]$BackupFile = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($env:DATABASE_URL)) {
  throw 'DATABASE_URL environment variable is not set. Export your Supabase PostgreSQL URI with sslmode=require first.'
}

if ($env:DATABASE_URL -match 'sslmode=disable') {
  throw 'Refusing to run backup/restore with sslmode=disable. TLS (sslmode=require) is mandatory.'
}

if ($Action -eq 'Backup') {
  if (-not (Get-Command pg_dump -ErrorAction SilentlyContinue)) {
    throw 'pg_dump not found on PATH. Install PostgreSQL 17 client tools (https://www.postgresql.org/download/windows/).'
  }
  if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
  }
  $timestamp = (Get-Date).ToUniversalTime().ToString('yyyyMMdd_HHmmss')
  $targetFile = Join-Path $OutputDir "smart_inventory_$timestamp.dump"

  Write-Host "Creating compressed custom-format PostgreSQL backup -> $targetFile"
  & pg_dump --format=custom --no-owner --no-privileges --file="$targetFile" "$env:DATABASE_URL"
  if ($LASTEXITCODE -ne 0) {
    throw "pg_dump exited with code $LASTEXITCODE"
  }
  $hash = (Get-FileHash -Algorithm SHA256 -Path $targetFile).Hash
  Write-Host "Backup complete. SHA-256: $hash"
}
elseif ($Action -eq 'Restore') {
  if (-not (Get-Command pg_restore -ErrorAction SilentlyContinue)) {
    throw 'pg_restore not found on PATH. Install PostgreSQL 17 client tools.'
  }
  if ([string]::IsNullOrWhiteSpace($BackupFile) -or -not (Test-Path $BackupFile)) {
    throw "Backup file not found: $BackupFile"
  }
  Write-Host "Restoring PostgreSQL backup from $BackupFile (single transaction)..."
  & pg_restore --single-transaction --clean --if-exists --no-owner --no-privileges --dbname="$env:DATABASE_URL" "$BackupFile"
  if ($LASTEXITCODE -ne 0) {
    throw "pg_restore exited with code $LASTEXITCODE"
  }
  Write-Host "Restore completed cleanly."
}
