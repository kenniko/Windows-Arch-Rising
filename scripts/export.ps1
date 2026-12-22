<#
.SYNOPSIS
    One command: collect every LIVE config on this PC into the repo, clean up personal data, then (optionally) commit.

.DESCRIPTION
    1. Copies the configs currently in use (komorebi, YASB, Flow Launcher, terminal, PowerShell, starship,
       fastfetch, Neovim, AutoHotkey keybinds, Nilesoft, Spicetify, Discord theme).
    2. Replaces personal paths (C:\Users\<name>) with portable variables (yaml/json/lua).
    3. Scans for leftover personal data (paths, computer name, email, tokens) and lists it.
    4. With -Commit: git init (if needed), git add -A, git commit.

.EXAMPLE
    pwsh -File .\scripts\export.ps1 -Commit
    pwsh -File .\scripts\export.ps1 -Commit -Message "update config"
#>
[CmdletBinding()]
param(
    [string]$AhkDir = '',
    [switch]$Commit,
    [string]$Message = 'Windows Arch Rising: snapshot config'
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

$Repo = Split-Path $PSScriptRoot -Parent
$Cfg = Join-Path $HOME '.config'

function Export-Item([string]$Src, [string]$Dst, [string]$Label) {
    if (-not (Test-Path $Src)) { Write-Host "  [skip] $Label (not found)" -ForegroundColor DarkGray; return $false }
    New-Item -ItemType Directory -Force -Path (Split-Path $Dst) | Out-Null
    Copy-Item $Src $Dst -Recurse -Force
    Write-Host "  [ok]   $Label" -ForegroundColor Green
    return $true
}

function Export-Dir([string]$Src, [string]$Dst, [string]$Label, [string[]]$ExcludeDirs = @(), [string[]]$ExcludeFiles = @()) {
    if (-not (Test-Path $Src)) { Write-Host "  [skip] $Label (not found)" -ForegroundColor DarkGray; return }
    New-Item -ItemType Directory -Force -Path $Dst | Out-Null
    $rc = @($Src, $Dst, '/E', '/NFL', '/NDL', '/NJH', '/NJS', '/NP')
    if ($ExcludeDirs.Count)  { $rc += '/XD'; $rc += $ExcludeDirs }
    if ($ExcludeFiles.Count) { $rc += '/XF'; $rc += $ExcludeFiles }
    robocopy @rc | Out-Null
    Write-Host "  [ok]   $Label" -ForegroundColor Green
}

Write-Host "`n[1/4] Collecting live configs -> $Repo`n" -ForegroundColor Cyan

# komorebi
$komoHome = if ($env:KOMOREBI_CONFIG_HOME) { $env:KOMOREBI_CONFIG_HOME } else { $HOME }
$null = Export-Item (Join-Path $komoHome 'komorebi.json')     (Join-Path $Repo 'komorebi\komorebi.json')     'komorebi.json'
$null = Export-Item (Join-Path $komoHome 'komorebi.bar.json') (Join-Path $Repo 'komorebi\komorebi.bar.json') 'komorebi.bar.json'

# YASB (nested 'yasb' folder is skipped; .env may contain API keys -> not collected)
if (Test-Path (Join-Path $Repo 'yasb\yasb')) { Remove-Item (Join-Path $Repo 'yasb\yasb') -Recurse -Force }
Export-Dir (Join-Path $Cfg 'yasb') (Join-Path $Repo 'yasb') 'YASB' @('logs', '__pycache__', 'cache', 'yasb') @('*.log', '.env')

# Flow Launcher: custom themes + name of the active theme
$flowRoot = Join-Path $env:APPDATA 'FlowLauncher'
if (Test-Path (Join-Path $flowRoot 'Themes')) {
    foreach ($f in Get-ChildItem (Join-Path $flowRoot 'Themes') -Filter *.xaml) {
        $null = Export-Item $f.FullName (Join-Path $Repo "flow-launcher\$($f.Name)") "Flow theme $($f.Name)"
    }
}
$flowSettings = Join-Path $flowRoot 'Settings\Settings.json'
if (Test-Path $flowSettings) {
    try {
        $theme = (Get-Content $flowSettings -Raw | ConvertFrom-Json).Theme
        if ($theme) {
            Set-Content (Join-Path $Repo 'flow-launcher\theme.txt') $theme -NoNewline
            Write-Host "  [ok]   Flow Launcher active theme: $theme" -ForegroundColor Green
        }
    } catch {}
}

# Windows Terminal
foreach ($d in 'Microsoft.WindowsTerminal_8wekyb3d8bbwe', 'Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe') {
    $s = Join-Path $env:LOCALAPPDATA "Packages\$d\LocalState\settings.json"
    if (Test-Path $s) { $null = Export-Item $s (Join-Path $Repo 'terminal\settings.json') 'Windows Terminal settings'; break }
}

# PowerShell + starship + fastfetch
$docs = [Environment]::GetFolderPath('MyDocuments')
$null = Export-Item (Join-Path $docs 'PowerShell\Microsoft.PowerShell_profile.ps1') (Join-Path $Repo 'powershell\Microsoft.PowerShell_profile.ps1') 'PowerShell profile'
$null = Export-Item (Join-Path $Cfg 'starship.toml') (Join-Path $Repo 'starship\starship.toml') 'starship'
Export-Dir (Join-Path $Cfg 'fastfetch') (Join-Path $Repo 'fastfetch') 'fastfetch'

# Neovim
Export-Dir (Join-Path $env:LOCALAPPDATA 'nvim') (Join-Path $Repo 'nvim') 'Neovim (NvChad)' @('.git') @('*.bak')

# AutoHotkey keybinds: ONLY the project's own folder (plus -AhkDir if you pass it).
# Other running scripts are never collected, they may contain private hotstrings.
$ahkDirs = @((Join-Path $Cfg 'arch-rising\keybinds'))
if ($AhkDir) { $ahkDirs += $AhkDir }
foreach ($dir in $ahkDirs) {
    if (-not (Test-Path $dir)) { Write-Host "  [skip] keybinds folder not found: $dir" -ForegroundColor DarkGray; continue }
    foreach ($f in Get-ChildItem $dir -Filter *.ahk -File) {
        $null = Export-Item $f.FullName (Join-Path $Repo "keybinds\$($f.Name)") "keybind $($f.Name)"
    }
}

# Nilesoft Shell
$ns = Join-Path $env:ProgramFiles 'Nilesoft Shell'
$null = Export-Item (Join-Path $ns 'shell.nss') (Join-Path $Repo 'nilesoft-shell\shell.nss') 'Nilesoft shell.nss'
if (Test-Path (Join-Path $ns 'imports')) {
    foreach ($f in Get-ChildItem (Join-Path $ns 'imports') -Filter *.nss -File) {
        $null = Export-Item $f.FullName (Join-Path $Repo "nilesoft-shell\imports\$($f.Name)") "Nilesoft imports/$($f.Name)"
    }
}

# Spicetify
$spice = (Get-Command spicetify -ErrorAction SilentlyContinue).Source
if ($spice) {
    $ud = (& $spice path userdata).Trim()
    $ct = (& $spice config current_theme).Trim()
    if ($ct -and (Test-Path -LiteralPath $ud)) { Export-Dir (Join-Path $ud "Themes\$ct") (Join-Path $Repo "spicetify\Themes\$ct") "Spicetify theme $ct" }
}

# Discord themes (Vencord): only the enabled ones, if readable
$vt = Join-Path $env:APPDATA 'Vencord\themes'
$enabledThemes = @()
$vs = Join-Path $env:APPDATA 'Vencord\settings\settings.json'
if (Test-Path $vs) { try { $enabledThemes = @((Get-Content $vs -Raw | ConvertFrom-Json).enabledThemes) } catch {} }
if (Test-Path $vt) {
    foreach ($f in Get-ChildItem $vt -Filter *.css) {
        if ($enabledThemes.Count -eq 0 -or $enabledThemes -contains $f.Name) {
            $null = Export-Item $f.FullName (Join-Path $Repo "discord\$($f.Name)") "Discord theme $($f.Name)"
        }
    }
}

# ------------------------------------------------------------------
Write-Host "`n[2/4] Cleaning up personal paths (portable)`n" -ForegroundColor Cyan
$user = [regex]::Escape($env:USERNAME)
$pathRx = "(?i)C:[\\/]+Users[\\/]+$user"
$fixed = 0
Get-ChildItem $Repo -Recurse -File -Include *.yaml, *.yml, *.json, *.jsonc, *.lua |
    Where-Object { $_.FullName -notmatch '\\(\.git|TextMono)\\' } | ForEach-Object {
        $t = Get-Content $_.FullName -Raw
        if (-not $t -or $t -notmatch $pathRx) { return }
        $o = $t
        switch -Regex ($_.Extension.ToLower()) {
            '^\.(yaml|yml)$' { $t = $t -replace $pathRx, '{{USERPROFILE}}' }   # filled in again by install.ps1
            '^\.(json|jsonc)$' { $t = $t -replace $pathRx, '%USERPROFILE%' }
            '^\.lua$' {
                $t = [regex]::Replace($t, "`"C:[\\/]+Users[\\/]+$user[\\/]*([^`"]*)`"", {
                    param($m) 'vim.fn.expand("~") .. "/' + ($m.Groups[1].Value -replace '\\+', '/') + '"'
                }, 'IgnoreCase')
            }
        }
        if ($t -ne $o) {
            Set-Content $_.FullName $t -NoNewline -Encoding utf8NoBOM
            $fixed++
            Write-Host "  [ok]   $($_.FullName.Substring($Repo.Length).TrimStart('\'))" -ForegroundColor Green
        }
    }
if ($fixed -eq 0) { Write-Host '  no paths need replacing.' -ForegroundColor DarkGray }

# ------------------------------------------------------------------
Write-Host "`n[3/4] Scanning for leftover personal data`n" -ForegroundColor Cyan
& (Join-Path $PSScriptRoot 'scan.ps1')
$dirty = $LASTEXITCODE -ne 0

# ------------------------------------------------------------------
Write-Host "`n[4/4] Git`n" -ForegroundColor Cyan
if ($Commit -and $dirty) {
    Write-Host '  NOT committed: fix the findings above and run again.' -ForegroundColor Red
    exit 1
}
if ($Commit) {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Write-Host '  git not found: winget install Git.Git' -ForegroundColor Red; return }
    if (-not (Test-Path (Join-Path $Repo '.git'))) { git -C $Repo init -b main | Out-Null; Write-Host '  git init' -ForegroundColor Green }
    $gn = (git config user.name); $ge = (git config user.email)
    if (-not $gn -or -not $ge) {
        Write-Host '  Git identity is not set. Run this first:' -ForegroundColor Red
        Write-Host '    git config --global user.name  "Your Name"'
        Write-Host '    git config --global user.email "you@example.com"'
        Write-Host '  then run this command again.'
        return
    }
    git -C $Repo add -A
    git -C $Repo commit -m $Message
    Write-Host "`n  Commit done. Push to GitHub: pwsh -File .\scripts\publish.ps1" -ForegroundColor Green
} else {
    Write-Host '  Skipping commit. Add -Commit to commit automatically.' -ForegroundColor DarkGray
}
