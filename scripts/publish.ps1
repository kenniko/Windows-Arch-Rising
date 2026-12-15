<#
.SYNOPSIS
    Create the public GitHub repo "Windows-Arch-Rising" and push everything.

.DESCRIPTION
    Requires GitHub CLI (gh) and git. Opens the GitHub login in the browser if you are not logged in.
    If your GitHub username differs from the owner used in README.md and bootstrap.ps1,
    the owner is replaced with your username so the install links keep working.

.EXAMPLE
    pwsh -File .\scripts\publish.ps1
#>
[CmdletBinding()]
param(
    [string]$RepoName = 'Windows-Arch-Rising',
    [string]$Description = 'Windows 11 dotfiles: komorebi + YASB + Flow Launcher + Windows Terminal + Neovim, one-command install.',
    [string]$CurrentOwner = 'kenniko'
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
$Repo = Split-Path $PSScriptRoot -Parent
Set-Location $Repo

foreach ($tool in 'git', 'gh') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        $id = if ($tool -eq 'git') { 'Git.Git' } else { 'GitHub.cli' }
        throw "$tool not found. Install it first: winget install --id $id -e"
    }
}

gh auth status 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) { gh auth login --web --git-protocol https }

$user = (gh api user -q .login).Trim()
Write-Host "Logged in as: $user" -ForegroundColor Cyan

if ($user -ne $CurrentOwner) {
    foreach ($f in 'README.md', 'bootstrap.ps1') {
        $p = Join-Path $Repo $f
        (Get-Content $p -Raw).Replace("$CurrentOwner/$RepoName", "$user/$RepoName").Replace("'$CurrentOwner'", "'$user'") |
            Set-Content $p -NoNewline -Encoding utf8NoBOM
    }
    Write-Host "Owner in README.md and bootstrap.ps1 changed: $CurrentOwner -> $user" -ForegroundColor Yellow
}

if (-not $user) { throw 'GitHub login failed.' }
if (-not (Test-Path (Join-Path $Repo '.git'))) { git init -b main | Out-Null }

& (Join-Path $PSScriptRoot 'scan.ps1')
if ($LASTEXITCODE -ne 0) { throw 'Personal data or secrets found. Nothing was pushed.' }

git add -A
git diff --cached --quiet
if ($LASTEXITCODE -ne 0) {
    git commit -m 'Update Windows Arch Rising'
    if ($LASTEXITCODE -ne 0) { throw 'git commit failed (is user.name / user.email set?).' }
}

gh repo view "$user/$RepoName" *> $null
if ($LASTEXITCODE -ne 0) {
    gh repo create $RepoName --public --description $Description --source . --remote origin --push
} else {
    git remote get-url origin *> $null
    if ($LASTEXITCODE -ne 0) { git remote add origin "https://github.com/$user/$RepoName.git" }
    git push -u origin HEAD
}
if ($LASTEXITCODE -ne 0) { throw 'Push failed. If the repo already exists, work inside a "git clone" of it.' }

Write-Host "`nDone: https://github.com/$user/$RepoName" -ForegroundColor Green
Write-Host "Install on a new PC:`n  irm https://raw.githubusercontent.com/$user/$RepoName/main/bootstrap.ps1 | iex"
