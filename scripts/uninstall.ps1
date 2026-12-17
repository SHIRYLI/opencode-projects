#requires -Version 5.1
<#
.SYNOPSIS
  Removes the OpenCode Projects v0.2.0 plugin, or rolls back to a backup copy.

.DESCRIPTION
  By default the installed plugin folder <data>\plugins\opencode-projects is moved
  to <data>\plugin-backups\opencode-projects-removed-<timestamp> so it is kept out
  of the plugins folder and can be restored later. Process termination is never
  performed. OpenCode's own files and databases are not touched. Folder and
  session assignments stay in OpenCode's plugin-scoped Store and are reused if
  the plugin is installed again.

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1 -RestoreBackup "$env:APPDATA\rune-opencode.stable\plugin-backups\opencode-projects-20261218-120000"
#>
[CmdletBinding()]
param(
    [ValidateSet('stable', 'beta', 'dev')]
    [string]$Channel = 'stable',
    [string]$DataDir = '',
    [string]$RestoreBackup = '',
    [switch]$Purge,
    [switch]$Force
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Resolve-AppData {
    if ($env:APPDATA) { return $env:APPDATA }
    $folder = [Environment]::GetFolderPath('ApplicationData')
    if (-not $folder) { throw 'Cannot determine the application data folder. Pass -DataDir explicitly.' }
    return $folder
}

function Resolve-DataDir {
    if ($DataDir) { return [System.IO.Path]::GetFullPath($DataDir) }
    $appData = Resolve-AppData
    switch ($Channel) {
        'stable' { return (Join-Path $appData 'rune-opencode.stable') }
        'beta' { return (Join-Path $appData 'rune-opencode.beta') }
        'dev' { return (Join-Path $appData 'rune-opencode') }
    }
    throw "Unknown channel: $Channel"
}

function Get-OpenCodeProcesses {
    return @(Get-Process -Name 'opencode-desktop' -ErrorAction SilentlyContinue)
}

$running = @(Get-OpenCodeProcesses)
if ($running.Count -gt 0 -and -not $Force) {
    $pids = ($running | ForEach-Object { $_.Id }) -join ', '
    throw "OpenCode Desktop is running (PID $pids). Close it normally first, or pass -Force. This script never terminates processes."
}

$resolvedDataDir = Resolve-DataDir
$pluginsRoot = Join-Path $resolvedDataDir 'plugins'
$target = Join-Path $pluginsRoot 'opencode-projects'
$backupRoot = Join-Path $resolvedDataDir 'plugin-backups'

if ($RestoreBackup) {
    $backup = [System.IO.Path]::GetFullPath($RestoreBackup)
    if (-not (Test-Path -LiteralPath (Join-Path $backup 'plugin.toml'))) {
        throw "Backup folder does not contain plugin.toml: $backup"
    }
    if (Test-Path -LiteralPath $target) {
        New-Item -ItemType Directory -Force -Path $backupRoot | Out-Null
        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
        $removed = Join-Path $backupRoot ("opencode-projects-removed-$stamp")
        $suffix = 1
        while (Test-Path -LiteralPath $removed) {
            $removed = Join-Path $backupRoot ("opencode-projects-removed-$stamp-" + $suffix)
            $suffix++
        }
        New-Item -ItemType Directory -Force -Path $removed | Out-Null
        Copy-Item -Path (Join-Path $target '*') -Destination $removed -Recurse -Force
        Remove-Item -LiteralPath $target -Recurse -Force
        Write-Host "Current installation saved to: $removed"
    }
    New-Item -ItemType Directory -Force -Path $pluginsRoot | Out-Null
    New-Item -ItemType Directory -Force -Path $target | Out-Null
    Copy-Item -Path (Join-Path $backup '*') -Destination $target -Recurse -Force
    Write-Host "Restored plugin backup from: $backup"
    Write-Host "Installed at: $target"
    Write-Host 'The app hashes plugin files, so changing the folder may ask for approval again on the next launch.'
    exit 0
}

if (-not (Test-Path -LiteralPath $target)) {
    Write-Host "OpenCode Projects is not installed at: $target"
    Write-Host 'Nothing to remove. Folder data in OpenCode was not touched.'
    exit 0
}

if ($Purge) {
    Remove-Item -LiteralPath $target -Recurse -Force
    Write-Host "Removed: $target"
} else {
    New-Item -ItemType Directory -Force -Path $backupRoot | Out-Null
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $removed = Join-Path $backupRoot ("opencode-projects-removed-$stamp")
    $suffix = 1
    while (Test-Path -LiteralPath $removed) {
        $removed = Join-Path $backupRoot ("opencode-projects-removed-$stamp-" + $suffix)
        $suffix++
    }
    Move-Item -LiteralPath $target -Destination $removed
    Write-Host "Removed from the plugins folder; copy kept at:"
    Write-Host "  $removed"
    Write-Host "Restore it with: scripts\uninstall.ps1 -RestoreBackup `"$removed`""
}

Write-Host ''
Write-Host 'OpenCode Desktop itself was not modified.'
Write-Host 'Folders and session assignments remain in OpenCode''s plugin-scoped Store'
Write-Host '(plugin.opencode-projects) and are reused if the plugin is installed again.'
