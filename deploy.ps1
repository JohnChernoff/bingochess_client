# Builds the web client and publishes it to bingochess.com.
#
#   .\deploy.ps1                 bump the build number, build, upload, go live
#   .\deploy.ps1 -NoBump         rebuild the current version and redeploy it
#   .\deploy.ps1 -SkipBuild      upload whatever is already in build\web
#   .\deploy.ps1 -Rollback       put the previous deploy back (no build, no upload)
#
# Needs: Flutter, and the OpenSSH client that ships with Windows 10/11 (ssh, scp) plus tar.
# With an SSH key set up for the server you won't be asked for a password; otherwise expect two prompts.
#
# On the server the new build is unpacked next to the live site and swapped in with two renames, so a
# half-finished upload never goes live. The previous build stays at <WebRoot>.prev for -Rollback.
param(
    [switch]$NoBump,
    [switch]$SkipBuild,
    [switch]$Rollback,
    [string]$Server   = 'root@bingochess.com',
    [string]$WebRoot  = '/var/www/bingochess.com',
    [string]$SiteUrl  = 'https://bingochess.com',
    # Things in the web root that aren't part of the Flutter build and must survive a deploy
    # (certbot's webroot challenge folder, downloads you put there by hand, ...).
    [string[]]$Preserve = @('.well-known')
)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

function Invoke-Native([string]$what, [scriptblock]$cmd) {
    & $cmd
    if ($LASTEXITCODE -ne 0) { throw "$what failed (exit $LASTEXITCODE)" }
}

# The server-side half, run with bash. Written with LF line endings so bash doesn't choke on CRs.
function Send-RemoteScript([string]$body) {
    $local = Join-Path $env:TEMP 'bingochess-deploy.sh'
    [IO.File]::WriteAllText($local, ("set -euo pipefail`n" + $body).Replace("`r", ''))
    Invoke-Native 'Uploading deploy script' { scp -q $local "${Server}:/tmp/bingochess-deploy.sh" }
    Invoke-Native 'Running deploy script'   { ssh $Server 'bash /tmp/bingochess-deploy.sh; rc=$?; rm -f /tmp/bingochess-deploy.sh; exit $rc' }
    Remove-Item $local -ErrorAction SilentlyContinue
}

if ($Rollback) {
    Write-Host "Rolling back $WebRoot to the previous deploy..." -ForegroundColor Yellow
    Send-RemoteScript @"
ROOT='$WebRoot'
[ -d "`$ROOT.prev" ] || { echo "No previous deploy at `$ROOT.prev"; exit 1; }
rm -rf "`$ROOT.failed"
mv "`$ROOT" "`$ROOT.failed"
mv "`$ROOT.prev" "`$ROOT"
echo "Live again: `$(cat "`$ROOT/version.json" 2>/dev/null)"
echo "(the build you rolled back from is at `$ROOT.failed)"
"@
    return
}

# 1. Build
if (-not $SkipBuild) {
    $buildArgs = @{ Target = 'web' }
    if ($NoBump) { $buildArgs.NoBump = $true }
    & (Join-Path $PSScriptRoot 'build_release.ps1') @buildArgs
}
$versionFile = Join-Path $PSScriptRoot 'build\web\version.json'
if (-not (Test-Path $versionFile)) { throw 'build\web\version.json is missing - did the build run?' }
$built = Get-Content $versionFile -Raw | ConvertFrom-Json
$version = if ($built.build_number) { "$($built.version)+$($built.build_number)" } else { $built.version }

cp config/defaults.ini build/web/assets/defaults.ini

# 2. Pack and upload (one archive: nothing gets skipped, renamed or half-copied on the way)
$archive = Join-Path $env:TEMP 'bingochess-web.tgz'
Remove-Item $archive -ErrorAction SilentlyContinue
Write-Host "Packing build\web ($version)..."
Invoke-Native 'Packing' { tar -czf $archive -C (Join-Path $PSScriptRoot 'build\web') . }
Write-Host "Uploading to $Server..."
Invoke-Native 'Uploading' { scp -q $archive "${Server}:/tmp/bingochess-web.tgz" }
Remove-Item $archive -ErrorAction SilentlyContinue

# 3. Unpack beside the live site, carry over preserved paths, swap in
$keep = ($Preserve | ForEach-Object { "'$_'" }) -join ' '
Send-RemoteScript @"
ROOT='$WebRoot'
PKG=/tmp/bingochess-web.tgz
rm -rf "`$ROOT.new"
mkdir -p "`$ROOT.new"
tar -xzf "`$PKG" -C "`$ROOT.new"
rm -f "`$PKG"
for p in $keep; do
  if [ -e "`$ROOT/`$p" ] && [ ! -e "`$ROOT.new/`$p" ]; then cp -a "`$ROOT/`$p" "`$ROOT.new/"; fi
done
chmod -R a+rX "`$ROOT.new"
rm -rf "`$ROOT.prev"
if [ -d "`$ROOT" ]; then mv "`$ROOT" "`$ROOT.prev"; fi
mv "`$ROOT.new" "`$ROOT"
echo "Live: `$(cat "`$ROOT/version.json")"
"@

# 4. Check what the site now serves
$live = Invoke-RestMethod "$SiteUrl/version.json?t=$([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds())"
$liveVersion = if ($live.build_number) { "$($live.version)+$($live.build_number)" } else { $live.version }
if ($liveVersion -eq $version) {
    Write-Host "Deployed $version - players on older builds will see the update banner within 10 minutes." -ForegroundColor Green
} else {
    Write-Warning "Uploaded $version but $SiteUrl reports $liveVersion. Check the web root path."
}
