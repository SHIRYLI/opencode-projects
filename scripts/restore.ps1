#requires -Version 5.1
<#
.SYNOPSIS
  Restores the pristine OpenCode Desktop 2.4.2 resources\app.asar from the backup made by apply.ps1.

.DESCRIPTION
  Only resources\app.asar is restored. The database, settings, history, session folders and
  app.asar.unpacked are not touched. The script refuses to run while any process from the
  installation is alive; it never kills processes.

.EXAMPLE
  .\restore.ps1

.EXAMPLE
  .\restore.ps1 -InstallDir 'D:\Apps\OpenCode'
#>
[CmdletBinding()]
param(
  [string]$InstallDir = '',
  [string]$Backup = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# $PSScriptRoot is not populated inside param() defaults when the script runs with -File.
if (-not $InstallDir) { $InstallDir = Join-Path $env:LOCALAPPDATA 'Programs\ai.opencode.desktop' }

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
if ($Backup) {
  $backupPath = [System.IO.Path]::GetFullPath($Backup)
} else {
  $backupPath = Join-Path $resources $backupName
}
$incoming = Join-Path $resources 'app.asar.incoming'

Write-Host 'OpenCode Desktop: virtual project folders v0.1.1 (restore)'
Write-Host "Installation: $installRoot"

Write-Step 'Checking the installation'
if (-not (Test-Path -LiteralPath $exePath -PathType Leaf)) {
  Stop-WithError "OpenCode.exe was not found in '$installRoot'. Pass -InstallDir explicitly."
}
$version = (Get-Item -LiteralPath $exePath).VersionInfo.FileVersion
if ($version -ne $supportedVersion) {
  Stop-WithError "Unsupported OpenCode version '$version'. A $supportedVersion installation is required."
}

Write-Step 'Checking the backup'
if (-not (Test-Path -LiteralPath $backupPath -PathType Leaf)) {
  Stop-WithError "Backup not found: $backupPath`nReinstall OpenCode $supportedVersion to get a pristine app.asar."
}
$backupHash = Get-Sha256 $backupPath
$backupSize = (Get-Item -LiteralPath $backupPath).Length
if ($backupHash -ne $originalSha256 -or $backupSize -ne $originalSize) {
  Stop-WithError "Backup is not the pristine 2.4.2 payload.`n  file:   $backupPath`n  sha256: $backupHash`n  size:   $backupSize"
}
Write-Host "    $backupHash"

Write-Step 'Checking the current payload'
if (-not (Test-Path -LiteralPath $target -PathType Leaf)) {
  Stop-WithError "resources\app.asar is missing; reinstall OpenCode $supportedVersion."
}
$currentHash = Get-Sha256 $target
$currentSize = (Get-Item -LiteralPath $target).Length
if ($currentHash -eq $originalSha256) {
  Write-Host ''
  Write-Host 'Already pristine. Nothing to do.' -ForegroundColor Green
  exit 0
}
Write-Host "    replacing: $currentHash ($currentSize bytes)"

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

Write-Step 'Restoring app.asar'
try {
  if (Test-Path -LiteralPath $incoming) {
    Remove-Item -LiteralPath $incoming -Force
  }
  Copy-Item -LiteralPath $backupPath -Destination $incoming
  if ((Get-Sha256 $incoming) -ne $originalSha256) {
    Stop-WithError 'The staged copy failed verification; the installation was not changed.'
  }
  Move-Item -LiteralPath $incoming -Destination $target -Force
} finally {
  if (Test-Path -LiteralPath $incoming) {
    Remove-Item -LiteralPath $incoming -Force -ErrorAction SilentlyContinue
  }
}

$finalHash = Get-Sha256 $target
if ($finalHash -ne $originalSha256) {
  Stop-WithError "Post-restore verification failed (installed $finalHash). Reinstall OpenCode $supportedVersion."
}

Write-Host ''
Write-Host 'Restored the pristine 2.4.2 app.asar.' -ForegroundColor Green
Write-Host "  app.asar: $finalHash"
Write-Host ''
Write-Host 'The backup file is kept. Your session folders and history are untouched.'
