# Stage only the original checkpoint source files and publication documentation.
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
$files = @(Get-Content -LiteralPath 'docs/PUBLIC-SOURCE-FILES.txt')
foreach ($file in $files) {
    if (!(Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing source file: $file" }
}
foreach ($file in $files) {
    & git add -- $file
    if ($LASTEXITCODE -ne 0) { throw "Could not stage: $file" }
}
$tracked = @(git ls-files)
if ($LASTEXITCODE -ne 0) { throw 'Cannot inspect staged files.' }
$unexpected = @($tracked | Where-Object { $_ -cnotin $files })
if ($unexpected.Count) { $unexpected; throw 'Unexpected tracked paths. Review before publishing.' }
Write-Host 'Source allowlist staged. Review staged content for secrets before committing.' -ForegroundColor Green
