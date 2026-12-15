# Changelog

## Unreleased

- Runs from Windows PowerShell; installs Windows Terminal, PowerShell 7 and Git automatically. Added `install.cmd`.
- Security: secret scan blocks commit/publish, AutoHotkey export limited to the project folder, Vencord pinned and verified, Discord CSS vendored.

### Fixed
- YASB wallpaper widget no longer contains a hard-coded user path; `{{USERPROFILE}}` is filled in by `install.ps1` (and restored by `export.ps1`).
- Neovim: jdtls launcher jar is found with a glob instead of a hard-coded version, falls back to the Mason package, and is only enabled when found. Mason package list added to `chadrc.lua`.
- `bootstrap.ps1` moves an existing checkout to the backup folder instead of deleting it, and can install a pinned ref (`ARCH_RISING_REF`).
- masir is started from `Program Files`, a per-user folder or `PATH` instead of one hard-coded path.
- Flow Launcher is closed before its settings are changed, and the theme comes from `flow-launcher/theme.txt` (now `ArchRising`).
- Nilesoft Shell install no longer breaks on paths that contain a single quote.
- `Copy-Config` no longer tries to hash directories.
- PowerShell profile: fastfetch and starship are optional, and the unused duplicate `cmatrix` was replaced by loading `cmatrix.ps1`.
- `publish.ps1` no longer looks for a placeholder that does not exist; it adjusts the owner only when needed and skips empty commits.

### Added
- `scripts/uninstall.ps1` (stop desktop, restore taskbar, remove autostart, optional `-RestoreBackup`) and a backup `manifest.tsv`.
- `scripts/validate.py` and a `lint` GitHub Action (PowerShell parse, PSScriptAnalyzer errors, JSON/YAML/TOML validation, personal-path check).
- `.gitattributes`, `discord/README.md` (theme attribution).
- README sections: API keys, language servers, updating, uninstall, troubleshooting, security notes.

### Changed
- Windows Terminal color scheme renamed from "Matugen Dynamic" to "Arch Rising Mono" (it is a static scheme).
- YASB weather `api_key` now reads from `~\.config\yasb\.env`.
