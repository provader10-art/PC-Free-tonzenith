$ErrorActionPreference = "Stop"
Set-Location (Split-Path -Parent $MyInvocation.MyCommand.Path)

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    throw "Docker was not found. Install Docker Desktop, start it, and run this script again."
}

docker compose version | Out-Null

if (-not (Test-Path ".env")) {
    Copy-Item ".env.example" ".env"
    Write-Host "Created .env. Edit WINDOWS_PASSWORD in that file, then run this script again." -ForegroundColor Yellow
    exit 1
}

$envLines = Get-Content ".env"
if ($envLines -match "^WINDOWS_PASSWORD=ChangeThisToALongUniquePassword$") {
    throw "Change the example WINDOWS_PASSWORD in .env before starting."
}

New-Item -ItemType Directory -Force -Path "data/windows", "data/shared" | Out-Null
docker compose config --quiet
docker compose up -d
docker compose ps

Write-Host ""
Write-Host "When Windows is ready, open http://localhost:8006"
Write-Host "View logs with: docker compose logs -f windows"
