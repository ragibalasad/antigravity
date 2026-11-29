# Antigravity Linux Installer

A simple one-step script (`install.sh`) that installs **Antigravity** and **Antigravity IDE** system-wide on Linux, sets up terminal commands, and fixes desktop menu icons so they don't appear blank.

---

## What You Need

Download both Linux `.tar.gz` archives:
- `Antigravity.tar.gz`
- `Antigravity IDE.tar.gz`

Put them in the same folder as `install.sh` (or keep them in `~/Downloads`).

---

## How to Install

1. Open a terminal in the folder containing `install.sh`.
2. Make the script executable (you only need to do this once):
   ```bash
   chmod +x install.sh
   ```
3. Run the installer:
   ```bash
   ./install.sh
   ```
4. Enter your password when prompted (it uses your desktop password prompt or `sudo` to install into `/opt`).

---

## How to Update to a New Version

When a new version comes out:

- **Easiest way:** Replace the old `.tar.gz` file in the same folder as `install.sh` (keeping the exact name `Antigravity.tar.gz` or `Antigravity IDE.tar.gz`), then run:
  ```bash
  ./install.sh
  ```
- **Or pass the file paths directly** (Antigravity App first, Antigravity IDE second):
  ```bash
  ./install.sh /path/to/Antigravity.tar.gz "/path/to/Antigravity IDE.tar.gz"
  ```

> **Note:** Both archives are needed each time you run the script. Your personal settings and workspace data are kept safe during updates.

---

## How to Launch the Apps

- **From your Desktop Menu:** Search for **Antigravity** or **Antigravity IDE**.
- **From any Terminal:**
  - `antigravity` (or `antigravity-app`) — launches the Antigravity Desktop App
  - `antigravity-ide` (or `agy-ide`) — launches Antigravity IDE

---

## What the Script Does Behind the Scenes

- Extracts the apps into `/opt/antigravity` and `/opt/antigravity-ide`
- Sets `chrome-sandbox` permissions (`4755`) so Electron sandboxing works properly
- Extracts the embedded app icon from `resources/app.asar` and the IDE icon (`code.png`), then generates icons across sizes (`16x16` to `1024x1024`) in `/usr/share/icons/hicolor/` and `/usr/share/pixmaps/`
- Creates menu shortcuts in `/usr/share/applications/` and terminal links in `/usr/local/bin/`
- Refreshes your desktop and icon caches automatically
