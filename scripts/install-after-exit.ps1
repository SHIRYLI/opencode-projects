#requires -Version 5.1
<#
.SYNOPSIS
  Installs the prepared OpenCode Projects v0.1.1 artifact after OpenCode has exited,
  then records the installation state and hashes.

.DESCRIPTION
  This is the manual-handoff wrapper around the verified apply.ps1. It never terminates a
  process: it waits for every process under the installation directory to exit, then calls
  apply.ps1, verifies the installed hash and the original backup, and writes
  install-state.json plus INSTALL-STATUS.md.

  Run it from an external PowerShell window after closing OpenCode normally. A typical run
  takes a few seconds once the application is closed.

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\install-after-exit.ps1

.EXAMPLE
  .\install-after-exit.ps1 -WaitMinutes 60 -Launch
#>
[CmdletBinding()]
param(
  [string]$InstallDir = '',
  [string]$Artifact = '',
  [string]$Checksum = '',
  [int]$WaitMinutes = 30,
  [switch]$Launch,
  [string]$StateRoot = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$scriptRoot = $PSScriptRoot
if (-not $scriptRoot) { $scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path }
if (-not $InstallDir) { $InstallDir = Join-Path $env:LOCALAPPDATA 'Programs\ai.opencode.desktop' }
if (-not $Artifact) { $Artifact = Join-Path $scriptRoot '..\dist\app.asar' }
if (-not $Checksum) { $Checksum = Join-Path $scriptRoot '..\dist\app.asar.sha256' }
if (-not $StateRoot) { $StateRoot = Split-Path -Parent $scriptRoot }

$supportedVersion = '2.4.2'
$modificationVersion = '0.1.1'
$sourceCommit = '77b8147756da34546a396562b0b5c5772be04a70'
$originalSha256 = 'A708A3E7DC2EA844E6ACF69E15E5EE683D99D8D3B7BB255A94551CE58F7D8E4B'
$expectedArtifactSha256 = '1426ABF838FC154BE1FD5A58B5C55A30EA3EF6BBB127C8BDBDCBB82FC7D035F1'
$backupName = 'app.asar.backup-2.4.2-original'

$installRoot = [System.IO.Path]::GetFullPath($InstallDir).TrimEnd('\')
$exePath = Join-Path $installRoot 'OpenCode.exe'
$resources = Join-Path $installRoot 'resources'
$target = Join-Path $resources 'app.asar'
$backup = Join-Path $resources $backupName
$applyPath = Join-Path $scriptRoot 'apply.ps1'

$stateRootFull = [System.IO.Path]::GetFullPath($StateRoot).TrimEnd('\')
$logDir = Join-Path $stateRootFull 'logs'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$logPath = Join-Path $logDir "install-$stamp.log"

function Write-Log([string]$Message) {
  $line = '[{0}] {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message
  Add-Content -LiteralPath $logPath -Value $line -Encoding UTF8
  Write-Host $line
}

function Stop-WithError([string]$Message) {
  Write-Log ('ERROR: ' + $Message)
  throw $Message
}

function Get-Sha256([string]$Path) {
  return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}

function Find-Bun {
  $candidates = @(
    (Join-Path $env:USERPROFILE '.bun\bin\bun.exe')
  )
  foreach ($candidate in $candidates) {
    if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
  }
  $command = Get-Command bun -ErrorAction SilentlyContinue
  if ($command) { return $command.Source }
  return $null
}

function Get-DatabaseSnapshot {
  param(
    [string]$BunPath
  )

  $dataDir = Join-Path $env:USERPROFILE '.local\share\opencode'
  $dbPath = Join-Path $dataDir 'opencode.db'
  if (-not (Test-Path -LiteralPath $dbPath -PathType Leaf)) {
    return [ordered]@{ available = $false; path = $dbPath }
  }
  if (-not $BunPath) {
    return [ordered]@{ available = $false; path = $dbPath; reason = 'bun not found' }
  }

  $probe = Join-Path $logDir ('db-snapshot-' + [guid]::NewGuid().ToString('N') + '.mjs')
  $code = @'
import { Database } from "bun:sqlite"
const db = new Database(process.argv[2], { readonly: true })
const sessions = db.query("select count(*) as n from session_v2").get().n
const projects = db.query("select count(*) as n from project").get().n
const directories = db.query("select distinct directory from session_v2 where directory is not null order by directory").all().map((row) => row.directory)
console.log(JSON.stringify({ sessions, projects, directories }))
'@
  try {
    Set-Content -LiteralPath $probe -Value $code -Encoding UTF8
    $json = & $BunPath $probe $dbPath
    if ($LASTEXITCODE -ne 0) { throw "database probe exited $LASTEXITCODE" }
    $data = $json | ConvertFrom-Json
    return [ordered]@{
      available = $true
      path = $dbPath
      sessions = [int]$data.sessions
      projects = [int]$data.projects
      directories = @($data.directories)
    }
  } catch {
    return [ordered]@{ available = $false; path = $dbPath; reason = $_.Exception.Message }
  } finally {
    Remove-Item -LiteralPath $probe -Force -ErrorAction SilentlyContinue
  }
}

function Get-ConfigSnapshot {
  $configPath = Join-Path $env:USERPROFILE '.config\opencode\opencode.json'
  if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) {
    return [ordered]@{ available = $false; path = $configPath }
  }
  return [ordered]@{
    available = $true
    path = $configPath
    sha256 = Get-Sha256 $configPath
  }
}

Write-Log 'OpenCode Projects v0.1.1: install after exit'
Write-Log "Installation: $installRoot"
Write-Log "Artifact:     $Artifact"
Write-Log "State root:   $stateRootFull"

if (-not (Test-Path -LiteralPath $applyPath -PathType Leaf)) {
  Stop-WithError "apply.ps1 was not found next to this script: $applyPath"
}
if (-not (Test-Path -LiteralPath $exePath -PathType Leaf)) {
  Stop-WithError "OpenCode.exe was not found in '$installRoot'."
}
if (-not (Test-Path -LiteralPath $target -PathType Leaf)) {
  Stop-WithError "resources\app.asar was not found in '$resources'."
}

$version = (Get-Item -LiteralPath $exePath).VersionInfo.FileVersion
if ($version -ne $supportedVersion) {
  Stop-WithError "Unsupported OpenCode version '$version'. This build is only for $supportedVersion."
}

if (-not (Test-Path -LiteralPath $Artifact -PathType Leaf)) {
  Stop-WithError "Artifact not found: $Artifact"
}
if (-not (Test-Path -LiteralPath $Checksum -PathType Leaf)) {
  Stop-WithError "Checksum file not found: $Checksum"
}
$artifactHash = Get-Sha256 $Artifact
if ($artifactHash -ne $expectedArtifactSha256) {
  Stop-WithError "Artifact SHA-256 is not the approved artifact.`n  expected: $expectedArtifactSha256`n  actual:   $artifactHash"
}
Write-Log "Artifact SHA-256: $artifactHash"

Write-Log 'Waiting for OpenCode to exit (no process will be terminated)'
$prefix = $installRoot + '\'
$deadline = (Get-Date).AddMinutes([Math]::Max(0, $WaitMinutes))
while ($true) {
  $running = @(Get-Process -ErrorAction SilentlyContinue | Where-Object {
    $processPath = $null
    try { $processPath = $_.Path } catch { $processPath = $null }
    if (-not $processPath) { $false } else { $processPath.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase) }
  })
  if ($running.Count -eq 0) { break }
  if ((Get-Date) -ge $deadline) {
    $list = ($running | ForEach-Object { "  $($_.ProcessName) (pid $($_.Id))" }) -join [Environment]::NewLine
    Stop-WithError "OpenCode is still running after $WaitMinutes minute(s). Close it completely and run this script again. No processes were terminated.`n$list"
  }
  Write-Log ("OpenCode is running ({0} process(es)); waiting..." -f $running.Count)
  Start-Sleep -Seconds 3
}
Write-Log 'OpenCode is not running; continuing'

$bunPath = Find-Bun
$before = [ordered]@{
  capturedAt = (Get-Date).ToString('o')
  version = $version
  appAsarSha256 = Get-Sha256 $target
  appAsarSize = (Get-Item -LiteralPath $target).Length
  backupSha256 = if (Test-Path -LiteralPath $backup -PathType Leaf) { Get-Sha256 $backup } else { $null }
  database = Get-DatabaseSnapshot -BunPath $bunPath
  config = Get-ConfigSnapshot
}

if ($before.appAsarSha256 -ne $originalSha256 -and $before.appAsarSha256 -ne $artifactHash) {
  Stop-WithError "Installed app.asar is neither the pristine 2.4.2 payload nor the approved artifact.`n  installed: $($before.appAsarSha256)`n  pristine:  $originalSha256`n  artifact:  $artifactHash"
}

$stdoutLog = Join-Path $logDir "apply-$stamp.out.log"
$stderrLog = Join-Path $logDir "apply-$stamp.err.log"
$argumentLine = '-NoProfile -ExecutionPolicy Bypass -File "{0}" -InstallDir "{1}" -Artifact "{2}" -Checksum "{3}"' -f $applyPath, $installRoot, $Artifact, $Checksum
Write-Log 'Running the verified apply.ps1'
$applyProcess = Start-Process -FilePath 'powershell.exe' -ArgumentList $argumentLine -WorkingDirectory $scriptRoot -Wait -PassThru -NoNewWindow -RedirectStandardOutput $stdoutLog -RedirectStandardError $stderrLog
$applyExit = $applyProcess.ExitCode
if (Test-Path -LiteralPath $stdoutLog) {
  foreach ($line in Get-Content -LiteralPath $stdoutLog) { Write-Log ('apply: ' + $line) }
}
if (Test-Path -LiteralPath $stderrLog) {
  foreach ($line in Get-Content -LiteralPath $stderrLog) { Write-Log ('apply-err: ' + $line) }
}
if ($applyExit -ne 0) {
  Stop-WithError "apply.ps1 exited with code $applyExit. The installation may not have completed; see $stdoutLog and $stderrLog."
}

$installedHash = Get-Sha256 $target
$installedSize = (Get-Item -LiteralPath $target).Length
if ($installedHash -ne $artifactHash) {
  Stop-WithError "Post-install verification failed: installed $installedHash, expected $artifactHash. Run restore.ps1."
}
if (-not (Test-Path -LiteralPath $backup -PathType Leaf)) {
  Stop-WithError "The original backup is missing: $backup. Restore 2.4.2 from the installer."
}
$backupHash = Get-Sha256 $backup
if ($backupHash -ne $originalSha256) {
  Stop-WithError "The original backup has an unexpected SHA-256: $backupHash."
}
Write-Log "Installed app.asar: $installedHash ($installedSize bytes)"
Write-Log "Original backup:   $backupHash"

$conpty = Join-Path $resources 'app.asar.unpacked\node_modules\@lydell\node-pty-win32-x64\prebuilds\win32-x64\conpty.node'
$ffi = Join-Path $resources 'app.asar.unpacked\node_modules\@yuuang\ffi-rs-win32-x64-msvc\ffi-rs.win32-x64-msvc.node'
if (-not (Test-Path -LiteralPath $conpty -PathType Leaf) -or -not (Test-Path -LiteralPath $ffi -PathType Leaf)) {
  Stop-WithError 'resources\app.asar.unpacked looks incomplete after installation.'
}

$after = [ordered]@{
  capturedAt = (Get-Date).ToString('o')
  version = (Get-Item -LiteralPath $exePath).VersionInfo.FileVersion
  appAsarSha256 = $installedHash
  appAsarSize = $installedSize
  backupSha256 = $backupHash
  database = Get-DatabaseSnapshot -BunPath $bunPath
  config = Get-ConfigSnapshot
}

$installedAt = (Get-Date).ToString('o')
$state = [ordered]@{
  status = 'installed'
  modification = $modificationVersion
  compatibleOpenCode = $supportedVersion
  sourceCommit = $sourceCommit
  installedAt = $installedAt
  installDir = $installRoot
  artifact = $Artifact
  artifactSha256 = $artifactHash
  originalSha256 = $originalSha256
  backup = $backup
  backupSha256 = $backupHash
  before = $before
  after = $after
  log = $logPath
}
$statePath = Join-Path $stateRootFull 'install-state.json'
$state | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $statePath -Encoding UTF8

$dbBefore = $before.database
$dbAfter = $after.database
$dbSummary = if ($dbBefore.available -and $dbAfter.available) {
  'sessions {0} -> {1}; projects {2} -> {3}' -f $dbBefore.sessions, $dbAfter.sessions, $dbBefore.projects, $dbAfter.projects
} else {
  'database snapshot unavailable'
}
$configSummary = if ($before.config.available -and $after.config.available) {
  if ($before.config.sha256 -eq $after.config.sha256) { 'opencode.json unchanged' } else { 'opencode.json CHANGED' }
} else {
  'opencode.json snapshot unavailable'
}

$statusMarkdown = @"
# OpenCode Projects v$modificationVersion — installation status

- Status: **INSTALLED**
- Installed at: $installedAt
- Compatible OpenCode: $supportedVersion
- Git HEAD: $sourceCommit
- Installation: $installRoot
- Artifact: $Artifact
- Artifact SHA-256: $artifactHash
- Original 2.4.2 SHA-256: $originalSha256
- Backup: $backup ($backupHash)
- Database: $dbSummary
- Settings: $configSummary
- Install log: $logPath

## Rollback

Close OpenCode completely, then run:

    powershell -NoProfile -ExecutionPolicy Bypass -File "$scriptRoot\restore.ps1"

The backup is kept. Do not restore this backup on top of a different OpenCode version.

## After an OpenCode update

The patch is only for OpenCode $supportedVersion. After an application update, do not run restore.ps1
against the new version. Rebuild the artifact from the new pristine app.asar with build.ps1,
then install the new artifact. The user database and settings are not part of the artifact.

## Post-install checks

See README.md for the activation checklist and troubleshooting.
"@
$statusPath = Join-Path $stateRootFull 'INSTALL-STATUS.md'
Set-Content -LiteralPath $statusPath -Value $statusMarkdown -Encoding UTF8
Write-Log "State written: $statePath"
Write-Log "Status written: $statusPath"

if ($Launch) {
  Write-Log 'Launching OpenCode'
  Start-Process -FilePath $exePath -WorkingDirectory $installRoot | Out-Null
}

Write-Log 'Installation completed successfully'
$state | ConvertTo-Json -Depth 8
