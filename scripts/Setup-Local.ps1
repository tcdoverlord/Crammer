# First-time Windows setup. Existing projects should use Local.ps1 actions individually.
[CmdletBinding()]
param([switch]$SkipAdmin)
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
if (Test-Path -LiteralPath '.env.crammer.local') {
    throw 'This checkout is already initialized. Use scripts\Local.ps1 actions individually; do not rerun first-time setup.'
}
foreach ($cmd in @('node','npm.cmd','docker')) {
    if (!(Get-Command $cmd -ErrorAction SilentlyContinue)) { throw "Missing prerequisite: $cmd" }
}
$nodeVersion = & node --version
if ($LASTEXITCODE -ne 0 -or $nodeVersion -notmatch '^v(\d+)\.(\d+)\.(\d+)') { throw 'Cannot determine Node version.' }
if ([version]::new([int]$Matches[1],[int]$Matches[2],[int]$Matches[3]) -lt [version]'22.23.4') { throw 'Node >=22.23.4 required.' }
$pm = Get-Command pnpm.cmd -ErrorAction SilentlyContinue
if (!$pm) {
    & npm.cmd install -g pnpm@10.11.1
    if ($LASTEXITCODE -ne 0) { throw 'pnpm installation failed.' }
    $pm = Get-Command pnpm.cmd -ErrorAction SilentlyContinue
    if (!$pm) { throw 'Reopen PowerShell to refresh PATH and retry.' }
}
$v = & $pm.Source --version
if ($LASTEXITCODE -ne 0 -or "$v".Trim() -ne '10.11.1') { throw 'Use pnpm 10.11.1 (npm install -g pnpm@10.11.1) before continuing.' }
$launcher = Join-Path $PSScriptRoot 'Local.ps1'
foreach ($action in @('Prepare','Infra','Install','Migrate')) {
    Write-Host "=== $action ===" -ForegroundColor Cyan
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $launcher -Action $action
    if ($LASTEXITCODE -ne 0) { throw "Stopped at $action. Correct the error and resume with individual Local.ps1 actions; preserve secrets and volumes." }
}
if (!$SkipAdmin) {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $launcher -Action Admin
    if ($LASTEXITCODE -ne 0) { throw 'Admin creation failed. Retry Local.ps1 -Action Admin separately.' }
}
Write-Host 'Local setup complete. Next: run Local.ps1 -Action Backend in this terminal.' -ForegroundColor Green
Write-Host 'See docs/LOCAL-WINDOWS.md for Admin, key configuration and storefront steps.'
