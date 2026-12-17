#requires -Version 5.1
<#
.SYNOPSIS
  Installs OpenCode Projects v0.2.0 as an OpenCode Desktop plugin.

.DESCRIPTION
  Copies plugin\opencode-projects to <data>\plugins\opencode-projects, optionally
  imports v0.1.x folders from a copy of drafts.sqlite and the server database into
  the installed plugin's legacy-data.js, and prints the SHA-256 of every installed
  file. It never patches OpenCode, never terminates processes, and never writes to
  drafts.sqlite, opencode.db or OpenCode's own opencode.sqlite.

  The stable channel keeps its data in %APPDATA%\rune-opencode.stable on Windows,
  beta in %APPDATA%\rune-opencode.beta and dev in %APPDATA%\rune-opencode.

  After installation, start OpenCode Desktop and approve the plugin when prompted
  (Enable). The app hashes the plugin files; a changed file asks again.

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1 -WaitMinutes 10

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1 -NoMigration
#>
[CmdletBinding()]
param(
    [ValidateSet('stable', 'beta', 'dev')]
    [string]$Channel = 'stable',
    [string]$DataDir = '',
    [string]$Source = '',
    [string]$Drafts = '',
    [string]$ServerDb = '',
    [switch]$NoMigration,
    [int]$WaitMinutes = 0,
    [switch]$Force,
    [string]$StateRoot = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$scriptRoot = $PSScriptRoot
if (-not $scriptRoot) { $scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path }
$root = Split-Path -Parent $scriptRoot
if (-not $Source) { $Source = Join-Path $root 'plugin\opencode-projects' }
if (-not $StateRoot) { $StateRoot = $root }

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

function Assert-NodeForMigration {
    $node = Get-Command node -ErrorAction SilentlyContinue
    if (-not $node) {
        throw 'Node.js 22.5 or newer is required for the v0.1.x import. Install Node.js, pass -NoMigration, or run the migration separately with node scripts\migrate-v0.1.mjs.'
    }
    $versionText = (& node --version 2>$null | Out-String).Trim()
    if ($versionText -notmatch '^v?(\d+)\.(\d+)') {
        throw "Cannot parse Node.js version: $versionText"
    }
    $major = [int]$Matches[1]
    $minor = [int]$Matches[2]
    if ($major -lt 22 -or ($major -eq 22 -and $minor -lt 5)) {
        throw "Node.js 22.5 or newer is required for node:sqlite (found $versionText). Pass -NoMigration to install without importing v0.1.x data."
    }
}

# ---------------------------------------------------------------------------
# Validate the source plugin
# ---------------------------------------------------------------------------

foreach ($file in @('plugin.toml', 'init.js', 'lib.js', 'legacy-data.js', 'locales\en.json', 'locales\ru.json')) {
    if (-not (Test-Path -LiteralPath (Join-Path $Source $file))) {
        throw "Plugin source is incomplete: missing $file in $Source"
    }
}

$manifest = Get-Content -LiteralPath (Join-Path $Source 'plugin.toml') -Raw -Encoding UTF8
if ($manifest -notmatch '(?m)^\s*id\s*=\s*"opencode-projects"\s*$') {
    throw 'Plugin manifest does not declare id = "opencode-projects".'
}
if (-not ($manifest -match '(?m)^\s*version\s*=\s*"([^"]+)"\s*$')) {
    throw 'Plugin manifest does not declare a version.'
}
$pluginVersion = $Matches[1]
if (-not ($manifest -match '(?m)^\s*entry\s*=\s*"([^"]+)"\s*$')) {
    throw 'Plugin manifest does not declare an entry file.'
}
if ($Matches[1] -ne 'init.js') {
    throw "Unexpected plugin entry: $($Matches[1])"
}

# ---------------------------------------------------------------------------
# Resolve the data directory and check for running OpenCode processes
# ---------------------------------------------------------------------------

$resolvedDataDir = Resolve-DataDir
$pluginsRoot = Join-Path $resolvedDataDir 'plugins'
$target = Join-Path $pluginsRoot 'opencode-projects'
$backupRoot = Join-Path $resolvedDataDir 'plugin-backups'

$deadline = (Get-Date).AddMinutes($WaitMinutes)
while (@(Get-OpenCodeProcesses).Count -gt 0 -and (Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 2
}
$running = @(Get-OpenCodeProcesses)
if ($running.Count -gt 0) {
    $pids = ($running | ForEach-Object { $_.Id }) -join ', '
    if (-not $Force) {
        throw "OpenCode Desktop is running (PID $pids). Close it normally first, or use -WaitMinutes to wait for it to exit. This script never terminates processes."
    }
    Write-Warning "OpenCode Desktop is running (PID $pids); installing anyway because -Force was passed."
}

# ---------------------------------------------------------------------------
# Decide whether the v0.1.x migration will run
# ---------------------------------------------------------------------------

$appData = Resolve-AppData
$homeDir = $env:USERPROFILE
if (-not $homeDir) { $homeDir = [Environment]::GetFolderPath('UserProfile') }

$draftsExplicit = [bool]$Drafts
$draftsPath = if ($Drafts) { $Drafts } else { Join-Path $appData 'ai.opencode.desktop\drafts.sqlite' }
$serverExplicit = [bool]$ServerDb
$serverDbPath = if ($ServerDb) { $ServerDb } else { Join-Path $homeDir '.local\share\opencode\opencode.db' }

$wantsMigration = $false
if (-not $NoMigration) {
    if ($draftsExplicit) {
        if (-not (Test-Path -LiteralPath $draftsPath)) {
            throw "The drafts database passed with -Drafts was not found: $draftsPath"
        }
        $wantsMigration = $true
    } elseif (Test-Path -LiteralPath $draftsPath) {
        $wantsMigration = $true
    }
}

if ($wantsMigration) {
    if (-not (Test-Path -LiteralPath $serverDbPath)) {
        if ($serverExplicit) {
            throw "The server database passed with -ServerDb was not found: $serverDbPath"
        }
        throw "A v0.1.x desktop profile was found ($draftsPath) but the OpenCode server database was not found ($serverDbPath). Pass -ServerDb <path> or -NoMigration."
    }
    Assert-NodeForMigration
}

# ---------------------------------------------------------------------------
# Install into place (transactional: keep a backup and restore on failure)
# ---------------------------------------------------------------------------

New-Item -ItemType Directory -Force -Path $pluginsRoot | Out-Null
$staging = Join-Path $pluginsRoot ('.opencode-projects-staging-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
$backupDir = ''
$installed = $false
$migrationRan = $false

try {
    Copy-Item -LiteralPath $Source -Destination $staging -Recurse -Force

    if (Test-Path -LiteralPath $target) {
        New-Item -ItemType Directory -Force -Path $backupRoot | Out-Null
        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
        $backupDir = Join-Path $backupRoot ("opencode-projects-$stamp")
        $suffix = 1
        while (Test-Path -LiteralPath $backupDir) {
            $backupDir = Join-Path $backupRoot ("opencode-projects-$stamp-" + $suffix)
            $suffix++
        }
        New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
        Copy-Item -Path (Join-Path $target '*') -Destination $backupDir -Recurse -Force
        Remove-Item -LiteralPath $target -Recurse -Force
    }

    Move-Item -LiteralPath $staging -Destination $target
    $installed = $true

    if ($wantsMigration) {
        $migrate = Join-Path $scriptRoot 'migrate-v0.1.mjs'
        if (-not (Test-Path -LiteralPath $migrate)) {
            throw "Migration script not found: $migrate"
        }
        Write-Host "Importing v0.1.x folders from a read-only copy of $draftsPath ..."
        & node $migrate --drafts $draftsPath --server-db $serverDbPath --out $target
        if ($LASTEXITCODE -ne 0) {
            throw "Migration failed with exit code $LASTEXITCODE. The source databases were not modified."
        }
        $migrationRan = $true
    }
} catch {
    $failure = $_
    Write-Warning "Installation failed; restoring the previous state."
    if ($installed -or (Test-Path -LiteralPath $target)) {
        Remove-Item -LiteralPath $target -Recurse -Force -ErrorAction SilentlyContinue
    }
    if ($backupDir -and (Test-Path -LiteralPath $backupDir)) {
        New-Item -ItemType Directory -Force -Path $target | Out-Null
        Copy-Item -Path (Join-Path $backupDir '*') -Destination $target -Recurse -Force
        Write-Warning "Previous installation restored from $backupDir"
    }
    throw $failure
} finally {
    if (Test-Path -LiteralPath $staging) {
        Remove-Item -LiteralPath $staging -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# ---------------------------------------------------------------------------
# State file and report
# ---------------------------------------------------------------------------

$files = @()
$installedFiles = Get-ChildItem -LiteralPath $target -Recurse -File | Sort-Object FullName
foreach ($file in $installedFiles) {
    $relative = $file.FullName.Substring($target.Length + 1).Replace('\', '/')
    $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    $files += [pscustomobject]@{ path = $relative; sha256 = $hash; bytes = $file.Length }
}

if (-not (Test-Path -LiteralPath $StateRoot)) {
    New-Item -ItemType Directory -Force -Path $StateRoot | Out-Null
}
$statePath = Join-Path $StateRoot 'install-state.json'
$state = [ordered]@{
    plugin = 'opencode-projects'
    version = $pluginVersion
    channel = $Channel
    installedAt = (Get-Date).ToString('o')
    dataDir = $resolvedDataDir
    pluginDir = $target
    backupDir = $backupDir
    migrationRan = $migrationRan
    files = $files
}
$state | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $statePath -Encoding UTF8

Write-Host ''
Write-Host "Installed OpenCode Projects v$pluginVersion into:"
Write-Host "  $target"
if ($backupDir) {
    Write-Host "Previous installation backed up to:"
    Write-Host "  $backupDir"
}
if ($wantsMigration) {
    Write-Host "Imported v0.1.x folders into the installed legacy-data.js (stays on this machine)."
} else {
    Write-Host "No v0.1.x import was run (starting with existing or empty plugin data)."
}
Write-Host ''
Write-Host 'Installed files (SHA-256):'
foreach ($entry in $files) {
    $note = ''
    if ($entry.path -eq 'legacy-data.js' -and $migrationRan) { $note = '  (local migration data, not for publishing)' }
    Write-Host ("  {0}  {1}{2}" -f $entry.sha256, $entry.path, $note)
}
Write-Host ''
Write-Host 'Next steps:'
Write-Host '  1. Start OpenCode Desktop.'
Write-Host '  2. When asked to enable "OpenCode Projects", review the source path and approve it.'
Write-Host '     (The plugin requests no capabilities: plugin.toml declares none.)'
Write-Host '     The approval is tied to the SHA-256 of these files; changing a file asks again.'
Write-Host '  3. The "Projects" section appears in the sidebar.'
Write-Host ''
Write-Host "State written to: $statePath"
Write-Host 'OpenCode itself was not modified. To remove the plugin, run scripts\uninstall.ps1.'
Write-Host 'The v0.1.x draft and server databases were only read through temporary copies.'
