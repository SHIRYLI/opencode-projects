#requires -Version 5.1
<#
.SYNOPSIS
  Builds the release archive for OpenCode Projects in the documented layout.

.DESCRIPTION
  Assembles a top-level folder containing dist/, scripts/, patch/, docs/ and the
  root documentation, writes an internal SHA256SUMS.txt over every file, packs the
  ZIP, and writes the release-level SHA256SUMS.txt next to it.

  The artifact is not rebuilt here. Pass the already verified app.asar; the script
  checks its SHA-256 against dist\app.asar.sha256 and copies the matching manifest.

.EXAMPLE
  .\package-release.ps1 -Version 0.1.1 -Artifact ..\dist\app.asar
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)]
  [string]$Version,
  [string]$Artifact = '',
  [string]$Manifest = '',
  [string]$OutRoot = '',
  [string]$RepoRoot = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$scriptRoot = $PSScriptRoot
if (-not $scriptRoot) { $scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path }
if (-not $RepoRoot) { $RepoRoot = Split-Path -Parent $scriptRoot }
if (-not $Artifact) { $Artifact = Join-Path $RepoRoot 'dist\app.asar' }
if (-not $Manifest) { $Manifest = Join-Path (Split-Path -Parent $Artifact) 'app.asar.meta.json' }
if (-not $OutRoot) { $OutRoot = Join-Path $RepoRoot 'release' }

function Stop-WithError([string]$Message) {
  Write-Host ''
  Write-Host "ERROR: $Message" -ForegroundColor Red
  throw $Message
}

function Get-Sha256([string]$Path) {
  return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}

$repo = [System.IO.Path]::GetFullPath($RepoRoot).TrimEnd('\')
$artifactPath = [System.IO.Path]::GetFullPath($Artifact)
$metaPath = [System.IO.Path]::GetFullPath($Manifest)
$out = [System.IO.Path]::GetFullPath($OutRoot).TrimEnd('\')

if ($Version -notmatch '^\d+\.\d+\.\d+$') { Stop-WithError "Version must be semver, got '$Version'." }
if (-not (Test-Path -LiteralPath $artifactPath -PathType Leaf)) { Stop-WithError "Artifact not found: $artifactPath" }
if (-not (Test-Path -LiteralPath $metaPath -PathType Leaf)) { Stop-WithError "Manifest not found: $metaPath" }

$folderName = "opencode-projects-v$Version"
$stage = Join-Path $out $folderName
$zipPath = Join-Path $out ("{0}-windows-x64.zip" -f $folderName)
$releaseSums = Join-Path $out 'SHA256SUMS.txt'

if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath -Force }
if (Test-Path -LiteralPath $releaseSums) { Remove-Item -LiteralPath $releaseSums -Force }
New-Item -ItemType Directory -Path $stage | Out-Null
foreach ($dir in @('dist', 'docs', 'patch', 'scripts')) {
  New-Item -ItemType Directory -Path (Join-Path $stage $dir) -Force | Out-Null
}

$rootFiles = @(
  'README.md', 'README.ru.md', 'CHANGELOG.md', 'CONTRIBUTING.md', 'SECURITY.md',
  'SUPPORT.md', 'LICENSE', 'THIRD-PARTY-NOTICES.md'
)
foreach ($name in $rootFiles) {
  $source = Join-Path $repo $name
  if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { Stop-WithError "Missing root file: $source" }
  Copy-Item -LiteralPath $source -Destination (Join-Path $stage $name)
}

$docs = Join-Path $repo 'docs'
if (-not (Test-Path -LiteralPath $docs -PathType Container)) { Stop-WithError "Missing docs directory: $docs" }
foreach ($file in Get-ChildItem -LiteralPath $docs -Recurse -File) {
  $relative = $file.FullName.Substring($docs.Length + 1)
  $destination = Join-Path (Join-Path $stage 'docs') $relative
  $parent = Split-Path -Parent $destination
  if (-not (Test-Path -LiteralPath $parent -PathType Container)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
  Copy-Item -LiteralPath $file.FullName -Destination $destination
}

$patchDir = Join-Path $repo 'patch'
Get-ChildItem -LiteralPath $patchDir -File -Filter '*.patch' | ForEach-Object {
  Copy-Item -LiteralPath $_.FullName -Destination (Join-Path (Join-Path $stage 'patch') $_.Name)
}
if (-not (Get-ChildItem -LiteralPath (Join-Path $stage 'patch') -File -Filter '*.patch' -ErrorAction SilentlyContinue)) {
  Stop-WithError 'No patch file was copied.'
}

Get-ChildItem -LiteralPath $scriptRoot -File | ForEach-Object {
  Copy-Item -LiteralPath $_.FullName -Destination (Join-Path (Join-Path $stage 'scripts') $_.Name)
}

$distStage = Join-Path $stage 'dist'
Copy-Item -LiteralPath $artifactPath -Destination (Join-Path $distStage 'app.asar')
Copy-Item -LiteralPath $metaPath -Destination (Join-Path $distStage 'app.asar.meta.json')
$artifactHash = Get-Sha256 (Join-Path $distStage 'app.asar')
Set-Content -LiteralPath (Join-Path $distStage 'app.asar.sha256') -Value ("{0}  app.asar" -f $artifactHash) -Encoding ASCII

$manifestData = Get-Content -LiteralPath (Join-Path $distStage 'app.asar.meta.json') -Raw | ConvertFrom-Json
if ($manifestData.sha256 -ne $artifactHash -or [int64]$manifestData.size -ne (Get-Item -LiteralPath (Join-Path $distStage 'app.asar')).Length) {
  Stop-WithError "dist\app.asar does not match its manifest ($($manifestData.sha256))."
}

$internalSums = Join-Path $stage 'SHA256SUMS.txt'
$lines = New-Object System.Collections.Generic.List[string]
foreach ($file in Get-ChildItem -LiteralPath $stage -Recurse -File | Sort-Object FullName) {
  if ($file.FullName -eq $internalSums) { continue }
  $relative = $file.FullName.Substring($stage.Length + 1) -replace '\\', '/'
  $lines.Add(('{0}  {1}' -f (Get-Sha256 $file.FullName), $relative))
}
Set-Content -LiteralPath $internalSums -Value $lines -Encoding ASCII

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::Open($zipPath, [System.IO.Compression.ZipArchiveMode]::Create)
try {
  foreach ($file in Get-ChildItem -LiteralPath $stage -Recurse -File | Sort-Object FullName) {
    $relative = $file.FullName.Substring($stage.Length + 1) -replace '\\', '/'
    [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
      $zip, $file.FullName, "$folderName/$relative",
      [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
  }
} finally {
  $zip.Dispose()
}

$zipHash = Get-Sha256 $zipPath
$zipSize = (Get-Item -LiteralPath $zipPath).Length
$sumLines = @(
  ('{0}  {1}-windows-x64.zip' -f $zipHash, $folderName),
  ('{0}  dist/app.asar' -f $artifactHash),
  ('{0}  dist/app.asar.meta.json' -f (Get-Sha256 (Join-Path $distStage 'app.asar.meta.json'))),
  ('{0}  original OpenCode 2.4.2 app.asar' -f $manifestData.originalAsarSha256)
)
Set-Content -LiteralPath $releaseSums -Value $sumLines -Encoding ASCII

Write-Host 'Release archive ready.'
Write-Host "  folder:  $stage"
Write-Host "  archive: $zipPath"
Write-Host "  sha256:  $zipHash"
Write-Host "  size:    $zipSize bytes"
Write-Host "  sums:    $releaseSums"
