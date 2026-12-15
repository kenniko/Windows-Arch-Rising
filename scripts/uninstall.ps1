<#
.SYNOPSIS
    Undo the desktop part of Windows Arch Rising.

.DESCRIPTION
    - stops komorebi, YASB, masir and the Arch Rising AutoHotkey scripts
    - brings the Windows taskbar back (restarts Explorer)
    - removes the autostart shortcut, the KOMOREBI_CONFIG_HOME variable and ~\.config\arch-rising
    - with -RestoreBackup: puts back the configs the installer replaced (from ~\.arch-rising-backup)

    Installed applications (winget packages) are NOT removed. Remove them with `winget uninstall` if you want to.

.PARAMETER RestoreBackup
    Restore the files saved by install.ps1 before they were overwritten.

.PARAMETER BackupName
    Name of a folder inside ~\.arch-rising-backup (default: the newest one that has a manifest).

.EXAMPLE
    pwsh -File .\scripts\uninstall.ps1
    pwsh -File .\scripts\uninstall.ps1 -RestoreBackup
#>
[CmdletBinding()]
param(
    [switch]$RestoreBackup,
    [string]$BackupName = ''
)

# started from Windows PowerShell 5.1: continue in PowerShell 7
if ($PSVersionTable.PSVersion.Major -lt 7) {
    $pwsh = Join-Path $env:ProgramFiles 'PowerShell\7\pwsh.exe'
    if (-not (Test-Path $pwsh)) {
        winget install --id Microsoft.PowerShell -e --silent --accept-package-agreements --accept-source-agreements
    }
    if (-not (Test-Path $pwsh)) { Write-Host 'PowerShell 7 is required. Run install.ps1 first.' -ForegroundColor Red; exit 1 }
    $forward = @(foreach ($k in $PSBoundParameters.Keys) {
        $v = $PSBoundParameters[$k]
        if ($v -is [switch]) { if ($v) { "-$k" } } else { "-$k"; "$v" }
    })
    & $pwsh -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath @forward
    exit $LASTEXITCODE
}

$ErrorActionPreference = 'Continue'
$Cfg = Join-Path $HOME '.config'

function Write-Step([string]$m) { Write-Host "`n==> $m" -ForegroundColor Cyan }
function Write-Ok([string]$m)   { Write-Host "    [ok]   $m" -ForegroundColor Green }

Write-Step 'Stopping the desktop components'
if (Get-Command komorebic -ErrorAction SilentlyContinue) { komorebic stop 2>$null | Out-Null }
foreach ($name in 'komorebi', 'komorebi-bar', 'masir', 'yasb') {
    Get-Process $name -ErrorAction SilentlyContinue | Stop-Process -Force
}
# only the AutoHotkey scripts that were started from the Arch Rising keybinds folder
Get-CimInstance Win32_Process -Filter "Name LIKE 'AutoHotkey%'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -match 'arch-rising[\\/]+keybinds' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Write-Ok 'processes stopped'

Write-Step 'Removing autostart and environment variable'
$lnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'Arch Rising.lnk'
if (Test-Path $lnk) { Remove-Item $lnk -Force; Write-Ok 'autostart shortcut removed' }
[Environment]::SetEnvironmentVariable('KOMOREBI_CONFIG_HOME', $null, 'User')
Write-Ok 'KOMOREBI_CONFIG_HOME removed'
$archDir = Join-Path $Cfg 'arch-rising'
if (Test-Path $archDir) { Remove-Item $archDir -Recurse -Force; Write-Ok "$archDir removed" }

if ($RestoreBackup) {
    Write-Step 'Restoring backed up configs'
    $root = Join-Path $HOME '.arch-rising-backup'
    $dir = $null
    if ($BackupName) {
        $dir = Join-Path $root $BackupName
    } elseif (Test-Path $root) {
        $dir = Get-ChildItem $root -Directory |
            Where-Object { Test-Path (Join-Path $_.FullName 'manifest.tsv') } |
            Sort-Object Name | Select-Object -Last 1 -ExpandProperty FullName
    }
    $manifest = if ($dir) { Join-Path $dir 'manifest.tsv' } else { $null }
    if (-not $manifest -or -not (Test-Path $manifest)) {
        Write-Host '    No backup with a manifest found. Nothing to restore.' -ForegroundColor Yellow
    } else {
        Write-Host "    using $dir"
        foreach ($line in Get-Content $manifest) {
            $parts = $line -split "`t"
            if ($parts.Count -lt 2) { continue }
            $original, $saved = $parts[0], $parts[1]
            if (-not (Test-Path $saved)) { continue }
            New-Item -ItemType Directory -Force -Path (Split-Path $original) | Out-Null
            if (Test-Path $saved -PathType Container) {
                New-Item -ItemType Directory -Force -Path $original | Out-Null
                Copy-Item (Join-Path $saved '*') $original -Recurse -Force
            } else {
                Copy-Item $saved $original -Force
            }
            Write-Ok "restored $original"
        }
    }
}

# Last step: the taskbar was hidden by the keybind script. Explorer restarts on its own and shows it again.
Write-Step 'Bringing the taskbar back'
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
Write-Ok 'Explorer restarted'

Write-Host "`nDone. Sign out and in again to fully reset the environment." -ForegroundColor White
