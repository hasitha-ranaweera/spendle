$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($env:DATABASE_URL)) {
    throw "Set DATABASE_URL to the target PostgreSQL connection string before running this destructive reset."
}

if (-not (Get-Command psql -ErrorAction SilentlyContinue)) {
    throw "psql was not found. Install PostgreSQL command-line tools and ensure psql is on PATH."
}

function Invoke-Psql {
    param([string[]]$PsqlArguments)

    & psql @PsqlArguments
    if ($LASTEXITCODE -ne 0) {
        throw "psql failed with exit code $LASTEXITCODE. Database reset stopped."
    }
}

$migrationPath = Join-Path $PSScriptRoot "migrations\0001_initial.sql"

Write-Host "1. Wiping public schema..." -ForegroundColor Yellow
Invoke-Psql -PsqlArguments @(
    $env:DATABASE_URL,
    "-v", "ON_ERROR_STOP=1",
    "-c", "drop schema public cascade; create schema public; grant all on schema public to postgres; grant all on schema public to anon, authenticated, service_role;"
)

Write-Host "2. Running initial baseline migration..." -ForegroundColor Yellow
Invoke-Psql -PsqlArguments @(
    $env:DATABASE_URL,
    "-v", "ON_ERROR_STOP=1",
    "-f", $migrationPath
)

Write-Host "Database successfully reset!" -ForegroundColor Green
