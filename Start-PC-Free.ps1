param(
    [switch]$UseKvm
)
$ErrorActionPreference = "Stop"
Set-Location (Split-Path -Parent $MyInvocation.MyCommand.Path)

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    throw "Docker was not found. Install Docker Desktop and start it."
}
docker info | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "Docker daemon is unavailable. Start Docker Desktop and retry."
}
docker compose version | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "Docker Compose v2 is required."
}
if (-not (Test-Path ".env")) {
    Copy-Item ".env.example" ".env"
    Write-Host "Created .env. Edit WINDOWS_PASSWORD, then run this script again." -ForegroundColor Yellow
    exit 1
}
if ((Get-Content ".env" | Where-Object { $_ -match '^WINDOWS_PASSWORD=ChangeThisToALongUniquePassword$' }).Count -gt 0) {
    throw "Change the example WINDOWS_PASSWORD in .env before starting."
}

$composeArgs = @("-f", "docker-compose.yml")
if ($UseKvm) {
    $composeArgs += @("-f", "docker-compose.kvm.yml")
} else {
    Write-Host "Using QEMU software emulation. This is slower than KVM." -ForegroundColor Yellow
}
New-Item -ItemType Directory -Force -Path "data/windows", "data/shared" | Out-Null
docker compose @composeArgs config --quiet
if ($LASTEXITCODE -ne 0) { throw "Docker Compose configuration is invalid." }
docker compose @composeArgs up -d
if ($LASTEXITCODE -ne 0) { throw "PC-Free failed to start. Run: docker compose logs windows" }
docker compose @composeArgs ps
Write-Host ""
Write-Host "Open http://localhost:8006 when Windows finishes installing."
if ($UseKvm) { Write-Host "KVM acceleration requested. Confirm the Docker host exposes /dev/kvm." -ForegroundColor Cyan }
