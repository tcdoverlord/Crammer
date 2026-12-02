[CmdletBinding()]
param([Parameter(Mandatory=$true)][ValidateSet('Prepare','Infra','Install','Migrate','Admin','Backend','ConfigureStorefront','Storefront','Status','StopInfra')][string]$Action)
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
$root = (Get-Location).Path
$secretFile = Join-Path $root '.env.crammer.local'
$backendFile = Join-Path $root 'apps\backend\.env'
$storeFile = Join-Path $root 'apps\storefront\.env.local'
function Run-Checked {
    param([string]$Program, [string[]]$Arguments)
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Program exited with code $LASTEXITCODE. Stop and review the output." }
}
function New-Secret {
    $bytes = New-Object byte[] 32
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
    return ([BitConverter]::ToString($bytes).Replace('-','').ToLowerInvariant())
}
function Read-Settings([string]$Path) {
    if (!(Test-Path -LiteralPath $Path -PathType Leaf)) { throw 'Local settings missing. Run Prepare first.' }
    $map = @{}
    foreach ($line in Get-Content -LiteralPath $Path) {
        if ($line -match '^\s*(#|$)') { continue }
        if ($line -notmatch '^([A-Z_][A-Z0-9_]*)=(.*)$') { throw "Invalid local settings format in $Path" }
        if ($map.ContainsKey($Matches[1])) { throw "Duplicate local settings key in $Path" }
        $map[$Matches[1]] = $Matches[2]
    }
    return $map
}
function Get-Pnpm {
    $cmd = Get-Command pnpm.cmd -ErrorAction SilentlyContinue
    if (!$cmd) { throw 'Install pnpm first: npm install -g pnpm@10.11.1' }
    $version = & $cmd.Source --version
    if ($LASTEXITCODE -ne 0 -or "$version".Trim() -ne '10.11.1') { throw 'Expected pnpm 10.11.1; check PATH and package manager version.' }
    return $cmd.Source
}
function Assert-LocalDocker {
    if ($env:DOCKER_HOST) { throw 'DOCKER_HOST is set. Open a clean local Docker Desktop terminal.' }
    $ctx = & docker context show
    if ($LASTEXITCODE -ne 0) { throw 'Docker context unavailable.' }
    $endpoint = & docker context inspect $ctx --format '{{.Endpoints.docker.Host}}'
    if ($LASTEXITCODE -ne 0 -or $endpoint -notmatch '^npipe://') { throw 'This Windows setup requires a local Docker Desktop named-pipe context.' }
    $os = & docker info --format '{{.OSType}}'
    if ($LASTEXITCODE -ne 0 -or $os -ne 'linux') { throw 'Start Docker Desktop using Linux containers.' }
}
function Invoke-Compose([string[]]$More) {
    Assert-LocalDocker
    Run-Checked 'docker' (@('compose','--project-name','crammer-test','--env-file',$secretFile,'-f','compose.local.yml') + $More)
}
function Assert-PortFree([int]$Port) {
    if (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue) { throw "Port $Port is already listening. Do not stop another project automatically." }
}
function Apply-Settings($map) {
    foreach ($key in $map.Keys) { [Environment]::SetEnvironmentVariable($key,[string]$map[$key],'Process') }
}
if ($Action -eq 'Prepare') {
    $node = & node --version
    if ($LASTEXITCODE -ne 0 -or $node -notmatch '^v(\d+)\.(\d+)\.(\d+)') { throw 'Node.js version check failed.' }
    $ver = [version]::new([int]$Matches[1],[int]$Matches[2],[int]$Matches[3])
    if ($ver -lt [version]'22.23.4') { throw 'Node >=22.23.4 is required (Node 24 LTS recommended).' }
    $null = Get-Pnpm
    Assert-LocalDocker
    if (!(Test-Path -LiteralPath $secretFile)) {
        if ((Test-Path -LiteralPath $backendFile) -or (Test-Path -LiteralPath $storeFile)) { throw 'Existing app environment files found. Back them up and review before initializing Crammer.' }
        # Never regenerate secrets over an existing Compose volume.
        $volumes = & docker volume ls --filter 'label=com.docker.compose.project=crammer-test' --format '{{.Name}}'
        if ($LASTEXITCODE -ne 0 -or $volumes) { throw 'Existing Crammer Docker volumes detected without local secrets. Recover the original local settings first.' }
        @("CRAMMER_DB_PASSWORD=$(New-Secret)","CRAMMER_REDIS_PASSWORD=$(New-Secret)","CRAMMER_JWT_SECRET=$(New-Secret)","CRAMMER_COOKIE_SECRET=$(New-Secret)") | Set-Content -LiteralPath $secretFile -Encoding ASCII
    }
}
$secrets = Read-Settings $secretFile
foreach ($key in @('CRAMMER_DB_PASSWORD','CRAMMER_REDIS_PASSWORD','CRAMMER_JWT_SECRET','CRAMMER_COOKIE_SECRET')) {
    if ($secrets[$key] -notmatch '^[0-9a-f]{64}$') { throw 'Invalid or missing generated local secret. Do not substitute production values.' }
}
# Override inherited variables only in this script process, never globally.
foreach ($key in @('CRAMMER_DB_PASSWORD','CRAMMER_REDIS_PASSWORD')) { [Environment]::SetEnvironmentVariable($key,$secrets[$key],'Process') }
$db = "postgresql://crammer:$($secrets.CRAMMER_DB_PASSWORD)@127.0.0.1:55433/crammer_test"
$redis = "redis://:$($secrets.CRAMMER_REDIS_PASSWORD)@127.0.0.1:56380"
$backend = @{
    CRAMMER_LOCAL='1'; NODE_ENV='development'; DATABASE_URL=$db; DB_NAME='crammer_test'; REDIS_URL=$redis
    JWT_SECRET=$secrets.CRAMMER_JWT_SECRET; COOKIE_SECRET=$secrets.CRAMMER_COOKIE_SECRET
    STORE_CORS='http://127.0.0.1:18001,http://localhost:18001'; ADMIN_CORS='http://127.0.0.1:19001,http://localhost:19001'
    AUTH_CORS='http://127.0.0.1:18001,http://localhost:18001,http://127.0.0.1:19001,http://localhost:19001'
    MEDUSA_WORKER_MODE='shared'; HOST='127.0.0.1'; PORT='19001'
}
$store = @{
    CRAMMER_LOCAL='1'; NODE_ENV='development'; NEXT_PUBLIC_MEDUSA_BACKEND_URL='http://127.0.0.1:19001'
    NEXT_PUBLIC_BASE_URL='http://127.0.0.1:18001'; NEXT_PUBLIC_DEFAULT_REGION='us'
    NEXT_PUBLIC_MEDUSA_PUBLISHABLE_KEY=''; NEXT_PUBLIC_STRIPE_KEY=''; NEXT_PUBLIC_MEDUSA_PAYMENTS_PUBLISHABLE_KEY=''
    NEXT_PUBLIC_ADYEN_CLIENT_KEY=''; NEXT_PUBLIC_ADYEN_ENVIRONMENT='test'
}
if ($Action -eq 'Prepare') {
    if (!(Test-Path -LiteralPath $backendFile)) { $backend.Keys | Sort-Object | ForEach-Object { "$_=$($backend[$_])" } | Set-Content -LiteralPath $backendFile -Encoding ASCII }
    if (!(Test-Path -LiteralPath $storeFile)) { $store.Keys | Sort-Object | ForEach-Object { "$_=$($store[$_])" } | Set-Content -LiteralPath $storeFile -Encoding ASCII }
}
$actualBackend = Read-Settings $backendFile
$actualStore = Read-Settings $storeFile
foreach ($key in $backend.Keys) {
    if (!$actualBackend.ContainsKey($key) -or $actualBackend[$key] -cne $backend[$key]) { throw "Backend setting $key differs from the isolated foundation. Review; no changes made." }
}
foreach ($key in $store.Keys) {
    if ($key -eq 'NEXT_PUBLIC_MEDUSA_PUBLISHABLE_KEY') { continue }
    if ($key -eq 'NEXT_PUBLIC_STRIPE_KEY' -and $actualStore[$key] -cmatch '^pk_test_[A-Za-z0-9]+$') { continue }
    if (!$actualStore.ContainsKey($key) -or $actualStore[$key] -cne $store[$key]) { throw "Storefront setting $key differs from the isolated foundation. Review; no changes made." }
}
# Refuse unexpected entries instead of loading third-party secrets into this foundation.
foreach ($key in $actualBackend.Keys) { if (!$backend.ContainsKey($key)) { throw "Unexpected backend setting: $key" } }
foreach ($key in $actualStore.Keys) { if (!$store.ContainsKey($key)) { throw "Unexpected storefront setting: $key" } }
foreach ($dir in @('apps\backend','apps\storefront')) {
    foreach ($name in @('.env.development','.env.development.local','.env.production','.env.production.local','.env.test','.env.test.local')) {
        if (Test-Path -LiteralPath (Join-Path $dir $name)) { throw "Unexpected environment override: $dir\$name" }
    }
}
if (Test-Path -LiteralPath 'apps\storefront\.env') { throw 'Unexpected storefront .env file. Review before continuing.' }
if (Test-Path -LiteralPath 'apps\backend\.env.local') { throw 'Unexpected backend .env.local file. Review before continuing.' }
$store.NEXT_PUBLIC_MEDUSA_PUBLISHABLE_KEY = $actualStore['NEXT_PUBLIC_MEDUSA_PUBLISHABLE_KEY']
switch ($Action) {
    'Prepare' { Write-Host 'Crammer local environment prepared. Secrets created locally and not printed.' -ForegroundColor Green }
    'Infra' { Invoke-Compose @('up','-d','--wait','--wait-timeout','150'); Invoke-Compose @('ps'); Write-Host 'Infrastructure started.' -ForegroundColor Green }
    'Install' { $env:NODE_ENV='development'; $pnpm = Get-Pnpm; Run-Checked $pnpm @('install','--frozen-lockfile') }
    'Migrate' { $pnpm=Get-Pnpm; Apply-Settings $backend; Run-Checked $pnpm @('--filter','@dtc/backend','exec','medusa','db:migrate') }
    'Admin' {
        $pnpm=Get-Pnpm; Apply-Settings $backend
        $email=Read-Host 'Enter local admin email (e.g. admin@crammer.test)'
        if ($email -notmatch '^[A-Za-z0-9._+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$') { throw 'Invalid email.' }
        $secure=Read-Host 'Choose a unique local admin password' -AsSecureString
        $ptr=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
        try { $password=[Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr); if ($password -cnotmatch '^[A-Za-z0-9._-]{12,128}$') { throw 'Use 12-128 letters, digits, periods, underscores or hyphens for safe CLI handling.' }; Run-Checked $pnpm @('--filter','@dtc/backend','exec','medusa','user','-e',$email,'-p',$password) }
        finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr); $password=$null }
    }
    'Backend' { Assert-PortFree 19001; $pnpm=Get-Pnpm; Apply-Settings $backend; Run-Checked $pnpm @('--filter','@dtc/backend','exec','medusa','develop','--host','127.0.0.1','--port','19001') }
    'ConfigureStorefront' {
        $key=(Read-Host 'Paste the publishable API key from the LOCAL Crammer Admin').Trim()
        if ($key -notmatch '^pk_[A-Za-z0-9_-]+$') { throw 'Expected a publishable pk_ key, not a secret key.' }
        $regions=Invoke-RestMethod -Uri 'http://127.0.0.1:19001/store/regions' -Headers @{'x-publishable-api-key'=$key} -TimeoutSec 15
        if (!$regions.regions) { throw 'Local backend returned no regions. Check migrations and the linked sales channel.' }
        $store.NEXT_PUBLIC_MEDUSA_PUBLISHABLE_KEY=$key
        $store.Keys | Sort-Object | ForEach-Object { "$_=$($store[$_])" } | Set-Content -LiteralPath $storeFile -Encoding ASCII
        Write-Host 'Local publishable key accepted.' -ForegroundColor Green
    }
    'Storefront' {
        Assert-PortFree 18001; $pnpm=Get-Pnpm
        if ($store.NEXT_PUBLIC_MEDUSA_PUBLISHABLE_KEY -notmatch '^pk_[A-Za-z0-9_-]+$') { throw 'Run ConfigureStorefront first.' }
        $regions=Invoke-RestMethod -Uri 'http://127.0.0.1:19001/store/regions' -Headers @{'x-publishable-api-key'=$store.NEXT_PUBLIC_MEDUSA_PUBLISHABLE_KEY} -TimeoutSec 15
        if (!$regions.regions) { throw 'No regions returned by the local backend.' }
        Apply-Settings $store; Run-Checked $pnpm @('--filter','@dtc/storefront','exec','next','dev','--hostname','127.0.0.1','--port','18001')
    }
    'Status' {
        Invoke-Compose @('ps')
        foreach ($url in @('http://127.0.0.1:19001/health','http://127.0.0.1:18001/')) {
            try { $r=Invoke-WebRequest -UseBasicParsing -Uri $url -TimeoutSec 15; Write-Host "HTTP $($r.StatusCode) $url" -ForegroundColor Green }
            catch { Write-Host "Not ready: $url" -ForegroundColor Yellow }
        }
    }
    'StopInfra' { Invoke-Compose @('stop'); Write-Host 'Only Crammer infrastructure stopped. Volumes retained.' -ForegroundColor Green }
}
