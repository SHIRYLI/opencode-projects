#requires -Version 5.1
<#
.SYNOPSIS
  Packages OpenCode Projects as a release ZIP with SHA-256 manifests.

.DESCRIPTION
  Runs scripts\verify.mjs, stages the plugin, scripts, tests, documentation and
  license files under release\opencode-projects-v<version>\, writes an inner
  SHA256SUMS.txt, creates opencode-projects-v<version>.zip with that folder at
  the archive root, and writes release\SHA256SUMS.txt with the archive hash plus
  every extracted file hash.

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\package-release.ps1

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\package-release.ps1 -SkipVerify
#>
[CmdletBinding()]
param(
    [string]$OutputDir = '',
    [switch]$SkipVerify
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$scriptRoot = $PSScriptRoot
if (-not $scriptRoot) { $scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path }
$root = Split-Path -Parent $scriptRoot
if (-not $OutputDir) { $OutputDir = Join-Path $root 'release' }

$manifestPath = Join-Path $root 'plugin\opencode-projects\plugin.toml'
$manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8
if (-not ($manifest -match '(?m)^\s*version\s*=\s*"([^"]+)"\s*$')) {
    throw 'Cannot read the plugin version from plugin.toml.'
}
$version = $Matches[1]
$archiveName = "opencode-projects-v$version.zip"
$stageName = "opencode-projects-v$version"

if (-not $SkipVerify) {
    Write-Host 'Running verification...'
    & node (Join-Path $scriptRoot 'verify.mjs')
    if ($LASTEXITCODE -ne 0) {
        throw 'Verification failed; the release was not packaged.'
    }
}

New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
$stage = Join-Path $OutputDir $stageName
if (Test-Path -LiteralPath $stage) {
    Remove-Item -LiteralPath $stage -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $stage | Out-Null

function Copy-Tree {
    param([string]$From, [string]$To)
    if (-not (Test-Path -LiteralPath $From)) { throw "Missing source path: $From" }
    New-Item -ItemType Directory -Force -Path $To | Out-Null
    Copy-Item -Path (Join-Path $From '*') -Destination $To -Recurse -Force
}

# Plugin: the shipped stub legacy-data.js must be empty; the migration writes the
# real data only into the installed copy on the user's machine.
$sourceLegacy = Get-Content -LiteralPath (Join-Path $root 'plugin\opencode-projects\legacy-data.js') -Raw -Encoding UTF8
if ($sourceLegacy -match 'ses_|assignments"\s*:\s*\{[^}]') {
    throw 'The repository legacy-data.js is not empty; refusing to package personal data.'
}

Copy-Tree (Join-Path $root 'plugin\opencode-projects') (Join-Path $stage 'plugin\opencode-projects')
New-Item -ItemType Directory -Force -Path (Join-Path $stage 'scripts') | Out-Null
foreach ($name in @('install.ps1', 'uninstall.ps1', 'migrate-v0.1.mjs', 'verify.mjs', 'package-release.ps1')) {
    $destScripts = Join-Path $stage 'scripts'
    Copy-Item -LiteralPath (Join-Path $scriptRoot $name) -Destination (Join-Path $destScripts $name) -Force
}
Copy-Tree (Join-Path $root 'tests') (Join-Path $stage 'tests')
Copy-Tree (Join-Path $root 'docs') (Join-Path $stage 'docs')
foreach ($name in @(
    'README.md', 'README.ru.md', 'CHANGELOG.md', 'CONTRIBUTING.md',
    'SECURITY.md', 'SUPPORT.md', 'LICENSE', 'THIRD-PARTY-NOTICES.md'
)) {
    Copy-Item -LiteralPath (Join-Path $root $name) -Destination (Join-Path $stage $name) -Force
}

# Inner manifest with hashes for every file in the staged folder.
$stagedFiles = Get-ChildItem -LiteralPath $stage -Recurse -File | Sort-Object FullName
$lines = @()
foreach ($file in $stagedFiles) {
    $rel = $file.FullName.Substring($stage.Length + 1).Replace('\', '/')
    $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    $lines += "$hash  $rel"
}
$innerManifest = Join-Path $stage 'SHA256SUMS.txt'
Set-Content -LiteralPath $innerManifest -Value $lines -Encoding ASCII

$zipPath = Join-Path $OutputDir $archiveName
if (Test-Path -LiteralPath $zipPath) {
    Remove-Item -LiteralPath $zipPath -Force
}
Compress-Archive -Path $stage -DestinationPath $zipPath -CompressionLevel Optimal
$zipHash = (Get-FileHash -LiteralPath $zipPath -Algorithm SHA256).Hash.ToLowerInvariant()

# Outer manifest: the archive plus every extracted file.
$outer = @("$zipHash  $archiveName")
$allStaged = Get-ChildItem -LiteralPath $stage -Recurse -File | Sort-Object FullName
foreach ($file in $allStaged) {
    $rel = $file.FullName.Substring($stage.Length + 1).Replace('\', '/')
    $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    $outer += "$hash  $stageName/$rel"
}
$outerManifest = Join-Path $OutputDir 'SHA256SUMS.txt'
Set-Content -LiteralPath $outerManifest -Value $outer -Encoding ASCII

$zipSize = (Get-Item -LiteralPath $zipPath).Length
Write-Host ''
Write-Host "Packaged OpenCode Projects v$version"
Write-Host "  Archive:  $zipPath"
Write-Host "  Size:     $zipSize bytes"
Write-Host "  SHA-256:  $zipHash"
Write-Host "  Manifest: $outerManifest"
Write-Host "  Staged:   $stage"
