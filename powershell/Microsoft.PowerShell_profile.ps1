# Windows Arch Rising - PowerShell 7 profile

# system info on every new shell (skipped when fastfetch is not installed)
if (Get-Command fastfetch -ErrorAction SilentlyContinue) { fastfetch }

# prompt
if (Get-Command starship -ErrorAction SilentlyContinue) {
    Invoke-Expression (&starship init powershell)
}

# zoxide (z / zi); must come after starship so its prompt hook is kept
if (Get-Command zoxide -ErrorAction SilentlyContinue) {
    Invoke-Expression (& { (zoxide init powershell | Out-String) })
}

# cmatrix: monochrome matrix rain (installed by install.ps1; usage: cmatrix [-Delay 30] [-Tail 14])
$cmatrixScript = Join-Path $HOME '.config\arch-rising\cmatrix.ps1'
if (Test-Path $cmatrixScript) { . $cmatrixScript }

Set-PSReadLineOption -Colors @{
    Command            = '#FFFFFF'
    Default            = '#FFFFFF'
    ContinuationPrompt = '#FFFFFF'
}

function newjava($nama) {
    $folder = "$HOME\Documents\Java\$nama"
    New-Item -ItemType Directory -Force $folder | Out-Null
    Set-Location $folder
    git init -q
    if (!(Test-Path Main.java)) {
        @"
public class Main {
    public static void main(String[] args) {
        System.out.println("Halo!");
    }
}
"@ | Set-Content Main.java
    }
    nvim Main.java
}
