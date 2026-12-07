<p align="center">
  <img src="assets/wintalia-banner.svg" alt="Wintalia" width="100%">
</p>

A clean, Linux-inspired Windows desktop rice bringing tiling window management, a minimalist status bar, and fast keyboard-driven navigation to Windows 10 and Windows 11.


<img width="1366" height="768" alt="image" src="https://github.com/user-attachments/assets/a0046028-8c42-41af-a972-093c5975adb9" />


---

## Included Components

* **[GlazeWM](https://github.com/glzr-io/glazewm):** A tiling window manager for Windows inspired by i3 and Polybar, providing keyboard-driven workspace management and automatic window tiling.
* **[YASB (Yet Another Status Bar)](https://github.com/amnweb/yasb)):** A lightweight, customizable top status bar built with Python and styled via CSS for workspaces, system stats, media controls, and clock widgets.
* **[Flow Launcher](https://github.com/Flow-Launcher/Flow.Launcher):** A fast, extensible application launcher and quick search tool matching the desktop theme.
* **Wallpaper:** Custom desktop wallpaper included in `wallpaper/` and applied automatically during setup.

---

## Repository Structure

```text
Wintalia/
├── install.ps1          # Cross-version interactive PowerShell installer (PS 5.1 & 7+)
├── yasb/                # YASB configuration (config.yaml & styles.css)
├── glazewm/             # GlazeWM tiling rules and keybindings (config.yaml)
├── flow-launcher/       # Flow Launcher themes and custom settings
├── wallpaper/           # Desktop wallpaper image
└── README.md
```

---

## Quick Installation (One-Line Command)

You can install and configure Wintalia directly from PowerShell without manually cloning the repository.

1. Open **PowerShell** (works on both Windows PowerShell 5.1 and PowerShell 7+).
2. Run the following command:

```powershell
irm https://raw.githubusercontent.com/NiriXD/Wintalia/main/install.ps1 | iex
```

### What the Installer Does
When executed, `install.ps1` automatically downloads the latest repository archive to a temporary directory and launches an interactive menu allowing you to toggle each step individually:

1. **Package Installation (`winget`):** Silently installs `AmN.yasb`, `glzr-io.glazewm`, and `Flow-Launcher.Flow-Launcher`.
2. **YASB Deployment:** Copies bar layouts and stylesheets into `~/.config/yasb`.
3. **GlazeWM Deployment:** Copies window rules and keybindings into `~/.glzr/glazewm`.
4. **Flow Launcher Deployment:** Applies custom themes and settings into `%APPDATA%\FlowLauncher`.
5. **Wallpaper Setup:** Applies the included wallpaper using the Windows desktop API.
6. **Autostart Configuration:** Enables autostart for YASB (`yasbc enable-autostart`) and adds GlazeWM to the Windows Startup folder.

> **Automatic Backups:** Before overwriting any existing configuration files, `install.ps1` automatically backs up your current folders to `~/.rice-backup-<timestamp>`.

---

## Manual Installation

If you prefer to inspect or modify the configuration files before installing:

1. Clone the repository:
   ```powershell
   git clone https://github.com/NiriXD/Wintalia
   ```
2. Run the interactive installer locally:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\install.ps1
   ```

---

## Post-Install Notes

* **Bar Icons:** If status bar icons render as empty boxes on Windows 10, install **Segoe Fluent Icons** and JetBrainsMono Nerd Font so all glyphs display properly.
* **Shortcut Conflicts:** Flow Launcher defaults to `Alt + Space` (Set to Ctrl+Space in this config). If you use `Ctrl` as your GlazeWM modifier key, change Flow Launcher's activation hotkey in its settings (e.g., to `Alt + Space` or `Alt + D`).
* **Windows Taskbar:** For the cleanest look with YASB at the top of the screen, enable **Automatically hide the taskbar** in Windows Taskbar settings (Or use [thide](https://github.com/amnweb/thide))
