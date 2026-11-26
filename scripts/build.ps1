#requires -Version 5.1
<#
.SYNOPSIS
  Rebuilds the renderer and assembles the production app.asar for OpenCode Desktop 2.4.2.

.DESCRIPTION
  The build takes the pristine app.asar of an installed OpenCode Desktop 2.4.2, replaces only
  out/renderer with a renderer built from the patched sources, and repacks the archive.

  The result is verified before it reaches dist:
    * every entry outside out/renderer is byte-identical to the pristine 2.4.2 payload;
    * out/renderer in the archive is byte-identical to the staged renderer;
    * out/main/index.js and out/preload/index.cjs keep the pristine checksums;
    * app.asar.unpacked keeps all 23 native files.

  The script needs bun and the @electron/asar CLI. It never writes into the installation; the
  installation is only read. Build directories inside the repository are removed on success.

.EXAMPLE
  .\build.ps1 -Repo 'C:\src\opencode'

.EXAMPLE
  .\build.ps1 -Repo 'C:\src\opencode' -Bun 'C:\tools\bun.exe'
#>
[CmdletBinding()]
param(
  [string]$Repo = '',
  [string]$InstallDir = '',
  [string]$OutDir = '',
  [string]$Bun = '',
  [string]$AsarCli = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# $PSScriptRoot is not populated inside param() defaults when the script runs with -File.
$scriptRoot = $PSScriptRoot
if (-not $scriptRoot) { $scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path }
if (-not $Repo) { $Repo = Join-Path $scriptRoot '..\..\opencode' }
if (-not $InstallDir) { $InstallDir = Join-Path $env:LOCALAPPDATA 'Programs\ai.opencode.desktop' }
if (-not $OutDir) { $OutDir = Join-Path $scriptRoot '..\dist' }

$supportedVersion = '2.4.2'
$originalAsarSha256 = 'A708A3E7DC2EA844E6ACF69E15E5EE683D99D8D3B7BB255A94551CE58F7D8E4B'
$originalAsarSize = 254937425
$originalMainSha256 = '364565EC521C6087EDC22F110F596653E6DA8DC1F056977EDF44672973B2125A'
$originalPreloadSha256 = '92E3D5378F4BB9C766FFA918E3F079860D949163BB4443D82DF7AD198660F223'
$expectedUnpackedFiles = 23
$unpackDirs = '{node_modules/@lydell/node-pty-win32-x64,node_modules/@yuuang/ffi-rs-win32-x64-msvc,node_modules/ffi-rs}'
$buildDirName = 'out-b2'

function Stop-WithError([string]$Message) {
  Write-Host ''
  Write-Host "ERROR: $Message" -ForegroundColor Red
  throw $Message
}

function Write-Step([string]$Message) {
  Write-Host "==> $Message"
}

function Get-Sha256([string]$Path) {
  return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}

function Resolve-BunPath([string]$Given) {
  if ($Given) {
    if (-not (Test-Path -LiteralPath $Given -PathType Leaf)) { Stop-WithError "bun not found: $Given" }
    return (Resolve-Path -LiteralPath $Given).Path
  }
  $candidates = @(
    (Join-Path $scriptRoot '..\.tools\bun-windows-x64\bun.exe'),
    (Join-Path $env:USERPROFILE '.bun\bin\bun.exe')
  )
  foreach ($candidate in $candidates) {
    if (Test-Path -LiteralPath $candidate -PathType Leaf) { return (Resolve-Path -LiteralPath $candidate).Path }
  }
  $command = Get-Command bun -ErrorAction SilentlyContinue
  if ($command) { return $command.Source }
  Stop-WithError 'bun was not found. Install bun or pass -Bun <path to bun.exe>.'
}

function Resolve-AsarPath([string]$Given) {
  if ($Given) {
    if (-not (Test-Path -LiteralPath $Given -PathType Leaf)) { Stop-WithError "asar CLI not found: $Given" }
    return (Resolve-Path -LiteralPath $Given).Path
  }
  $cache = Join-Path $env:USERPROFILE '.bun\install\cache'
  if (Test-Path -LiteralPath $cache) {
    # bun nests scoped packages: <cache>\@electron\asar@3.4.1@@@1\bin\asar.js
    $candidates = @(
      Get-ChildItem -LiteralPath $cache -Directory -Recurse -Depth 2 -Filter 'asar@*' -ErrorAction SilentlyContinue |
        Sort-Object -Property Name -Descending |
        ForEach-Object { Join-Path $_.FullName 'bin\asar.js' }
    )
    $candidate = $candidates |
      Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } |
      Select-Object -First 1
    if ($candidate) { return $candidate }
  }
  $command = Get-Command asar -ErrorAction SilentlyContinue
  if ($command -and $command.Source -like '*.js') { return $command.Source }
  Stop-WithError 'The @electron/asar CLI was not found. Install it (bun add -g @electron/asar) or pass -AsarCli <path to asar.js>.'
}

# A Windows checkout without symlink support stores symlinks as small text files that contain the target path.
# Both the typecheck declaration and the renderer's public assets rely on this; resolve them on the fly.
function Resolve-LinkStub([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $null }
  if ((Get-Item -LiteralPath $Path).Length -gt 512) { return $null }
  $text = [System.IO.File]::ReadAllText($Path).Trim()
  if ($text.Length -eq 0 -or $text.Length -gt 256) { return $null }
  if ($text -match '\s') { return $null }
  if ($text -notmatch '^\.\.?/') { return $null }
  $candidate = [System.IO.Path]::GetFullPath((Join-Path (Split-Path -Path $Path -Parent) $text))
  if (-not (Test-Path -LiteralPath $candidate -PathType Leaf)) { return $null }
  return $candidate
}

$repoRoot = [System.IO.Path]::GetFullPath($Repo).TrimEnd('\')
$installRoot = [System.IO.Path]::GetFullPath($InstallDir).TrimEnd('\')
$resources = Join-Path $installRoot 'resources'
$originalAsar = Join-Path $resources 'app.asar'
$originalUnpacked = Join-Path $resources 'app.asar.unpacked'
$outRoot = [System.IO.Path]::GetFullPath($OutDir).TrimEnd('\')

$bunPath = Resolve-BunPath $Bun
$asarPath = Resolve-AsarPath $AsarCli

Write-Host 'OpenCode Desktop: virtual project folders v0.1.1 (build)'
Write-Host "Repository:   $repoRoot"
Write-Host "Installation: $installRoot"
Write-Host "bun:          $bunPath"
Write-Host "asar:         $asarPath"

Write-Step 'Checking the pristine 2.4.2 installation'
$exePath = Join-Path $installRoot 'OpenCode.exe'
if (-not (Test-Path -LiteralPath $exePath -PathType Leaf)) {
  Stop-WithError "OpenCode.exe was not found in '$installRoot'. Pass -InstallDir explicitly."
}
if (-not (Test-Path -LiteralPath $originalAsar -PathType Leaf)) {
  Stop-WithError "resources\app.asar was not found in '$resources'."
}
if (-not (Test-Path -LiteralPath $originalUnpacked -PathType Container)) {
  Stop-WithError "resources\app.asar.unpacked was not found in '$resources'."
}
$version = (Get-Item -LiteralPath $exePath).VersionInfo.FileVersion
if ($version -ne $supportedVersion) {
  Stop-WithError "Unsupported OpenCode version '$version'. This build is only for $supportedVersion."
}
$pristineHash = Get-Sha256 $originalAsar
$pristineSize = (Get-Item -LiteralPath $originalAsar).Length
if ($pristineHash -ne $originalAsarSha256 -or $pristineSize -ne $originalAsarSize) {
  Stop-WithError "Installed app.asar is not the pristine $supportedVersion payload.`n  sha256: $pristineHash`n  size:   $pristineSize`nBuild from a clean installation or restore it first."
}
Write-Host "    app.asar $pristineHash"

Write-Step 'Checking the source tree'
foreach ($relative in @(
  'packages\app\src\shell\titlebar\virtual-projects.tsx',
  'packages\app\src\shell\titlebar\sidebar-customized.tsx',
  'packages\app\src\runtime\i18n\en.ts',
  'packages\app\src\runtime\i18n\ru.ts'
)) {
  $path = Join-Path $repoRoot $relative
  if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { Stop-WithError "Source file not found: $path" }
}
$appDir = Join-Path $repoRoot 'packages\app'
$desktopDir = Join-Path $repoRoot 'packages\desktop'
$rendererRoot = Join-Path $desktopDir 'src\renderer'
$builtRenderer = Join-Path $rendererRoot (Join-Path $buildDirName 'renderer')

Write-Step 'Typechecking packages/app'
$typecheckPath = Join-Path $appDir 'src\custom-elements.d.ts'
$typecheckStub = Resolve-LinkStub $typecheckPath
$typecheckBackup = $null
if ($typecheckStub) {
  $typecheckBackup = [System.IO.File]::ReadAllBytes($typecheckPath)
  Copy-Item -LiteralPath $typecheckStub -Destination $typecheckPath -Force
  Write-Host "    resolved declaration link: $typecheckStub"
}
$typecheckExit = 1
try {
  Push-Location $appDir
  try {
    & $bunPath run typecheck:tsc
    $typecheckExit = $LASTEXITCODE
  } finally {
    Pop-Location
  }
} finally {
  if ($null -ne $typecheckBackup) {
    [System.IO.File]::WriteAllBytes($typecheckPath, $typecheckBackup)
    Write-Host '    declaration link restored'
  }
}
if ($typecheckExit -ne 0) { Stop-WithError "Typecheck failed (exit $typecheckExit)." }

Write-Step 'Building the renderer'
$env:CI = '1'
$env:OPENCODE_CHANNEL = 'prod'
$env:OPENCODE_VERSION = $supportedVersion
if (Test-Path -LiteralPath $builtRenderer) { Remove-Item -LiteralPath $builtRenderer -Recurse -Force }
$buildExit = 1
Push-Location $desktopDir
try {
  & $bunPath x electron-vite build --outDir $buildDirName
  $buildExit = $LASTEXITCODE
} finally {
  Pop-Location
}
if ($buildExit -ne 0) { Stop-WithError "Renderer build failed (exit $buildExit)." }
if (-not (Test-Path -LiteralPath (Join-Path $builtRenderer 'index.html') -PathType Leaf)) {
  Stop-WithError "The renderer build produced no index.html in $builtRenderer."
}
$builtFiles = (Get-ChildItem -LiteralPath $builtRenderer -Recurse -File | Measure-Object).Count
if ($builtFiles -lt 1000) { Stop-WithError "The renderer build looks incomplete ($builtFiles files)." }
Write-Host "    $builtFiles files"

$tempRoot = Join-Path $env:TEMP ('opencode-vp-build-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tempRoot | Out-Null
$succeeded = $false

try {
  Write-Step 'Extracting the pristine payload'
  $pristineCopy = Join-Path $tempRoot 'original.asar'
  Copy-Item -LiteralPath $originalAsar -Destination $pristineCopy
  Copy-Item -LiteralPath $originalUnpacked -Destination (Join-Path $tempRoot 'original.asar.unpacked') -Recurse
  $extractPristine = Join-Path $tempRoot 'pristine'
  $extractStage = Join-Path $tempRoot 'stage'
  & $bunPath $asarPath extract $pristineCopy $extractPristine
  if ($LASTEXITCODE -ne 0) { Stop-WithError 'Extracting the pristine app.asar failed.' }
  & $bunPath $asarPath extract $pristineCopy $extractStage
  if ($LASTEXITCODE -ne 0) { Stop-WithError 'Extracting the staging copy failed.' }
  $pristineRenderer = Join-Path $extractPristine 'out\renderer'
  if (-not (Test-Path -LiteralPath $pristineRenderer -PathType Container)) {
    Stop-WithError 'The pristine app.asar has no out/renderer directory.'
  }

  Write-Step 'Replacing out/renderer'
  $stageRenderer = Join-Path $extractStage 'out\renderer'
  Remove-Item -LiteralPath $stageRenderer -Recurse -Force
  Copy-Item -LiteralPath $builtRenderer -Destination $stageRenderer -Recurse

  Write-Step 'Resolving symlinked public assets'
  # The checkout stores symlinked public assets as small text files that hold the link target. They are
  # copied into the renderer verbatim, so they must be resolved from packages/app/public, not from the
  # staged copy where the relative target no longer exists.
  $publicDir = Join-Path $appDir 'public'
  if (-not (Test-Path -LiteralPath $publicDir -PathType Container)) {
    Stop-WithError "The public asset directory was not found: $publicDir"
  }
  $substituted = New-Object System.Collections.Generic.List[string]
  foreach ($file in Get-ChildItem -LiteralPath $publicDir -Recurse -File) {
    $target = Resolve-LinkStub $file.FullName
    if (-not $target) { continue }
    $relative = $file.FullName.Substring($publicDir.Length + 1)
    $staged = Join-Path $stageRenderer $relative
    if (-not (Test-Path -LiteralPath $staged -PathType Leaf)) {
      Stop-WithError "The renderer is missing the public asset '$relative'."
    }
    Copy-Item -LiteralPath $target -Destination $staged -Force
    $substituted.Add($relative)
  }
  if ($substituted.Count -eq 0) {
    Stop-WithError 'No symlinked public assets were found; the checkout looks incomplete.'
  }
  Write-Host "    $($substituted.Count) files"
  foreach ($relative in $substituted) {
    $pristineFile = Join-Path $pristineRenderer $relative
    if (-not (Test-Path -LiteralPath $pristineFile -PathType Leaf)) {
      Stop-WithError "The pristine 2.4.2 payload has no renderer file '$relative' to compare with."
    }
    if ((Get-Sha256 $pristineFile) -ne (Get-Sha256 (Join-Path $stageRenderer $relative))) {
      Stop-WithError "Public asset '$relative' does not match the file shipped in 2.4.2."
    }
  }

  Write-Step 'Packing app.asar'
  $outStage = Join-Path $tempRoot 'out'
  New-Item -ItemType Directory -Path $outStage | Out-Null
  $packedAsar = Join-Path $outStage 'app.asar'
  & $bunPath $asarPath pack $extractStage $packedAsar --unpack-dir $unpackDirs
  if ($LASTEXITCODE -ne 0) { Stop-WithError 'Packing app.asar failed.' }
  $packedUnpacked = Join-Path $outStage 'app.asar.unpacked'
  $packedUnpackedFiles = (Get-ChildItem -LiteralPath $packedUnpacked -Recurse -File | Measure-Object).Count
  if ($packedUnpackedFiles -ne $expectedUnpackedFiles) {
    Stop-WithError "Expected $expectedUnpackedFiles unpacked files, found $packedUnpackedFiles."
  }

  Write-Step 'Verifying the packed app.asar'
  $extractVerify = Join-Path $tempRoot 'verify'
  & $bunPath $asarPath extract $packedAsar $extractVerify
  if ($LASTEXITCODE -ne 0) { Stop-WithError 'Extracting the packed app.asar for verification failed.' }
  & $bunPath (Join-Path $scriptRoot 'verify.mjs') $extractPristine $extractVerify $stageRenderer $originalUnpacked $packedUnpacked
  if ($LASTEXITCODE -ne 0) { Stop-WithError 'Byte-level verification failed; see the report above.' }

  $mainHash = Get-Sha256 (Join-Path $extractVerify 'out\main\index.js')
  if ($mainHash -ne $originalMainSha256) {
    Stop-WithError "out/main/index.js is not the pristine 2.4.2 file ($mainHash)."
  }
  $preloadHash = Get-Sha256 (Join-Path $extractVerify 'out\preload\index.cjs')
  if ($preloadHash -ne $originalPreloadSha256) {
    Stop-WithError "out/preload/index.cjs is not the pristine 2.4.2 file ($preloadHash)."
  }
  Write-Host '    main, preload, native payload and unpacked files match 2.4.2'

  Write-Step 'Publishing dist'
  if (-not (Test-Path -LiteralPath $outRoot -PathType Container)) {
    New-Item -ItemType Directory -Path $outRoot | Out-Null
  }
  $distAsar = Join-Path $outRoot 'app.asar'
  Copy-Item -LiteralPath $packedAsar -Destination $distAsar -Force
  $distHash = Get-Sha256 $distAsar
  $distSize = (Get-Item -LiteralPath $distAsar).Length
  Set-Content -LiteralPath (Join-Path $outRoot 'app.asar.sha256') -Value ("{0}  app.asar" -f $distHash) -Encoding ASCII

  $sourceCommit = ''
  Push-Location $repoRoot
  try {
    $sourceCommit = (& git rev-parse HEAD 2>$null)
  } finally {
    Pop-Location
  }
  if (-not $sourceCommit) { $sourceCommit = 'unknown' }

  $meta = [ordered]@{
    product = 'OpenCode Desktop'
    version = $supportedVersion
    artifact = 'app.asar'
    sha256 = $distHash
    size = $distSize
    originalAsarSha256 = $originalAsarSha256
    mainSha256 = $mainHash
    preloadSha256 = $preloadHash
    unpackedFiles = $packedUnpackedFiles
    replacedPath = 'out/renderer'
    rendererFiles = (Get-ChildItem -LiteralPath $stageRenderer -Recurse -File | Measure-Object).Count
    resolvedPublicAssets = $substituted.Count
    sourceCommit = "$sourceCommit".Trim()
    builtAtUtc = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ')
  }
  $json = ($meta | ConvertTo-Json -Depth 3) + [Environment]::NewLine
  $utf8 = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText((Join-Path $outRoot 'app.asar.meta.json'), $json, $utf8)

  $succeeded = $true

  Write-Host ''
  Write-Host 'Build complete.' -ForegroundColor Green
  Write-Host "  artifact: $distAsar"
  Write-Host "  sha256:   $distHash"
  Write-Host "  size:     $distSize bytes"
  Write-Host "  manifest: $(Join-Path $outRoot 'app.asar.meta.json')"
} finally {
  if ($succeeded) {
    foreach ($buildOutput in @((Join-Path $rendererRoot $buildDirName), (Join-Path $desktopDir $buildDirName))) {
      if (Test-Path -LiteralPath $buildOutput) {
        Remove-Item -LiteralPath $buildOutput -Recurse -Force
      }
    }
    Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
  } else {
    Write-Host ''
    Write-Host "Build directory kept for diagnostics: $tempRoot"
  }
}
