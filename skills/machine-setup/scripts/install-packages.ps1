# Installs the machine-setup packages on Windows with winget. Safe to re-run: installed packages are skipped.
# Run from PowerShell:  powershell -ExecutionPolicy Bypass -File scripts\install-packages.ps1
$ErrorActionPreference = 'Stop'

$here = Split-Path -Parent $PSScriptRoot
$list = Get-Content (Join-Path $here 'packages\winget.json') -Raw | ConvertFrom-Json

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Error 'winget not found. Install "App Installer" from the Microsoft Store, then re-run.'
}

$failed = @()
foreach ($pkg in $list.Sources[0].Packages) {
    $id = $pkg.PackageIdentifier
    winget list --id $id --exact --accept-source-agreements *> $null
    if ($LASTEXITCODE -eq 0) {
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
