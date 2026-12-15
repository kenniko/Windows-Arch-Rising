# Windows Arch Rising - bootstrap for a freshly reinstalled PC (no git required).
#   irm https://raw.githubusercontent.com/kenniko/Windows-Arch-Rising/main/bootstrap.ps1 | iex
#
# Optional: pin a tag, branch or commit instead of "main":
#   $env:ARCH_RISING_REF = '<commit-sha>'; irm https://raw.githubusercontent.com/kenniko/Windows-Arch-Rising/main/bootstrap.ps1 | iex
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$owner = 'kenniko'
$repo  = 'Windows-Arch-Rising'
$ref   = if ($env:ARCH_RISING_REF) { $env:ARCH_RISING_REF } else { 'main' }
$dest  = Join-Path $HOME $repo
$zip   = Join-Path $env:TEMP "$repo.zip"
$tmp   = Join-Path $env:TEMP "$repo-extract"

Write-Host "==> Downloading $owner/$repo ($ref) ..." -ForegroundColor Cyan
Invoke-WebRequest "https://github.com/$owner/$repo/archive/$ref.zip" -OutFile $zip -UseBasicParsing

if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
Expand-Archive $zip $tmp -Force
$src = Get-ChildItem $tmp -Directory | Select-Object -First 1
if (-not $src) { throw "The downloaded archive is empty or has an unexpected layout." }

# Never delete an existing copy (it may hold local changes): move it to the backup folder instead.
if (Test-Path $dest) {
    $backup = Join-Path $HOME ".arch-rising-backup\repo-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    New-Item -ItemType Directory -Force -Path (Split-Path $backup) | Out-Null
    Move-Item $dest $backup
    Write-Host "==> Existing $dest moved to $backup" -ForegroundColor Yellow
}
Move-Item $src.FullName $dest
Remove-Item $zip, $tmp -Recurse -Force

Write-Host '==> Running the installer ...' -ForegroundColor Cyan
$extra = @()
if ($env:ARCH_RISING_SKIP) { $extra = @('-Skip', $env:ARCH_RISING_SKIP) }
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $dest 'install.ps1') @extra
