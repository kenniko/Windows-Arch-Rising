# Runs at login: komorebi + YASB + AutoHotkey keybinds
$ErrorActionPreference = 'SilentlyContinue'
$cfg = Join-Path $HOME '.config'
$env:KOMOREBI_CONFIG_HOME = Join-Path $cfg 'komorebi'

# komorebi
if (-not (Get-Process komorebi)) {
    Start-Process komorebic -ArgumentList 'start' -WindowStyle Hidden
    Start-Sleep -Seconds 3
}
# windows managed by the scratchpad (AHK) must not be tiled
foreach ($exe in 'Discord.exe', 'Spotify.exe') {
    Start-Process komorebic -ArgumentList 'ignore-rule', 'exe', $exe -WindowStyle Hidden
}

# YASB
if (-not (Get-Process yasb)) {
    $yasb = (Get-Command yasb.exe).Source
    if (-not $yasb) { $yasb = Join-Path $env:ProgramFiles 'YASB\yasb.exe' }
    if (Test-Path $yasb) { Start-Process $yasb }
}

# Flow Launcher
if (-not (Get-Process 'Flow.Launcher')) {
    $flow = Join-Path $env:LOCALAPPDATA 'FlowLauncher\Flow.Launcher.exe'
    if (Test-Path $flow) { Start-Process $flow }
}

# AutoHotkey: run every .ahk file in the keybinds folder (the repo's own and exported ones)
$ahkDir = Join-Path $cfg 'arch-rising\keybinds'
$ahkExe = @(
    (Join-Path $env:LOCALAPPDATA 'Programs\AutoHotkey\v2\AutoHotkey64.exe'),
    (Join-Path $env:ProgramFiles 'AutoHotkey\v2\AutoHotkey64.exe')
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if ($ahkExe -and (Test-Path $ahkDir)) {
    foreach ($script in Get-ChildItem $ahkDir -Filter *.ahk -File) {
        Start-Process $ahkExe -ArgumentList "`"$($script.FullName)`""
    }
}
