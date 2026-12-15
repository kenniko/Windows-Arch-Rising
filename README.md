# Windows Arch Rising

![Windows 11](https://img.shields.io/badge/OS-Windows%2011-e2e2e2?style=for-the-badge&logo=windows11&logoColor=111111&labelColor=2a2a2a)
![komorebi](https://img.shields.io/badge/WM-komorebi-c6c6c6?style=for-the-badge&labelColor=2a2a2a&color=c6c6c6)
![PowerShell](https://img.shields.io/badge/Shell-PowerShell%207-e2e2e2?style=for-the-badge&logo=powershell&logoColor=111111&labelColor=2a2a2a)

Personal configuration for **Windows 11 (Arch Rising)**: a monochrome, TUI-style desktop with a pixel-art Arch wallpaper. Everything is managed and installed by `install.ps1`, so a freshly reinstalled PC is ready to use with one command.

---

## Preview

| Homescreen (komorebi WM + YASB) |
| :---: |
| ![Homescreen](screenshots/desktop.png) |
| Terminal (fastfetch + PowerShell 7 + starship) |
| ![Terminal](screenshots/terminal.png) |
| Editor Neovim (NvChad, everblush, grayscale UI) |
| ![Neovim](screenshots/nvim.png) |
| Music (Spicetify) |
| ![Spotify](screenshots/spotify.png) |
| Chat (Discord + Vencord, system24 monochrome) |
| ![Discord](screenshots/discord.png) |
| Context Menu (Nilesoft Shell) |
| ![Context menu](screenshots/context-menu.png) |
| Launcher (Flow Launcher) |
| ![Flow Launcher](screenshots/flow-launcher.png) |
| Power menu / Logout menu |
| ![Power menu / Logout menu](screenshots/power-menu.png) |


---

## Main Components

| Component | Description | Location |
| :--- | :--- | :--- |
| **Window Manager** | komorebi (Base16 Ashes, grayscale borders) | `komorebi/` |
| **Status Bar** | YASB (translucent floating bar) | `yasb/` |
| **System Fetch** | fastfetch (Arch logo, monochrome) | `fastfetch/` |
| **Terminal & Shell** | Windows Terminal + PowerShell 7 + starship + cmatrix | `terminal/`, `powershell/` & `starship/` |
| **Editor** | Neovim (NvChad, everblush, grayscale UI) | `nvim/` |
| **Keybindings** | AutoHotkey v2 | `keybinds/` |
| **Launcher** | Flow Launcher (Arch Rising theme) | `flow-launcher/` |
| **Apps & Music** | Spicetify (TextMono) + Vencord (system24 monochrome) | `spicetify/` & `discord/` |
| **Context Menu** | Nilesoft Shell | `nilesoft-shell/` |
| **Wallpaper** | Pixel-art Arch Rising | `wallpaper/` |

---

## Keybindings

Main shortcuts are handled via AutoHotkey (`keybinds/*.ahk`) for `komorebi` and desktop apps:

| Shortcut | Action |
| :--- | :--- |
| `Win` (tap) | Flow Launcher (`Alt + Space`) |
| `Win + /` | Keybind cheat sheet popup |
| `Win + T` / `W` / `Shift + W` / `C` / `E` | Terminal / Chrome / Chrome Incognito / Code / Explorer |
| `Win + D` / `Win + M` | Scratchpad Discord / Spotify (80% centered) |
| `Win + B` | Toggle YASB bar |
| `Win + 1`..`9` (`Win + Alt + 1`..`9`) | Focus workspace (`Move window to workspace`) |
| `Win + Q` / `F` / `V` | Close / Monocle / Float window |
| `Win + Arrow` | Focus window (`+Shift` move, `+Alt` resize) |
| `Win + .` / `,` (`+Shift`) | Cycle monitor (`Move window to monitor`) |
| `Win + Shift + R` | Retile komorebi |

---

## Prerequisites

`install.ps1` automatically installs everything via `winget`, or you can install them manually:

- **Core:** [Windows Terminal](https://github.com/microsoft/terminal), [PowerShell 7](https://github.com/PowerShell/PowerShell), [Git](https://git-scm.com/), and a Nerd Font (`JetBrainsMono Nerd Font`)
- **Desktop & Tiling:** [komorebi](https://github.com/LGUG2Z/komorebi), [masir](https://github.com/LGUG2Z/masir), [YASB](https://github.com/amnweb/yasb), [AutoHotkey v2](https://www.autohotkey.com/), and [Flow Launcher](https://www.flowlauncher.com/)
- **Apps used by keybinds:** [Google Chrome](https://www.google.com/chrome/) and [Visual Studio Code](https://code.visualstudio.com/)
- **CLI & Editor:** [starship](https://starship.rs/), [fastfetch](https://github.com/fastfetch-cli/fastfetch), [zoxide](https://github.com/ajeetdsouza/zoxide), [ripgrep](https://github.com/BurntSushi/ripgrep), MinGW and [Neovim](https://neovim.io/) ([NvChad](https://nvchad.com/))
- **App Themes & Context Menu:** [Spicetify](https://spicetify.app/) (needs the desktop Spotify, not the Store version), [Vencord](https://vencord.dev/) and [Nilesoft Shell](https://nilesoft.org/)

---

## Installation

Open a normal (non-admin) **Windows PowerShell** and choose one.

### Without git

```powershell
irm https://raw.githubusercontent.com/kenniko/Windows-Arch-Rising/main/bootstrap.ps1 | iex
```

### With git

```powershell
winget install --id Git.Git -e   # skip if git is already installed, otherwise reopen PowerShell afterwards
git clone https://github.com/kenniko/Windows-Arch-Rising.git "$HOME\Windows-Arch-Rising"
cd "$HOME\Windows-Arch-Rising"
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

## How to use

1. After installing, sign in to **Spotify** and **Discord** once.
2. Open `nvim` once so the plugins install, then run `:MasonInstallAll`.
3. Sign out and in again. The desktop then starts automatically at login.

Press `Win` to open Flow Launcher and `Win + /` to see the shortcuts (full list in [Keybindings](#keybindings)). The Windows taskbar is hidden; `Win + Alt + T` shows it again.

## Skip components

Available: `packages`, `wallpaper`, `spotify`, `discord`, `nilesoft`, `nvim`, `autostart`.

With git:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Skip spotify,discord
```

Without git:

```powershell
$env:ARCH_RISING_SKIP = 'spotify,discord'
irm https://raw.githubusercontent.com/kenniko/Windows-Arch-Rising/main/bootstrap.ps1 | iex
```

Windows Terminal, PowerShell 7 and Git are always installed.

## YASB API keys (optional)

Needed for the weather and GitHub widgets. Open the file:

```powershell
notepad "$HOME\.config\yasb\.env"
```

Fill it in and save:

```ini
YASB_WEATHER_API_KEY=your_api_key_here
YASB_GITHUB_TOKEN=your_github_token_here
```

- Weather key: free at [weatherapi.com](https://www.weatherapi.com/). Change the city with `location` in `~\.config\yasb\config.yaml`.
- GitHub token: create a [classic token](https://github.com/settings/tokens) with only the `notifications` scope.

Then run `yasbc reload`. Never commit `.env`.

## Restore

Stops the desktop and puts your previous configuration back:

```powershell
cd "$HOME\Windows-Arch-Rising"
powershell -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1 -RestoreBackup
```

---

## Credits

- **Theme:** Monochrome palette (`#0f0f0f`, `#c6c6c6`, `#e6e6e6`) with a pixel-art Arch wallpaper
- **Discord theme:** [system24](https://github.com/refact0r/system24) by refact0r (monochrome variant, see `discord/README.md`)
- **Spotify theme:** [Text](https://github.com/spicetify/spicetify-themes/tree/master/text) from spicetify-themes (monochrome + wallpaper variant)
- **Flow Launcher theme:** derived from the built-in *Blur Black Darker* theme
- **Ecosystem:** [fastfetch](https://github.com/fastfetch-cli/fastfetch), [komorebi](https://github.com/LGUG2Z/komorebi), [YASB](https://github.com/amnweb/yasb), [Windows Terminal](https://github.com/microsoft/terminal), [PowerShell](https://github.com/PowerShell/PowerShell), [starship](https://starship.rs/), [AutoHotkey](https://www.autohotkey.com/), [Flow Launcher](https://www.flowlauncher.com/), [Nilesoft Shell](https://nilesoft.org/), [Spicetify](https://spicetify.app/), [Vencord](https://vencord.dev/), and [Neovim](https://neovim.io/) ([NvChad](https://nvchad.com/))
