# Builds a release client stamped with its version, so players on an older build see "update available".
#   .\build_release.ps1                 bump the +build number, build web
#   .\build_release.ps1 -Target windows build the Windows app instead
#   .\build_release.ps1 -NoBump         rebuild the current version without bumping
# Deploy everything in build\web, including version.json: that file is what clients compare against.
param([string]$Target = 'web', [switch]$NoBump)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

$path = Join-Path $PSScriptRoot 'pubspec.yaml'
$pubspec = [IO.File]::ReadAllText($path)
$m = [regex]::Match($pubspec, '(?m)^version:\s*(\d+\.\d+\.\d+)(?:\+(\d+))?')
if (-not $m.Success) { throw 'No "version: x.y.z+n" line in pubspec.yaml' }
$ver = $m.Groups[1].Value
$build = if ($m.Groups[2].Success) { [int]$m.Groups[2].Value } else { 0 }

if (-not $NoBump) {
    $build++
    $pubspec = $pubspec.Substring(0, $m.Index) + "version: $ver+$build" + $pubspec.Substring($m.Index + $m.Length)
    [IO.File]::WriteAllText($path, $pubspec)        # UTF-8 without a BOM
}

$full = "$ver+$build"
Write-Host "Building $Target client $full"
flutter build $Target --release --dart-define=APP_VERSION=$full
if ($LASTEXITCODE -ne 0) { throw "flutter build failed" }
Write-Host "Done: $full"
