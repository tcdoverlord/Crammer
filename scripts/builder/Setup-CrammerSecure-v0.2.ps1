# Secure setup phase 1: existing isolated Crammer demo only.
[CmdletBinding()]
param([ValidateSet('Plan','ConfigureAdmin')][string]$Action='Plan')
$ErrorActionPreference='Stop'
$launcher=Join-Path $PSScriptRoot 'Start-CrammerServer-v0.2.ps1'
if (!(Test-Path -LiteralPath $launcher -PathType Leaf)) { throw 'Extract both scripts into the same folder.' }
& $launcher -Action Plan
Write-Host 'Security: localhost only; no SSH or firewall changes; no Railway deployment.'
if ($Action -eq 'Plan') { return }
if ((Read-Host 'Type CONFIGURE to repair staging authentication and create the demo admin') -cne 'CONFIGURE') { return }
& {
# Windows PowerShell 5.1 - staging only
$ErrorActionPreference = 'Stop'
$root = 'D:\GitHub\Crammer-Beta2-Staging'
$file = Join-Path $root 'apps\backend\medusa-config.ts'
if (Get-NetTCPConnection -LocalPort 19010 -State Listen -ErrorAction SilentlyContinue) { throw 'Stop the demo backend on port 19010 first.' }
$source = [IO.File]::ReadAllText($file)
$old = @'
      ...((localMode || (productionMode && process.env.ENABLE_GOOGLE === '1')) ? [{ resolve: '@medusajs/medusa/auth', options: { providers: [
        { resolve: '@medusajs/medusa/auth-emailpass', id: 'emailpass' },
        { resolve: '@medusajs/medusa/auth-google', id: 'google', options: productionMode ? productionGoogleOptions() : crammerGoogleOptions() },
      ] } }] : []),
'@
$new = @'
      { resolve: '@medusajs/medusa/auth', options: { providers: [
        { resolve: '@medusajs/medusa/auth-emailpass', id: 'emailpass' },
        ...((localMode || (productionMode && process.env.ENABLE_GOOGLE === '1')) ? [
          { resolve: '@medusajs/medusa/auth-google', id: 'google', options: productionMode ? productionGoogleOptions() : crammerGoogleOptions() },
        ] : []),
      ] } },
'@
$normalized = $source.Replace("`r`n", "`n")
$old = $old.Replace("`r`n", "`n")
$new = $new.Replace("`r`n", "`n")
if ($normalized.Contains($new)) { Write-Host 'Already patched.'; return }
if ([regex]::Matches($normalized,[regex]::Escape($old)).Count -ne 1) { throw 'Expected authentication block not found exactly once. No files changed.' }
$backup = Join-Path 'D:\Backups\Crammer' ('Beta2-Auth-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0,8))
New-Item -ItemType Directory -Path $backup -Force | Out-Null
Copy-Item -LiteralPath $file -Destination (Join-Path $backup 'medusa-config.ts')
$updated = $normalized.Replace($old,$new)
if ($source.Contains("`r`n")) { $updated = $updated.Replace("`n", "`r`n") }
[IO.File]::WriteAllText($file,$updated,(New-Object System.Text.UTF8Encoding($false)))
Write-Host "Backup: $backup"
Write-Host 'PASS: Email/password provider explicitly registered in Redis-enabled mode. Google remains conditional.'
Write-Host 'Restart demo backend and verify admin login form. No database or deployment changed.'

}
& $launcher -Action Admin
Write-Host 'Next: run Start-CrammerServer-v0.2.ps1 -Action Backend and verify Admin login.'
