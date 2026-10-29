# AGENTS.md — Antigravity Linux Setup & Tooling

> This file serves as the context and roadmap guide for AI agents and developers working on this repository.

---

## Project Overview

- **Repository:** `ragibalasad/antigravity`
- **Purpose:** System-wide installer, configuration, and desktop integration for **Google Antigravity Desktop Application** and **Antigravity IDE** on Linux.
- **Primary Script:** `install.sh`

---

## Current Architecture & Capabilities

`install.sh` provides an end-to-end, zero-friction setup:
1. **Self-Elevation**: Prompts for root via `pkexec` (native graphical dialog on desktop) or `sudo` (CLI).
2. **Archive Discovery**: Detects tarballs from CLI parameters, working directory, script directory, or `~/Downloads`.
3. **System Placement**: Installs cleanly into `/opt/antigravity` and `/opt/antigravity-ide`.
4. **Security**: Sets `chmod 4755` setuid permissions on `chrome-sandbox` for both runtimes.
5. **Asset & Icon Processing**:
   - Parses `resources/app.asar` with an inline Python routine to extract native 512x512 `icon.png`.
   - Locates `code.png` (1024x1024) for the IDE.
   - Generates full standard hicolor resolution hierarchies (`16x16` up to `1024x1024`) in `/usr/share/icons/hicolor/` and `/usr/share/pixmaps/`.
6. **Desktop Integration**:
   - Creates validated FreeDesktop `.desktop` files in `/usr/share/applications/` with matching `StartupWMClass`.
   - Links binaries into `/usr/local/bin` (`antigravity`, `antigravity-app`, `antigravity-ide`, `agy-ide`).
   - Flushes GTK icon caches and desktop databases.

---

## Future Roadmap & Planned Features

### 1. Automated Download & Extract Pipeline
- **Auto-Download**: If local `Antigravity.tar.gz` and `Antigravity IDE.tar.gz` archives are not detected, automatically fetch the latest releases from official release endpoints.
- **Remote Source Configuration**: Configurable download mirrors or release channels (stable, beta, latest).
- **Integrity Verification**: Automatic SHA-256 checksum verification before extraction.
- **Seamless Stream Extraction**: Ability to stream and unpack archives directly to minimize temporary disk usage.
- **One-Line Remote Execution**: Support clean execution via:
  ```bash
  curl -fsSL https://raw.githubusercontent.com/ragibalasad/antigravity/main/install.sh | bash
  ```

### 2. Update & Version Management
- Check installed versions against upstream releases (`--check-updates`).
- In-place upgrade mechanism (`--update`).
- Uninstallation / cleanup flag (`--uninstall`).
