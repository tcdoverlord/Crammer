[CmdletBinding()]
param([ValidateSet('Plan','Create')][string]$Action='Plan',[string]$Project='crammer-demo',[int]$DatabasePort=55434,[int]$RedisPort=56381,[int]$BackendPort=19002,[int]$StorefrontPort=18002,[string]$Destination='D:\GitHub\Crammer-Infrastructure-Test')
$ErrorActionPreference='Stop'
if($Project -cnotmatch '^[a-z][a-z0-9-]{2,39}$'){throw 'Invalid project name.'}
$ports=@($DatabasePort,$RedisPort,$BackendPort,$StorefrontPort)
if(@($ports | Sort-Object -Unique).Count -ne 4 -or @($ports | Where-Object {$_ -lt 1024 -or $_ -gt 65535}).Count){throw 'Ports must be distinct and between 1024 and 65535.'}
$db=$Project.Replace('-','_')
$plan=[ordered]@{project=$Project;database=$db;databasePort=$DatabasePort;redisPort=$RedisPort;backendPort=$BackendPort;storefrontPort=$StorefrontPort;destination=$Destination}
$plan | ConvertTo-Json
if($Action -eq 'Plan'){Write-Host 'PASS: Plan generated. No files or services changed.';return}
if(Test-Path -LiteralPath $Destination){throw 'Destination already exists. No overwrite.'}
foreach($port in $ports){if(Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue){throw "Port $port is occupied."}}
function New-Secret { $b=New-Object byte[] 32; $r=[Security.Cryptography.RandomNumberGenerator]::Create();try{$r.GetBytes($b)}finally{$r.Dispose()};[BitConverter]::ToString($b).Replace('-','').ToLowerInvariant() }
$null=New-Item -ItemType Directory -Path $Destination
$compose=@'
services:
  postgres:
    image: postgres:16.13-alpine
    environment:
      POSTGRES_USER: crammer
      POSTGRES_DB: ${CRAMMER_DB_NAME:?required}
      POSTGRES_PASSWORD: ${CRAMMER_DB_PASSWORD:?required}
    ports:
      - "127.0.0.1:${CRAMMER_DB_PORT}:5432"
    volumes:
      - pgdata:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U crammer -d $$POSTGRES_DB"]
      interval: 5s
      timeout: 5s
      retries: 24
  redis:
    image: redis:7.4.8-alpine
    command: ["redis-server", "--requirepass", "${CRAMMER_REDIS_PASSWORD:?required}"]
    environment:
      REDISCLI_AUTH: ${CRAMMER_REDIS_PASSWORD:?required}
    ports:
      - "127.0.0.1:${CRAMMER_REDIS_PORT}:6379"
    volumes:
      - redisdata:/data
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 5s
      timeout: 5s
      retries: 24
volumes:
  pgdata:
  redisdata:
'@
$compose | Set-Content -LiteralPath (Join-Path $Destination 'compose.local.yml') -Encoding ASCII
@('.env','.env.*','!.env.example','*.dump','*.key') | Set-Content -LiteralPath (Join-Path $Destination '.gitignore') -Encoding ASCII
@("CRAMMER_DB_NAME=$db","CRAMMER_DB_PORT=$DatabasePort","CRAMMER_REDIS_PORT=$RedisPort","CRAMMER_DB_PASSWORD=$(New-Secret)","CRAMMER_REDIS_PASSWORD=$(New-Secret)","CRAMMER_JWT_SECRET=$(New-Secret)","CRAMMER_COOKIE_SECRET=$(New-Secret)") | Set-Content -LiteralPath (Join-Path $Destination '.env.crammer.local') -Encoding ASCII
$plan | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $Destination 'store-plan.json') -Encoding ASCII
Write-Host 'PASS: Isolated infrastructure files generated. No containers started. Backend integration pending.'
Write-Host "Future compose command: docker compose --project-name $Project --env-file .env.crammer.local -f compose.local.yml up -d --wait"
