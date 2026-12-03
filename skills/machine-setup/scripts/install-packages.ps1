# Installs the machine-setup packages on Windows with winget. Safe to re-run: installed packages are skipped.
#
# Usage (PowerShell):
#   powershell -ExecutionPolicy Bypass -File scripts\install-packages.ps1 [-Plan] [-Skip id1,id2]
#   -Plan  print one line per item, "<status><TAB><id><TAB><kind>", and install nothing.
#          status: installed | install
#   -Skip  winget package IDs to leave out of this run
param(
    [switch]$Plan,
    [string[]]$Skip = @()
)
$ErrorActionPreference = 'Stop'
# Under -File, "-Skip a,b" arrives as one string; split it.
$Skip = @($Skip | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })

$here = Split-Path -Parent $PSScriptRoot
$list = Get-Content (Join-Path $here 'packages\winget.json') -Raw | ConvertFrom-Json
$ids = $list.Sources[0].Packages | ForEach-Object { $_.PackageIdentifier } | Where-Object { $Skip -notcontains $_ }

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Error 'winget not found. Install "App Installer" from the Microsoft Store, then re-run.'
}

function Test-Installed([string]$id) {
    winget list --id $id --exact --accept-source-agreements *> $null
    return $LASTEXITCODE -eq 0
}

if ($Plan) {
    foreach ($id in $ids) {
        $status = if (Test-Installed $id) { 'installed' } else { 'install' }
        "$status`t$id`tpackage"
    }
    $status = if (Get-Command claude -ErrorAction SilentlyContinue) { 'installed' } else { 'install' }
    "$status`tClaude Code`tcli"
    exit 0
}

$failed = @()
foreach ($id in $ids) {
    if (Test-Installed $id) {
        Write-Host "==> $id already installed"
        continue
    }
    Write-Host "==> Installing $id"
    winget install --id $id --exact --silent --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) { $failed += $id }
}

# Pick up PATH changes from the installs without opening a new terminal.
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
            [Environment]::GetEnvironmentVariable('Path', 'User')

if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
    Write-Host '==> Installing Claude Code'
    Invoke-RestMethod https://claude.ai/install.ps1 | Invoke-Expression
}

if ($failed.Count -gt 0) {
    Write-Error ("Failed to install: " + ($failed -join ', '))
}
Write-Host '==> Packages done'
