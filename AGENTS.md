# AGENTS.md — Antigravity Linux Setup & Tooling

> This file serves as the context and roadmap guide for AI agents and developers working on this repository.

---

## Project Overview

- **Repository:** `ragibalasad/antigravity`
- **Purpose:** System-wide installer, configuration, and desktop integration for **Google Antigravity Desktop Application** and **Antigravity IDE** on Linux.
- **Primary Script:** `install.sh`
- **Documentation:** `README.md` (keep user-facing usage instructions in simple English and in sync with `install.sh`)

---

## Current Architecture & Capabilities

`install.sh` provides an end-to-end, zero-friction setup:
1. **Self-Elevation**: Resolves absolute `SCRIPT_PATH` (`readlink -f`), relative CLI args, `CALLER_PWD`, and `CALLER_HOME`, then prompts for root via `pkexec` (native graphical dialog on desktop) or `sudo` (CLI).
2. **Archive Discovery**: Detects `.tar.gz` archives from CLI parameters (`$1`, `$2`), script directory, caller working directory, or `~/Downloads`.
3. **System Placement**: Installs cleanly into `/opt/antigravity` (with `/opt/antigravity-app` compatibility symlink) and `/opt/antigravity-ide`.
4. **Security**: Sets `chmod 4755` setuid permissions (`root:root`) on `chrome-sandbox` for both runtimes.
5. **Asset & Icon Processing**:
   - Parses `resources/app.asar` with an inline pure-Python routine to extract native 512x512 `icon.png`.
   - Locates `code.png` (1024x1024) for the IDE.
   - Generates full standard hicolor resolution hierarchies (`16x16` up to `1024x1024`) via Pillow when available, with a direct-copy fallback when Pillow is absent, into `/usr/share/icons/hicolor/` and `/usr/share/pixmaps/`.
6. **Desktop Integration**:
   - Creates validated FreeDesktop `.desktop` files in `/usr/share/applications/` with matching `StartupWMClass` (`Antigravity` and `antigravity-ide`).
   - Links binaries into `/usr/local/bin` (`antigravity`, `antigravity-app`, `antigravity-ide`, `agy-ide`).
   - Flushes system and caller user GTK icon caches and desktop databases.

---

## Current Limitations & Agent Guardrails

- **Elevation Path Invariant (`pkexec` / `sudo`)**: `pkexec` resets `PWD` and `HOME` to `/root`. Never pass raw `$0`, `$(pwd)`, `$HOME`, or relative CLI path arguments across `pkexec`/`sudo`; always resolve `SCRIPT_PATH` and forward `CALLER_PWD` and `CALLER_HOME` prior to elevation.
- **Archive Constraints**: `install.sh` currently only extracts `.tar.gz` archives (`tar -xzf ... --strip-components=1`) and requires **both** `Antigravity.tar.gz` and `Antigravity IDE.tar.gz` to be present on every run.
- **Desktop & Sandbox Invariants**: Preserve `chmod 4755` on `chrome-sandbox`, accurate `StartupWMClass` entries (so GNOME dock icons don't split or turn generic), and the zero-dependency Python fallback when Pillow is not installed.
- **Docs Sync**: Whenever CLI flags, supported archive types, or install paths change, update `README.md` alongside `install.sh`.

---

## Future Roadmap & Planned Features

### 1. Automated Download & Extract Pipeline
- **Auto-Download**: If local `Antigravity.tar.gz` and `Antigravity IDE.tar.gz` archives are not detected, automatically fetch the latest releases from official release endpoints.
- **Remote Source Configuration**: Configurable download mirrors or release channels (stable, beta, latest).
- **Integrity Verification**: Automatic SHA-256 checksum verification before extraction.
- **Seamless Stream Extraction**: Ability to stream and unpack archives directly to minimize temporary disk usage.
- **Archive Format Flexibility**: Add `.zip` archive extraction support (`unzip`) alongside `.tar.gz`.
- **One-Line Remote Execution**: Support clean execution via:
  ```bash
  curl -fsSL https://raw.githubusercontent.com/ragibalasad/antigravity/main/install.sh | bash
  ```

### 2. Update & Version Management
- Independent single-app install/update flags (`--app-only`, `--ide-only`) so users don't need both archives when updating just one app.
- Check installed versions against upstream releases (`--check-updates`).
- In-place upgrade mechanism (`--update`).
- Uninstallation / cleanup flag (`--uninstall`).
