# Crammer Store Builder v0.1 - Windows PowerShell 5.1
[CmdletBinding()]
param([ValidateSet('Plan','Create')][string]$Action='Plan',[string]$Source='D:\GitHub\Crammer',[string]$DestinationRoot='D:\GitHub')
$ErrorActionPreference='Stop'
function GitRun { param([string[]]$Arguments) $old=$ErrorActionPreference; try { $ErrorActionPreference='Continue'; & git @Arguments; $code=$LASTEXITCODE } finally {$ErrorActionPreference=$old}; if($code -ne 0){throw "Git failed: $code"} }
function Ask($label,$default){$v=Read-Host "$label [$default]"; if([string]::IsNullOrWhiteSpace($v)){return $default}; return $v.Trim()}
function Flag($label){return [int]((Ask "$label (y/n)" 'n') -eq 'y')}
function Port($label,$default){$v=Ask $label $default; $n=0; if(-not [int]::TryParse($v,[ref]$n) -or $n -lt 1024 -or $n -gt 65535){throw 'Invalid port'}; return $n}
function Domain($label,$default){$v=Ask $label $default; if($v -notmatch '^[a-zA-Z0-9](?:[a-zA-Z0-9.-]*[a-zA-Z0-9])?$' -or $v -notmatch '\.'){throw 'Enter a hostname without scheme or path'}; return $v.ToLowerInvariant()}
if(-not (Test-Path (Join-Path $Source 'apps\backend\medusa-config.ts'))){throw 'Crammer source not found'}
$commit=(& git -C $Source rev-parse HEAD); if($LASTEXITCODE -ne 0){throw 'Cannot resolve source commit'}
$name=Ask 'Business display name' 'My New Store'
$slug=Ask 'Project folder name' 'my-new-store'; if($slug -notmatch '^[a-zA-Z0-9][a-zA-Z0-9-]{0,63}$'){throw 'Invalid project name'}
$domain=Domain 'Storefront hostname' 'store.example.com'; $api=Domain 'Backend hostname' "api.$domain"; if($api -eq $domain){throw 'Use distinct hostnames'}
$country=(Ask 'Default country code' 'us').ToLowerInvariant(); $currency=(Ask 'Currency code' 'usd').ToLowerInvariant(); if($country -notmatch '^[a-z]{2}$' -or $currency -notmatch '^[a-z]{3}$'){throw 'Invalid country or currency code'}
$front=Port 'Local storefront port' '18002'; $back=Port 'Local backend port' '19002'; if($front -eq $back){throw 'Ports must differ'}
$stripe=Flag 'Enable Stripe'; $google=Flag 'Enable Google OAuth'; $s3=Flag 'Enable S3'; $shippo=Flag 'Enable Shippo TEST provider'
$dest=Join-Path $DestinationRoot $slug
$plan=[ordered]@{name=$name; project=$slug; sourceCommit=$commit; storefront=$domain; backend=$api; country=$country; currency=$currency; storefrontPort=$front; backendPort=$back; stripe=$stripe; google=$google; s3=$s3; shippoTest=$shippo}
$plan | ConvertTo-Json | Write-Host
Write-Host "Destination: $dest"
Write-Host 'Plan only describes intended configuration. No database, region, branding, or deployment is provisioned.'
if($Action -eq 'Plan'){return}
if(Test-Path $dest){throw 'Destination exists; refusing to overwrite'}
$dirty=@(& git -C $Source status --porcelain); if($LASTEXITCODE -ne 0 -or $dirty.Count -gt 0){throw 'Source must be a clean committed release. Finish Beta 2 first.'}
if((Read-Host 'Type CREATE to export committed source') -cne 'CREATE'){return}
$zip=Join-Path ([IO.Path]::GetTempPath()) ("crammer-"+[guid]::NewGuid()+'.zip')
try {
 GitRun -Arguments @('-C',$Source,'archive','--format=zip',"--output=$zip",$commit)
 $archiveEntries=@(& git -C $Source ls-tree -r --name-only $commit); if($LASTEXITCODE -ne 0){throw 'Cannot inspect source tree'}
 $blocked=@($archiveEntries | Where-Object {$_ -match '(^|/)(\.env($|\.(?!example$|template$|sample$))|credentials\.json$|node_modules/|\.next/|\.medusa/)|\.(pem|pfx|key|dump|sqlite|sqlite3|bak)$'})
 if($blocked.Count){throw 'Source contains potentially private or generated files; audit release first.'}
 New-Item -ItemType Directory -Path $dest | Out-Null
 Expand-Archive -LiteralPath $zip -DestinationPath $dest
 $utf8=New-Object System.Text.UTF8Encoding($false)
 [IO.File]::WriteAllText((Join-Path $dest 'crammer-store-plan.json'),($plan | ConvertTo-Json),$utf8)
 $backend=@"
CRAMMER_PRODUCTION=1
CRAMMER_LOCAL=0
MEDUSA_WORKER_MODE=shared
DATABASE_URL=
REDIS_URL=
JWT_SECRET=
COOKIE_SECRET=
STORE_CORS=https://$domain
ADMIN_CORS=https://$api
AUTH_CORS=https://$domain,https://$api
ENABLE_STRIPE=$stripe
STRIPE_API_KEY=
STRIPE_WEBHOOK_SECRET=
ENABLE_GOOGLE=$google
GOOGLE_CLIENT_ID=
GOOGLE_CLIENT_SECRET=
GOOGLE_CALLBACK_URL=https://$domain/$country/account/google/callback
ENABLE_S3=$s3
S3_FILE_URL=
S3_ACCESS_KEY_ID=
S3_SECRET_ACCESS_KEY=
S3_REGION=
S3_BUCKET=
S3_ENDPOINT=
ENABLE_SHIPPO_TEST=$shippo
SHIPPO_API_TOKEN=
"@
 $storefront=@"
NEXT_PUBLIC_BASE_URL=https://$domain
NEXT_PUBLIC_MEDUSA_BACKEND_URL=https://$api
MEDUSA_BACKEND_URL=https://$api
NEXT_PUBLIC_DEFAULT_REGION=$country
NEXT_PUBLIC_MEDUSA_PUBLISHABLE_KEY=
NEXT_PUBLIC_STRIPE_KEY=
"@
 [IO.File]::WriteAllText((Join-Path $dest 'crammer-backend.env.example'),$backend,$utf8)
 [IO.File]::WriteAllText((Join-Path $dest 'crammer-storefront.env.example'),$storefront,$utf8)
 GitRun -Arguments @('-C',$dest,'init','-b','main')
 Write-Host 'Created independent source project. No remote, commit, database or deployment created.'
 Write-Host 'Next: audit exported source, configure branding, provision isolated infrastructure, seed region/currency, configure integrations and test.'
} finally {if(Test-Path $zip){Remove-Item -LiteralPath $zip -Force}}
