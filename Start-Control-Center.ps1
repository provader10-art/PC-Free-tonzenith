$ErrorActionPreference = "Stop"
Set-Location (Split-Path -Parent $MyInvocation.MyCommand.Path)
$python = Get-Command python -ErrorAction SilentlyContinue
if (-not $python) { $python = Get-Command py -ErrorAction SilentlyContinue }
if (-not $python) { throw "Python 3 was not found. Install Python 3, then run this script again." }
Write-Host "Starting PC-Free Control Center at http://localhost:8765" -ForegroundColor Cyan
if ($python.Name -eq "py") { & py -3 control-center/server.py } else { & python control-center/server.py }
