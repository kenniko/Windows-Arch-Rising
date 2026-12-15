<#
.SYNOPSIS
    Windows Arch Rising - automated installer (ready to use, even on a freshly reinstalled PC).

.DESCRIPTION
    Installs all applications through winget, then sets up the configuration for:
    komorebi, YASB, Flow Launcher, Windows Terminal, PowerShell, starship, fastfetch,
    cmatrix, Neovim (NvChad), Nilesoft Shell, AutoHotkey keybinds, Spicetify, Discord (Vencord) and the wallpaper.
    Safe to run repeatedly. Old configs are backed up to ~\.arch-rising-backup\<timestamp>.

.PARAMETER Skip
    Sections to skip. Options: packages, wallpaper, spotify, discord, nilesoft, nvim, autostart

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\install.ps1
    powershell -ExecutionPolicy Bypass -File .\install.ps1 -Skip spotify,discord
#>
[CmdletBinding()]
param(
    [string[]]$Skip = @()
)

$ErrorActionPreference = 'Continue'
$RepoRoot = $PSScriptRoot

# ------------------------------------------------------------------
# Bootstrap: works from Windows PowerShell 5.1. Installs Windows Terminal,
# PowerShell 7 and Git, then restarts itself in PowerShell 7.
# ------------------------------------------------------------------
function Update-SessionPath {
    $m = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $u = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$m;$u"
}

if ($PSVersionTable.PSVersion.Major -lt 7) {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        # on a brand new Windows, App Installer is sometimes present but not registered yet
        try { Add-AppxPackage -RegisterByFamilyName -MainPackage 'Microsoft.DesktopAppInstaller_8wekyb3d8bbwe' -ErrorAction Stop } catch {}
        Start-Sleep -Seconds 3
    }
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Host 'winget not found. Update "App Installer" from the Microsoft Store and try again.' -ForegroundColor Red
        exit 1
    }
    foreach ($id in 'Microsoft.WindowsTerminal', 'Microsoft.PowerShell', 'Git.Git') {
        winget list --id $id -e --accept-source-agreements | Out-Null
        if ($LASTEXITCODE -eq 0) { Write-Host "==> $id is already installed" -ForegroundColor Green; continue }
        Write-Host "==> Installing $id ..." -ForegroundColor Cyan
        winget install --id $id -e --silent --accept-package-agreements --accept-source-agreements
    }
    Update-SessionPath
    $pwsh = Join-Path $env:ProgramFiles 'PowerShell\7\pwsh.exe'
    if (-not (Test-Path $pwsh)) {
        $cmd = Get-Command pwsh -ErrorAction SilentlyContinue
        if (-not $cmd) { Write-Host 'PowerShell 7 was not found after installation. Open a new window and run again.' -ForegroundColor Red; exit 1 }
        $pwsh = $cmd.Source
    }
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $PSCommandPath)
    if ($Skip.Count -gt 0) { $argList += @('-Skip', ($Skip -join ',')) }
    & $pwsh @argList
    exit $LASTEXITCODE
}

# ------------------------------------------------------------------
# Helper
# ------------------------------------------------------------------
$Skip = @($Skip | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ })
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$BackupRoot = Join-Path $HOME ".arch-rising-backup\$Stamp"
$Cfg = Join-Path $HOME '.config'
$Summary = [System.Collections.Generic.List[string]]::new()
$Manual = [System.Collections.Generic.List[string]]::new()

function Write-Step([string]$m) { Write-Host "`n==> $m" -ForegroundColor Cyan }
function Write-Ok([string]$m)   { Write-Host "    [ok]   $m" -ForegroundColor Green }
function Write-Warn2([string]$m){ Write-Host "    [warn] $m" -ForegroundColor Yellow }
function Test-Skip([string]$n)  { return $Skip -contains $n }

function Install-Pkg([string]$Id, [string]$Name) {
    $null = winget list --id $Id -e --accept-source-agreements 2>$null
    if ($LASTEXITCODE -eq 0) { Write-Ok "$Name is already installed"; return $true }
    Write-Host "    installing $Name ($Id) ..."
    winget install --id $Id -e --silent --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -eq 0) { Write-Ok "$Name installed"; return $true }
    Write-Warn2 "$Name failed to install (code $LASTEXITCODE). Continuing; try manually: winget install --id $Id -e"
    $Summary.Add("FAILED to install: $Name")
    return $false
}

function Backup-Item([string]$Path) {
    if (-not (Test-Path $Path)) { return }
    $rel = ($Path -replace '^[A-Za-z]:', '' -replace '[\\/:]+', '_').Trim('_')
    $dest = Join-Path $BackupRoot $rel
    New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
    Copy-Item $Path $dest -Recurse -Force
    # remember where the item came from so `scripts\uninstall.ps1 -RestoreBackup` can put it back
    Add-Content -Path (Join-Path $BackupRoot 'manifest.tsv') -Value "$Path`t$dest" -Encoding utf8
}

function Get-RenderedSource([string]$Src) {
    # YAML files may contain the {{USERPROFILE}} token (for example the YASB wallpaper folder).
    # It is replaced with the real profile path. The value is backslash-escaped because the token
    # sits inside a double-quoted YAML string.
    if ((Test-Path $Src -PathType Leaf) -and $Src -match '\.ya?ml$') {
        $text = Get-Content $Src -Raw
        if ($text -and $text.Contains('{{USERPROFILE}}')) {
            $tmp = Join-Path ([IO.Path]::GetTempPath()) ('arch-rising-' + [guid]::NewGuid().ToString('N') + [IO.Path]::GetExtension($Src))
            $text.Replace('{{USERPROFILE}}', ($HOME -replace '\\', '\\')) | Set-Content -Path $tmp -NoNewline -Encoding utf8NoBOM
            return $tmp
        }
    }
    return $Src
}

function Copy-Config([string]$Src, [string]$Dst, [string]$Label) {
    if (-not (Test-Path $Src)) { Write-Warn2 "$Label : source not found ($Src)"; return }
    $real = Get-RenderedSource $Src
    try {
        New-Item -ItemType Directory -Force -Path (Split-Path $Dst) | Out-Null
        if (Test-Path $Dst) {
            $same = (Test-Path $real -PathType Leaf) -and (Test-Path $Dst -PathType Leaf) -and ((Get-FileHash $real).Hash -eq (Get-FileHash $Dst).Hash)
            if ($same) { Write-Ok "$Label (already up to date)"; return }
            Backup-Item $Dst
        }
        Copy-Item $real $Dst -Recurse -Force
        # files from a downloaded ZIP carry a "from the internet" mark that blocks scripts
        if (Test-Path $Dst -PathType Leaf) { Unblock-File $Dst -ErrorAction SilentlyContinue }
        Write-Ok "$Label -> $Dst"
    } finally {
        if ($real -ne $Src) { Remove-Item $real -Force -ErrorAction SilentlyContinue }
    }
}

function Invoke-Elevated([string]$Command) {
    $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($Command))
    Start-Process pwsh -Verb RunAs -Wait -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', $enc
}

function Merge-Json([string]$Path, [hashtable]$Values) {
    $obj = @{}
    if (Test-Path $Path) {
        try { $obj = Get-Content $Path -Raw | ConvertFrom-Json -AsHashtable } catch { $obj = @{} }
        if ($null -eq $obj) { $obj = @{} }
        Backup-Item $Path
    }
    foreach ($k in $Values.Keys) { $obj[$k] = $Values[$k] }
    New-Item -ItemType Directory -Force -Path (Split-Path $Path) | Out-Null
    $obj | ConvertTo-Json -Depth 20 | Set-Content -Path $Path -Encoding UTF8
}

# ------------------------------------------------------------------
Write-Host ''
Write-Host '  W I N D O W S   A R C H   R I S I N G' -ForegroundColor White
Write-Host '  automated installer' -ForegroundColor DarkGray

if ([Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Warn2 'Running as Administrator. Spotify refuses to install from an admin session; run this in a regular PowerShell (the UAC prompt will appear when needed).'
}

# ------------------------------------------------------------------
# 1. Packages
# ------------------------------------------------------------------
if (-not (Test-Skip 'packages')) {
    Write-Step '1/10  Installing applications (winget)'
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Warn2 'winget is not available, skipping package installation.'
    } else {
        $packages = @(
            @('Microsoft.WindowsTerminal',            'Windows Terminal'),
            @('Git.Git',                              'Git'),
            @('Google.Chrome',                        'Google Chrome'),
            @('Microsoft.VisualStudioCode',           'Visual Studio Code'),
            @('DEVCOM.JetBrainsMonoNerdFont',         'JetBrainsMono Nerd Font'),
            @('LGUG2Z.komorebi',                      'komorebi'),
            @('LGUG2Z.masir',                         'masir (focus follows mouse)'),
            @('AmN.yasb',                             'YASB'),
            @('AutoHotkey.AutoHotkey',                'AutoHotkey v2'),
            @('Flow-Launcher.Flow-Launcher',          'Flow Launcher'),
            @('Starship.Starship',                    'starship'),
            @('Fastfetch-cli.Fastfetch',              'fastfetch'),
            @('ajeetdsouza.zoxide',                   'zoxide'),
            @('Neovim.Neovim',                        'Neovim'),
            @('BurntSushi.ripgrep.MSVC',              'ripgrep'),
            @('BrechtSanders.WinLibs.POSIX.UCRT',     'MinGW (compiler for treesitter)'),
            @('Discord.Discord',                      'Discord'),
            @('Spotify.Spotify',                      'Spotify'),
            @('Spicetify.Spicetify',                  'Spicetify'),
            @('GitHub.cli',                           'GitHub CLI')
        )
        foreach ($p in $packages) { $null = Install-Pkg $p[0] $p[1] }
        Update-SessionPath
    }
} else { Write-Step '1/10  Packages skipped' }

# ------------------------------------------------------------------
# 2. Config shell: PowerShell, starship, fastfetch, cmatrix
# ------------------------------------------------------------------
if ($IsWindows -and (Get-ExecutionPolicy -Scope CurrentUser) -in 'Undefined', 'Restricted') {
    try { Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force -ErrorAction Stop } catch {}
}
Write-Step '2/10  PowerShell, starship, fastfetch, cmatrix'
$docs = [Environment]::GetFolderPath('MyDocuments')
Copy-Config (Join-Path $RepoRoot 'powershell\Microsoft.PowerShell_profile.ps1') (Join-Path $docs 'PowerShell\Microsoft.PowerShell_profile.ps1') 'PowerShell profile'
Copy-Config (Join-Path $RepoRoot 'powershell\cmatrix.ps1') (Join-Path $Cfg 'arch-rising\cmatrix.ps1') 'cmatrix'
Copy-Config (Join-Path $RepoRoot 'starship\starship.toml') (Join-Path $Cfg 'starship.toml') 'starship'
if (Test-Path (Join-Path $RepoRoot 'fastfetch')) {
    foreach ($f in Get-ChildItem (Join-Path $RepoRoot 'fastfetch') -File) {
        Copy-Config $f.FullName (Join-Path $Cfg "fastfetch\$($f.Name)") "fastfetch/$($f.Name)"
    }
}

# ------------------------------------------------------------------
# 3. Windows Terminal
# ------------------------------------------------------------------
Write-Step '3/10  Windows Terminal'
$wtDir = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState'
Copy-Config (Join-Path $RepoRoot 'terminal\settings.json') (Join-Path $wtDir 'settings.json') 'Windows Terminal settings'

# ------------------------------------------------------------------
# 4. komorebi + YASB + keybinds + autostart
# ------------------------------------------------------------------
Write-Step '4/10  komorebi, YASB, keybinds'
$komoDir = Join-Path $Cfg 'komorebi'
Copy-Config (Join-Path $RepoRoot 'komorebi\komorebi.json') (Join-Path $komoDir 'komorebi.json') 'komorebi.json'
if (Test-Path (Join-Path $RepoRoot 'komorebi\komorebi.bar.json')) {
    Copy-Config (Join-Path $RepoRoot 'komorebi\komorebi.bar.json') (Join-Path $komoDir 'komorebi.bar.json') 'komorebi.bar.json'
}
[Environment]::SetEnvironmentVariable('KOMOREBI_CONFIG_HOME', $komoDir, 'User')
$env:KOMOREBI_CONFIG_HOME = $komoDir
if (Get-Command komorebic -ErrorAction SilentlyContinue) {
    komorebic fetch-app-specific-configuration 2>$null | Out-Null
    Write-Ok 'applications.json (komorebi per-application rules) fetched'
}

foreach ($f in Get-ChildItem (Join-Path $RepoRoot 'yasb') -Recurse -File -ErrorAction SilentlyContinue) {
    $rel = $f.FullName.Substring((Join-Path $RepoRoot 'yasb').Length).TrimStart('\')
    Copy-Config $f.FullName (Join-Path $Cfg "yasb\$rel") "yasb/$rel"
}

$Manual.Add('YASB weather/GitHub widgets need your own keys: create ~\.config\yasb\.env (see README, "API keys").')

foreach ($f in Get-ChildItem (Join-Path $RepoRoot 'keybinds') -Filter *.ahk -File) {
    Copy-Config $f.FullName (Join-Path $Cfg "arch-rising\keybinds\$($f.Name)") "keybinds/$($f.Name)"
}
Copy-Config (Join-Path $RepoRoot 'scripts\start-desktop.ps1') (Join-Path $Cfg 'arch-rising\start-desktop.ps1') 'start-desktop.ps1'

if (-not (Test-Skip 'autostart')) {
    $startup = [Environment]::GetFolderPath('Startup')
    $lnk = Join-Path $startup 'Arch Rising.lnk'
    $ws = New-Object -ComObject WScript.Shell
    $sc = $ws.CreateShortcut($lnk)
    $sc.TargetPath = (Get-Command pwsh).Source
    $sc.Arguments = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$(Join-Path $Cfg 'arch-rising\start-desktop.ps1')`""
    $sc.WindowStyle = 7
    $sc.Save()
    Write-Ok "autostart at login -> $lnk"
}

# ------------------------------------------------------------------
# 5. Flow Launcher
# ------------------------------------------------------------------
Write-Step '5/10  Flow Launcher'
$flowRoot = Join-Path $env:APPDATA 'FlowLauncher'
foreach ($f in Get-ChildItem (Join-Path $RepoRoot 'flow-launcher') -Filter *.xaml -File) {
    Copy-Config $f.FullName (Join-Path $flowRoot "Themes\$($f.Name)") "Flow theme $($f.Name)"
}
# Flow Launcher rewrites Settings.json when it exits, which would undo our change: close it first.
# start-desktop.ps1 starts it again at the end of the installation.
Get-Process 'Flow.Launcher' -ErrorAction SilentlyContinue | Stop-Process -Force
$flowTheme = 'ArchRising'
$themeFile = Join-Path $RepoRoot 'flow-launcher\theme.txt'
if (Test-Path $themeFile) {
    $wanted = (Get-Content $themeFile -Raw).Trim()
    if ($wanted -and (Test-Path (Join-Path $RepoRoot "flow-launcher\$wanted.xaml"))) { $flowTheme = $wanted }
}
Merge-Json (Join-Path $flowRoot 'Settings\Settings.json') @{ Theme = $flowTheme; Hotkey = 'Alt + Space' }
Write-Ok "Flow Launcher theme enabled ($flowTheme)"

# ------------------------------------------------------------------
# 6. Neovim (NvChad)
# ------------------------------------------------------------------
if (-not (Test-Skip 'nvim')) {
    Write-Step '6/10  Neovim (NvChad)'
    $nvimDir = Join-Path $env:LOCALAPPDATA 'nvim'
    if (-not (Test-Path (Join-Path $nvimDir 'init.lua'))) {
        if (Get-Command git -ErrorAction SilentlyContinue) {
            Backup-Item $nvimDir
            if (Test-Path $nvimDir) { Remove-Item $nvimDir -Recurse -Force }
            git clone --depth 1 https://github.com/NvChad/starter $nvimDir 2>&1 | Out-Null
            Remove-Item (Join-Path $nvimDir '.git') -Recurse -Force -ErrorAction SilentlyContinue
            Write-Ok 'NvChad starter cloned'
        } else { Write-Warn2 'git not found, skipping NvChad starter.' }
    } else { Write-Ok 'NvChad already exists, only overlaying config' }
    # overlay the repo's files (chadrc, plugins, etc.) on top of the starter
    foreach ($f in Get-ChildItem (Join-Path $RepoRoot 'nvim') -Recurse -File) {
        $rel = $f.FullName.Substring((Join-Path $RepoRoot 'nvim').Length).TrimStart('\')
        Copy-Config $f.FullName (Join-Path $nvimDir $rel) "nvim/$rel"
    }
    $Manual.Add('Open `nvim` once: plugins will install automatically (internet required). Then run :MasonInstallAll if prompted.')
} else { Write-Step '6/10  Neovim skipped' }

# ------------------------------------------------------------------
# 7. Wallpaper
# ------------------------------------------------------------------
if (-not (Test-Skip 'wallpaper')) {
    Write-Step '7/10  Wallpaper'
    $wpDst = Join-Path $HOME 'Pictures\Wallpapers\arch-rising.jpg'
    Copy-Config (Join-Path $RepoRoot 'wallpaper\arch-rising.jpg') $wpDst 'wallpaper'
    Set-ItemProperty 'HKCU:\Control Panel\Desktop' -Name WallpaperStyle -Value '10'
    Set-ItemProperty 'HKCU:\Control Panel\Desktop' -Name TileWallpaper -Value '0'
    Add-Type -TypeDefinition @'
using System.Runtime.InteropServices;
public class ArchRisingWallpaper {
    [DllImport("user32.dll", CharSet = CharSet.Auto)]
    public static extern int SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);
}
'@ -ErrorAction SilentlyContinue
    [void][ArchRisingWallpaper]::SystemParametersInfo(20, 0, $wpDst, 3)
    Write-Ok 'wallpaper applied'
}

# ------------------------------------------------------------------
# 8. Spotify + Spicetify
# ------------------------------------------------------------------
if (-not (Test-Skip 'spotify')) {
    Write-Step '8/10  Spotify (Spicetify TextMono)'
    $spotifyExe = Join-Path $env:APPDATA 'Spotify\Spotify.exe'
    $spicetify = (Get-Command spicetify -ErrorAction SilentlyContinue).Source
    if (-not $spicetify) { $spicetify = Join-Path $env:LOCALAPPDATA 'spicetify\spicetify.exe' }

    if (-not (Test-Path $spotifyExe)) {
        Write-Warn2 'Spotify desktop is not installed (the Microsoft Store version is not supported by Spicetify).'
        $Manual.Add('Install Spotify from https://www.spotify.com/download (not the Microsoft Store), then run install.ps1 again.')
    } elseif (-not (Test-Path $spicetify)) {
        Write-Warn2 'Spicetify not found.'
        $Manual.Add('Install Spicetify (winget install Spicetify.Spicetify), then run install.ps1 again.')
    } else {
        $prefs = Join-Path $env:APPDATA 'Spotify\prefs'
        if (-not (Test-Path $prefs)) {
            Write-Host '    launching Spotify once to create prefs ...'
            Start-Process $spotifyExe
            $t = 0
            while (-not (Test-Path $prefs) -and $t -lt 90) { Start-Sleep -Seconds 2; $t += 2 }
        }
        Get-Process Spotify -ErrorAction SilentlyContinue | Stop-Process -Force
        Start-Sleep -Seconds 2

        $userData = (& $spicetify path userdata).Trim()
        Copy-Config (Join-Path $RepoRoot 'spicetify\Themes\TextMono') (Join-Path $userData 'Themes\TextMono') 'Spicetify theme TextMono'
        # Copy-Item into an existing folder creates a nested folder; make sure the contents are flattened
        $nested = Join-Path $userData 'Themes\TextMono\TextMono'
        if (Test-Path $nested) {
            Copy-Item (Join-Path $nested '*') (Join-Path $userData 'Themes\TextMono') -Recurse -Force
            Remove-Item $nested -Recurse -Force
        }
        & $spicetify config current_theme TextMono color_scheme Mono inject_css 1 replace_colors 1 overwrite_assets 1 | Out-Null
        & $spicetify backup apply
        if ($LASTEXITCODE -ne 0) { & $spicetify apply }
        Write-Ok 'Spicetify applied'
        $Manual.Add('Open Spotify and log in (only once).')
    }
}

# ------------------------------------------------------------------
# 9. Discord (Vencord + theme)
# ------------------------------------------------------------------
if (-not (Test-Skip 'discord')) {
    Write-Step '9/10  Discord (Vencord + system24 monochrome)'
    $discordDir = Join-Path $env:LOCALAPPDATA 'Discord'
    if (-not (Test-Path $discordDir)) {
        Write-Warn2 'Discord is not installed.'
        $Manual.Add('Install Discord, then run install.ps1 again to set up Vencord + theme.')
    } else {
        if (-not (Test-Path (Join-Path $env:APPDATA 'Vencord'))) {
            $cli = Join-Path $env:TEMP 'VencordInstallerCli.exe'
            try {
                # pinned release, verified before it is run. To update: change both values together.
                $vcVersion = 'v1.5.2'
                $vcSha256  = 'CEC1EC06DF7A90604C8D89FC32CDD6B4AA5FC9E81890BFEA14FBC2D03E071556'
                Invoke-WebRequest "https://github.com/Vencord/Installer/releases/download/$vcVersion/VencordInstallerCli.exe" -OutFile $cli -UseBasicParsing
                if ((Get-FileHash $cli -Algorithm SHA256).Hash -ne $vcSha256) {
                    Remove-Item $cli -Force
                    throw 'SHA256 mismatch, the downloaded file was NOT run.'
                }
                Get-Process Discord -ErrorAction SilentlyContinue | Stop-Process -Force
                Start-Sleep -Seconds 2
                & $cli -install -branch stable
                Write-Ok 'Vencord installed'
            } catch {
                Write-Warn2 "Automatic Vencord installation failed: $($_.Exception.Message)"
                $Manual.Add('Install Vencord manually from https://vencord.dev/download, then run install.ps1 again.')
            }
        } else { Write-Ok 'Vencord is already installed' }

        $themeName = 'system24-monochrome.theme.css'
        Copy-Config (Join-Path $RepoRoot "discord\$themeName") (Join-Path $env:APPDATA "Vencord\themes\$themeName") 'Discord theme'
        $vs = Join-Path $env:APPDATA 'Vencord\settings\settings.json'
        $enabled = @($themeName)
        if (Test-Path $vs) {
            try {
                $cur = Get-Content $vs -Raw | ConvertFrom-Json -AsHashtable
                if ($cur.ContainsKey('enabledThemes')) { $enabled = @($cur['enabledThemes'] + $themeName | Select-Object -Unique) }
            } catch {}
        }
        Merge-Json $vs @{ enabledThemes = $enabled }
        Write-Ok 'theme enabled in Vencord'
        $Manual.Add('Open Discord and press Ctrl+R if the theme does not appear.')
    }
}

# ------------------------------------------------------------------
# 10. Nilesoft Shell (requires admin -> UAC)
# ------------------------------------------------------------------
if (-not (Test-Skip 'nilesoft')) {
    Write-Step '10/10  Nilesoft Shell (context menu) - requires Administrator permission'
    $nsDir = Join-Path $env:ProgramFiles 'Nilesoft Shell'
    if (-not (Test-Path $nsDir)) {
        Invoke-Elevated "winget install --id Nilesoft.Shell -e --silent --accept-package-agreements --accept-source-agreements"
    }
    if (Test-Path $nsDir) {
        $cmds = @()
        foreach ($f in Get-ChildItem (Join-Path $RepoRoot 'nilesoft-shell') -Recurse -File) {
            $rel = $f.FullName.Substring((Join-Path $RepoRoot 'nilesoft-shell').Length).TrimStart('\')
            $dst = Join-Path $nsDir $rel
            $dstDirQ = (Split-Path $dst).Replace("'", "''")
            $srcQ    = $f.FullName.Replace("'", "''")
            $dstQ    = $dst.Replace("'", "''")
            $cmds += "New-Item -ItemType Directory -Force -Path '$dstDirQ' | Out-Null"
            $cmds += "Copy-Item -LiteralPath '$srcQ' -Destination '$dstQ' -Force"
        }
        $shellExeQ = (Join-Path $nsDir 'shell.exe').Replace("'", "''")
        $cmds += "& '$shellExeQ' -register -treat -restart"
        Invoke-Elevated ($cmds -join "`n")
        Write-Ok 'context menu theme applied (Explorer restarts briefly)'
    } else {
        Write-Warn2 'Nilesoft Shell is not installed.'
        $Manual.Add('Install Nilesoft Shell (winget install Nilesoft.Shell), then run install.ps1 again.')
    }
}

# ------------------------------------------------------------------
# Done: start the desktop
# ------------------------------------------------------------------
Write-Step 'Starting komorebi + YASB + keybinds'
Update-SessionPath
& (Join-Path $Cfg 'arch-rising\start-desktop.ps1')

Write-Host ''
Write-Host '==============================================' -ForegroundColor White
Write-Host ' Windows Arch Rising installation complete.' -ForegroundColor White
Write-Host '==============================================' -ForegroundColor White
if ($Summary.Count -gt 0) { Write-Host "`nProblems:" -ForegroundColor Yellow; $Summary | ForEach-Object { Write-Host "  - $_" } }
if ($Manual.Count -gt 0)  { Write-Host "`nManual steps:" -ForegroundColor Yellow; $Manual | ForEach-Object { Write-Host "  - $_" } }
Write-Host "`nOld config backup (if any): $BackupRoot"
Write-Host 'To undo everything: pwsh -File .\scripts\uninstall.ps1 -RestoreBackup'
Write-Host 'Recommended: sign out and sign back in once so fonts, env vars, and autostart take full effect.'
