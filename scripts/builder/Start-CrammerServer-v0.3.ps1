# Crammer configurable server launcher v0.3 - Windows PowerShell 5.1
[CmdletBinding()]
param(
    [ValidateSet('Plan','Status','Backend','Storefront','Admin','Migrate')][string]$Action='Plan',
    [string]$ProjectRoot=(Split-Path (Split-Path $PSScriptRoot -Parent) -Parent),
    [string]$InfrastructureRoot=(Join-Path $ProjectRoot "infrastructure"),
    [ValidateRange(0,65535)][int]$BackendPort=0,
    [ValidateRange(0,65535)][int]$StorefrontPort=0,
    [ValidatePattern('^[a-z]{2}$')][string]$Country='us'
)
$ErrorActionPreference='Stop'
$ProjectRoot=(Resolve-Path -LiteralPath $ProjectRoot).Path
$InfrastructureRoot=(Resolve-Path -LiteralPath $InfrastructureRoot).Path
$plan=Get-Content -LiteralPath (Join-Path $InfrastructureRoot 'store-plan.json') -Raw | ConvertFrom-Json
if ($plan.project -cnotmatch '^[a-z][a-z0-9-]{2,39}$' -or $plan.database -cne $plan.project.Replace('-','_')) { throw 'Invalid infrastructure plan.' }
if (!$BackendPort) { $BackendPort=[int]$plan.backendPort }
if (!$StorefrontPort) { $StorefrontPort=[int]$plan.storefrontPort }
$dp=[int]$plan.databasePort; $rp=[int]$plan.redisPort
$ports=@($BackendPort,$StorefrontPort,$dp,$rp)
if (@($ports | Sort-Object -Unique).Count -ne 4 -or @($ports | Where-Object {$_ -lt 1024 -or $_ -gt 65535}).Count) { throw 'All four ports must be distinct and between 1024 and 65535.' }
$config=Join-Path $ProjectRoot 'apps\backend\medusa-config.ts'
if (!(Test-Path -LiteralPath $config -PathType Leaf) -or !(Test-Path -LiteralPath (Join-Path $ProjectRoot 'apps\storefront\package.json') -PathType Leaf)) { throw 'Project must contain the Crammer backend and storefront.' }
$source=Get-Content -LiteralPath $config -Raw
foreach ($marker in @('CRAMMER_PRODUCTION','CRAMMER_LOCAL_HTTP','ENABLE_GOOGLE','ENABLE_STRIPE','ENABLE_S3','ENABLE_SHIPPO_TEST')) { if (!$source.Contains($marker)) { throw 'This launcher requires the environment-driven Crammer Beta 2 backend.' } }
$api="http://127.0.0.1:$BackendPort"; $web="http://127.0.0.1:$StorefrontPort"
Write-Host "CRAMMER SERVER LAUNCHER v0.3 | $($plan.project)"
Write-Host "Source: $ProjectRoot"
Write-Host "Infrastructure: $InfrastructureRoot"
Write-Host "Backend: $api | Storefront: $web | PostgreSQL: $dp | Redis: $rp | Country: $Country"
if ($Action -eq 'Plan') { Write-Host 'PASS: Configuration plan. No services or files changed.'; return }
if ($Action -eq 'Status') {
    foreach ($p in $ports) { $listeners=@(Get-NetTCPConnection -LocalPort $p -State Listen -ErrorAction SilentlyContinue); if ($listeners.Count) { Write-Host "Port ${p}: listening" } else { Write-Host "Port ${p}: no listener detected" } }
    foreach ($url in @("$api/health","$web/$Country")) { try { $r=Invoke-WebRequest -UseBasicParsing -Uri $url -TimeoutSec 8; Write-Host "HTTP $($r.StatusCode) $url" } catch { Write-Host "Not ready: $url" } }
    return
}
$settings=@{}
foreach ($line in Get-Content -LiteralPath (Join-Path $InfrastructureRoot '.env.crammer.local')) {
    if ($line -match '^\s*(#|$)') { continue }
    if ($line -cnotmatch '^([A-Z_][A-Z0-9_]*)=(.*)$') { throw 'Invalid private settings format.' }
    $k=$Matches[1]; if ($settings.ContainsKey($k)) { throw 'Duplicate private setting.' }; $settings[$k]=$Matches[2]
}
foreach ($k in @('CRAMMER_DB_PASSWORD','CRAMMER_REDIS_PASSWORD','CRAMMER_JWT_SECRET','CRAMMER_COOKIE_SECRET')) { if ($settings[$k] -cnotmatch '^[a-f0-9]{64}$') { throw "Missing or invalid generated setting: $k" } }
if ($settings.CRAMMER_DB_NAME -cne $plan.database -or $settings.CRAMMER_DB_PORT -cne "$dp" -or $settings.CRAMMER_REDIS_PORT -cne "$rp") { throw 'Private settings do not match the infrastructure plan.' }
if ($env:DOCKER_HOST -or $env:DOCKER_CONTEXT) { throw 'Use the normal local Docker Desktop context without overrides.' }
function Run-Native([string]$Program,[string[]]$Arguments) {
    $old=$ErrorActionPreference; $ErrorActionPreference='Continue'
    try { & $Program @Arguments; if ($LASTEXITCODE -ne 0) { throw "$Program failed (exit $LASTEXITCODE)." } } finally { $ErrorActionPreference=$old }
}
$context=Run-Native 'docker' @('context','show')
$endpoint=Run-Native 'docker' @('context','inspect',"$context",'--format','{{.Endpoints.docker.Host}}')
if ("$endpoint" -notmatch '^npipe://') { throw 'Expected local Windows Docker Desktop named-pipe context.' }
foreach ($service in @('postgres','redis')) {
    $ids=@(Run-Native 'docker' @('ps','--filter',"label=com.docker.compose.project=$($plan.project)",'--filter',"label=com.docker.compose.service=$service",'--format','{{.ID}}'))
    if ($ids.Count -ne 1) { throw "Expected one running $service container for $($plan.project)." }
    if ($service -eq 'postgres') { $internal='5432/tcp'; $external=$dp } else { $internal='6379/tcp'; $external=$rp }
    $binding=Run-Native 'docker' @('port',"$($ids[0])",$internal)
    if ("$binding" -cne "127.0.0.1:$external") { throw "Unexpected $service port binding." }
    $health=Run-Native 'docker' @('inspect','--format','{{.State.Health.Status}}',"$($ids[0])")
    if ("$health" -ne 'healthy') { throw "$service is not healthy." }
}
$targetPort=if ($Action -in @('Backend','Admin','Migrate')) { $BackendPort } else { $StorefrontPort }
if (Get-NetTCPConnection -LocalPort $targetPort -State Listen -ErrorAction SilentlyContinue) { throw "Port $targetPort is occupied. No existing process was stopped." }
$pm=Get-Command pnpm.cmd -ErrorAction Stop
$vars=@{
    CRAMMER_LOCAL='0'; CRAMMER_PRODUCTION='1'; CRAMMER_LOCAL_HTTP='1'; NODE_ENV='development';
    DATABASE_URL="postgresql://crammer:$($settings.CRAMMER_DB_PASSWORD)@127.0.0.1:$dp/$($plan.database)";
    DB_NAME=$plan.database; REDIS_URL="redis://:$($settings.CRAMMER_REDIS_PASSWORD)@127.0.0.1:$rp";
    JWT_SECRET=$settings.CRAMMER_JWT_SECRET; COOKIE_SECRET=$settings.CRAMMER_COOKIE_SECRET;
    ENABLE_STRIPE='0'; ENABLE_GOOGLE='0'; ENABLE_S3='0'; ENABLE_SHIPPO_TEST='0';
    MEDUSA_WORKER_MODE='shared'; HOST='127.0.0.1'; PORT="$BackendPort";
    STORE_CORS="$web,http://localhost:$StorefrontPort"; ADMIN_CORS="$api,http://localhost:$BackendPort";
    AUTH_CORS="$web,$api,http://localhost:$StorefrontPort,http://localhost:$BackendPort";
    NEXT_PUBLIC_MEDUSA_BACKEND_URL=$api; MEDUSA_BACKEND_URL=$api; NEXT_PUBLIC_BASE_URL=$web;
    NEXT_PUBLIC_DEFAULT_REGION=$Country; NEXT_PUBLIC_STRIPE_KEY=''; NEXT_PUBLIC_MEDUSA_PAYMENTS_PUBLISHABLE_KEY=''; NEXT_PUBLIC_ADYEN_CLIENT_KEY=''
}
if ($Action -eq 'Storefront') {
    $r=Invoke-WebRequest -UseBasicParsing -Uri "$api/health" -TimeoutSec 10
    if ($r.StatusCode -ne 200) { throw 'Start the selected backend first.' }
    $key=Read-Host 'Paste the publishable API key from this local Admin (not a secret key)'
    if ($key -cnotmatch '^pk_[A-Za-z0-9_-]+$') { throw 'Invalid publishable key format.' }
    $regions=Invoke-RestMethod -Uri "$api/store/regions" -Headers @{'x-publishable-api-key'=$key} -TimeoutSec 15
    if (!@($regions.regions | Where-Object { @($_.countries | Where-Object {$_.iso_2 -eq $Country}).Count }).Count) { throw 'Selected country is not configured in this backend.' }
    $vars.NEXT_PUBLIC_MEDUSA_PUBLISHABLE_KEY=$key; $vars.PORT="$StorefrontPort"
}
# Environment is restored on normal exit; no settings are saved or printed.
$saved=@{}; Push-Location -LiteralPath $ProjectRoot
try {
    foreach ($k in $vars.Keys) { $saved[$k]=[Environment]::GetEnvironmentVariable($k,'Process'); [Environment]::SetEnvironmentVariable($k,[string]$vars[$k],'Process') }
    if ($Action -eq 'Admin') {
        $email=Read-Host 'Administrator email (login username)'
        if ($email -notmatch '^[A-Za-z0-9._+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$') { throw 'Invalid email.' }
        $a=Read-Host 'Administrator password (at least 16 characters)' -AsSecureString
        $b=Read-Host 'Confirm administrator password' -AsSecureString
        $pa=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($a)
        $pb=[IntPtr]::Zero
        try {
            $pb=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($b)
            $password=[Runtime.InteropServices.Marshal]::PtrToStringBSTR($pa)
            $confirm=[Runtime.InteropServices.Marshal]::PtrToStringBSTR($pb)
            if ($password.Length -lt 16 -or $password -cne $confirm -or $password -cnotmatch '^[A-Za-z0-9._@+-]+$') { throw 'Use at least 16 characters from letters, digits and ._@+-; confirmation must match. This restriction avoids Windows cmd quoting issues.' }
            # Medusa CLI accepts password as a process argument; do not log the command.
            Write-Host 'Creating administrator in the selected local database. Password is briefly a process argument.'
            Run-Native $pm.Source @('--filter','@dtc/backend','exec','medusa','user','-e',$email,'-p',$password)
            Write-Host 'PASS: Administrator creation command completed. Verify login after starting backend.'
        } finally {
            $password=$null; $confirm=$null
            [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pa)
            if ($pb -ne [IntPtr]::Zero) { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pb) }
            $a.Dispose(); $b.Dispose()
        }
    }
    elseif ($Action -eq 'Migrate') { Run-Native $pm.Source @('--filter','@dtc/backend','exec','medusa','db:migrate') }
    elseif ($Action -eq 'Backend') { Run-Native $pm.Source @('--filter','@dtc/backend','exec','medusa','develop','--host','127.0.0.1','--port',"$BackendPort") }
    else { Run-Native $pm.Source @('--filter','@dtc/storefront','exec','next','dev','--hostname','127.0.0.1','--port',"$StorefrontPort") }
} finally { foreach ($k in $saved.Keys) { [Environment]::SetEnvironmentVariable($k,$saved[$k],'Process') }; Pop-Location }
