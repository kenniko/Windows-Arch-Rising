# Scans the repo for personal data and secrets. Exit code 1 when something is found.
# Used by export.ps1 and publish.ps1.
$Repo = Split-Path $PSScriptRoot -Parent

$patterns = @(
    @{ Name = 'user path';     Rx = '(?i)C:[\\/]+Users[\\/]+(?!Public\b|Default\b|%|\{|\$|<|Alice\b)[A-Za-z0-9._-]+' },
    @{ Name = 'email';         Rx = '[A-Za-z0-9._%+-]+@(?!example\.|users\.noreply\.)[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b'; Skip = '\.(nss|css)$|^LICENSE$' },
    @{ Name = 'token/API key'; Rx = '(ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|AIza[0-9A-Za-z_-]{35}|\bsk-[A-Za-z0-9_-]{20,}|xox[baprs]-[A-Za-z0-9-]{10,}|discord(app)?\.com/api/webhooks/\d+|BEGIN [A-Z ]*PRIVATE KEY)' },
    @{ Name = 'password/secret'; Rx = '(?i)(api[_-]?key|token|password|passwd|secret)["'']?\s*[:=]\s*["'']?(?!env\b|your[-_]|REDACTED)[A-Za-z0-9_\-]{12,}'; Skip = '\.(ps1|css)$' }
)
if ($env:COMPUTERNAME -and $env:COMPUTERNAME.Length -ge 4) {
    $patterns += @{ Name = 'computer name'; Rx = "(?i)\b$([regex]::Escape($env:COMPUTERNAME))\b" }
}

# inside a git checkout, scan exactly what git would publish; otherwise scan every file
$files = $null
if ((Get-Command git -ErrorAction SilentlyContinue) -and (Test-Path (Join-Path $Repo '.git'))) {
    $files = @(git -C $Repo -c core.quotepath=off ls-files --cached --others --exclude-standard)
}
if (-not $files) { $files = @(Get-ChildItem $Repo -Recurse -File -Force | ForEach-Object { $_.FullName.Substring($Repo.Length + 1) }) }

$hits = 0
foreach ($rel in $files) {
    $full = Join-Path $Repo $rel
    $name = Split-Path $rel -Leaf
    if ($rel -match '^\.git[\\/]' -or $name -match '\.(png|jpg|jpeg|gif|webp)$' -or -not (Test-Path $full -PathType Leaf)) { continue }
    if ($name -match '^\.env') { Write-Host "  [secret file] $rel" -ForegroundColor Yellow; $hits++; continue }
    $text = Get-Content $full -Raw -ErrorAction SilentlyContinue
    if (-not $text) { continue }
    foreach ($p in $patterns) {
        if ($p.Skip -and $name -match $p.Skip) { continue }
        $m = [regex]::Match($text, $p.Rx)
        if ($m.Success) {
            $hits++
            Write-Host "  [$($p.Name)] $rel" -ForegroundColor Yellow
        }
    }
}
if ($hits -gt 0) { Write-Host "`n  $hits finding(s). Remove them before committing." -ForegroundColor Yellow; exit 1 }
Write-Host '  clean.' -ForegroundColor Green
exit 0
