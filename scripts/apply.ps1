#requires -Version 5.1
<#
.SYNOPSIS
  Installs the "virtual project folders" build of OpenCode Desktop 2.4.2.

.DESCRIPTION
  Replaces exactly one file, resources\app.asar, with the prepared artifact. The artifact contains the
  pristine 2.4.2 main/preload/native payload; only out/renderer differs. The script never touches the
  database, settings, history, session folders or app.asar.unpacked.

  Safety rules:
    * only OpenCode Desktop 2.4.2 is accepted (version and SHA-256 of the installed app.asar are checked);
    * the artifact is verified against dist\app.asar.sha256 before anything is written;
    * a backup is created once and never overwritten;
    * the script refuses to run while any process from the installation is alive (it never kills processes);
    * the replacement is staged next to the target and moved into place only after its checksum matches.

.EXAMPLE
  .\apply.ps1

.EXAMPLE
  .\apply.ps1 -InstallDir 'D:\Apps\OpenCode' -Artifact 'D:\drop\app.asar'
#>
[CmdletBinding()]
param(
  [string]$InstallDir = '',
  [string]$Artifact = '',
  [string]$Checksum = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# $PSScriptRoot is not populated inside param() defaults when the script runs with -File.
$scriptRoot = $PSScriptRoot
if (-not $scriptRoot) { $scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path }
if (-not $InstallDir) { $InstallDir = Join-Path $env:LOCALAPPDATA 'Programs\ai.opencode.desktop' }
if (-not $Artifact) { $Artifact = Join-Path $scriptRoot '..\dist\app.asar' }
if (-not $Checksum) { $Checksum = Join-Path $scriptRoot '..\dist\app.asar.sha256' }

$supportedVersion = '2.4.2'
$originalSha256 = 'A708A3E7DC2EA844E6ACF69E15E5EE683D99D8D3B7BB255A94551CE58F7D8E4B'
$originalSize = 254937425
$backupName = 'app.asar.backup-2.4.2-original'

function Stop-WithError([string]$Message) {
  Write-Host ''
  Write-Host "ERROR: $Message" -ForegroundColor Red
  exit 1
}

function Write-Step([string]$Message) {
  Write-Host "==> $Message"
}

function Get-Sha256([string]$Path) {
  return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}

$installRoot = [System.IO.Path]::GetFullPath($InstallDir).TrimEnd('\')
$exePath = Join-Path $installRoot 'OpenCode.exe'
$resources = Join-Path $installRoot 'resources'
$target = Join-Path $resources 'app.asar'
$backup = Join-Path $resources $backupName
$incoming = Join-Path $resources 'app.asar.incoming'

Write-Host 'OpenCode Desktop: virtual project folders v0.1.1 (apply)'
Write-Host "Installation: $installRoot"

Write-Step 'Checking the installation'
if (-not (Test-Path -LiteralPath $exePath -PathType Leaf)) {
  Stop-WithError "OpenCode.exe was not found in '$installRoot'. Pass -InstallDir explicitly."
}
if (-not (Test-Path -LiteralPath $target -PathType Leaf)) {
  Stop-WithError "resources\app.asar was not found in '$resources'."
}

$version = (Get-Item -LiteralPath $exePath).VersionInfo.FileVersion
if ($version -ne $supportedVersion) {
  Stop-WithError "Unsupported OpenCode version '$version'. This build is only for $supportedVersion."
}

Write-Step 'Checking the artifact'
if (-not (Test-Path -LiteralPath $Artifact -PathType Leaf)) {
  Stop-WithError "Artifact not found: $Artifact"
}
if (-not (Test-Path -LiteralPath $Checksum -PathType Leaf)) {
  Stop-WithError "Checksum file not found: $Checksum"
}

$checksumLines = @(Get-Content -LiteralPath $Checksum -TotalCount 1)
if ($checksumLines.Count -eq 0) {
  Stop-WithError "Checksum file is empty: $Checksum"
}
$checksumFields = @($checksumLines[0] -split '\s+')
if ($checksumFields.Count -eq 0 -or -not $checksumFields[0]) {
  Stop-WithError "Malformed checksum file: $Checksum"
}
$expectedArtifactHash = $checksumFields[0].ToUpperInvariant()
if ($expectedArtifactHash -notmatch '^[0-9A-F]{64}$') {
  Stop-WithError "Malformed checksum file: $Checksum"
}

$artifactHash = Get-Sha256 $Artifact
if ($artifactHash -ne $expectedArtifactHash) {
  Stop-WithError "Artifact checksum mismatch.`n  expected: $expectedArtifactHash`n  actual:   $artifactHash"
}
Write-Host "    app.asar  $artifactHash"

Write-Step 'Checking the installed payload'
$currentHash = Get-Sha256 $target
$currentSize = (Get-Item -LiteralPath $target).Length

if ($currentHash -eq $artifactHash) {
  if (-not (Test-Path -LiteralPath $backup -PathType Leaf)) {
    Stop-WithError "The build is already installed, but the original backup is missing. Restore 2.4.2 with the OpenCode installer."
  }
  if ((Get-Sha256 $backup) -ne $originalSha256) {
    Stop-WithError "The backup has an unexpected checksum; refusing to continue."
  }
  Write-Host ''
  Write-Host 'Already installed. Nothing to do.' -ForegroundColor Green
  Write-Host "Backup: $backup"
  exit 0
}

if ($currentHash -ne $originalSha256) {
  Stop-WithError "Installed app.asar is not the pristine 2.4.2 build.`n  installed: $currentHash`n  pristine:  $originalSha256`nRestore 2.4.2 from your own backup or the installer before applying."
}
if ($currentSize -ne $originalSize) {
  Stop-WithError "Installed app.asar has an unexpected size ($currentSize bytes, expected $originalSize)."
}

$conpty = Join-Path $resources 'app.asar.unpacked\node_modules\@lydell\node-pty-win32-x64\prebuilds\win32-x64\conpty.node'
$ffi = Join-Path $resources 'app.asar.unpacked\node_modules\@yuuang\ffi-rs-win32-x64-msvc\ffi-rs.win32-x64-msvc.node'
if (-not (Test-Path -LiteralPath $conpty -PathType Leaf) -or -not (Test-Path -LiteralPath $ffi -PathType Leaf)) {
  Stop-WithError "resources\app.asar.unpacked looks incomplete. Reinstall OpenCode $supportedVersion and try again."
}

Write-Step 'Checking for running processes'
$prefix = $installRoot + '\'
$running = @(Get-Process -ErrorAction SilentlyContinue | Where-Object {
  $path = $null
  try { $path = $_.Path } catch { $path = $null }
  if (-not $path) { $false } else { $path.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase) }
})
if ($running.Count -gt 0) {
  $list = ($running | ForEach-Object { "  $($_.ProcessName) (pid $($_.Id))" }) -join [Environment]::NewLine
  Stop-WithError "OpenCode is running. Close it completely and run this script again. Processes are never terminated by this script.`n$list"
}

Write-Step 'Creating the backup'
if (Test-Path -LiteralPath $backup -PathType Leaf) {
  $backupHash = Get-Sha256 $backup
  if ($backupHash -ne $originalSha256) {
    Stop-WithError "Existing backup has an unexpected checksum.`n  $backup`n  $backupHash`nMove it away manually if you are sure it is obsolete."
  }
  Write-Host "    keeping the existing backup: $backup"
} else {
  Copy-Item -LiteralPath $target -Destination $backup
  if ((Get-Sha256 $backup) -ne $originalSha256) {
    Remove-Item -LiteralPath $backup -Force -ErrorAction SilentlyContinue
    Stop-WithError "Backup verification failed; the installation was not changed."
  }
  Write-Host "    created: $backup"
}

Write-Step 'Installing the artifact'
try {
  if (Test-Path -LiteralPath $incoming) {
    Remove-Item -LiteralPath $incoming -Force
  }
  Copy-Item -LiteralPath $Artifact -Destination $incoming
  if ((Get-Sha256 $incoming) -ne $artifactHash) {
    Stop-WithError "The staged copy failed verification; the installation was not changed."
  }
  Move-Item -LiteralPath $incoming -Destination $target -Force
} finally {
  if (Test-Path -LiteralPath $incoming) {
    Remove-Item -LiteralPath $incoming -Force -ErrorAction SilentlyContinue
  }
}

$finalHash = Get-Sha256 $target
if ($finalHash -ne $artifactHash) {
  Stop-WithError "Post-install verification failed (installed $finalHash). Run .\restore.ps1 now."
}

Write-Host ''
Write-Host 'Installed successfully.' -ForegroundColor Green
Write-Host "  app.asar: $finalHash"
Write-Host "  backup:   $backup"
Write-Host ''
Write-Host 'Start OpenCode. Virtual folders appear in the sidebar under "Projects".'
Write-Host 'To roll back, close OpenCode and run: .\restore.ps1'
