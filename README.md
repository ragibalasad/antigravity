# Antigravity Linux One-Shot Installer

Automated, system-wide installer for **Antigravity Desktop Application** and **Antigravity IDE** on Linux.

## Features

- **Root Privilege Auto-Elevation**: Uses `pkexec` (native desktop authentication dialog in GUI environments) or `sudo` (in terminal sessions).
- **Embedded Icon Unpacking**: Automatically parses the Electron `resources/app.asar` archive to extract the official high-resolution `icon.png` (512x512) and IDE icon `code.png` (1024x1024).
- **Multi-Resolution Icon Sets**: Generates complete standard hicolor icon themes (`16x16`, `24x24`, `32x32`, `48x48`, `64x64`, `128x128`, `256x256`, `512x512`, `1024x1024`) and pixmaps in `/usr/share/icons/hicolor/` and `/usr/share/pixmaps/`.
- **System-wide Integration**:
  - Installs core app into `/opt/antigravity` (with `/opt/antigravity-app` compatibility symlinks).
  - Installs IDE into `/opt/antigravity-ide`.
  - Configures setuid permissions on `chrome-sandbox` (`chmod 4755`).
  - Creates global CLI shortcuts in `/usr/local/bin` (`antigravity`, `antigravity-app`, `antigravity-ide`, `agy-ide`).
  - Registers validated FreeDesktop `.desktop` launchers in `/usr/share/applications/` with accurate `StartupWMClass`.
  - Flushes and updates icon caches and desktop application databases.

## Usage

Place `install.sh` in the same directory as `Antigravity.tar.gz` and `Antigravity IDE.tar.gz` (or keep the archives in `~/Downloads`), then run:

```bash
chmod +x install.sh
./install.sh
```

You can also pass custom archive paths as arguments:

```bash
./install.sh /path/to/Antigravity.tar.gz /path/to/"Antigravity IDE.tar.gz"
```
