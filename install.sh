#!/usr/bin/env bash
# ==============================================================================
# One-shot Installer for Antigravity & Antigravity IDE
#
# Extracts archives, installs system-wide to /opt, extracts embedded icons,
# generates multi-resolution hicolor icon sets, creates valid .desktop entries,
# and updates the desktop database and icon caches.
# ==============================================================================
set -euo pipefail

# 1. Resolve absolute paths before elevation (pkexec resets PWD to /root)
SCRIPT_PATH="$(readlink -f "${BASH_SOURCE[0]}")"
CALLER_PWD="${CALLER_PWD:-$(pwd)}"
CALLER_HOME="${CALLER_HOME:-${HOME}}"

if [ "$(id -u)" -ne 0 ]; then
  ELEVATED_ARGS=()
  for arg in "$@"; do
    if [ -e "${arg}" ]; then
      ELEVATED_ARGS+=("$(readlink -f "${arg}")")
    else
      ELEVATED_ARGS+=("${arg}")
    fi
  done

  if command -v pkexec >/dev/null 2>&1 && [ -n "${DISPLAY:-${WAYLAND_DISPLAY:-}}" ]; then
    echo "Requesting root privileges via pkexec..."
    exec pkexec env DISPLAY="${DISPLAY:-}" WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-}" XAUTHORITY="${XAUTHORITY:-}" CALLER_PWD="${CALLER_PWD}" CALLER_HOME="${CALLER_HOME}" "${SCRIPT_PATH}" ${ELEVATED_ARGS[@]+"${ELEVATED_ARGS[@]}"}
  elif command -v sudo >/dev/null 2>&1; then
    echo "Requesting root privileges via sudo..."
    exec sudo env CALLER_PWD="${CALLER_PWD}" CALLER_HOME="${CALLER_HOME}" "${SCRIPT_PATH}" ${ELEVATED_ARGS[@]+"${ELEVATED_ARGS[@]}"}
  else
    echo "Error: This script must be run as root." >&2
    exit 1
  fi
fi

# Detect original user if elevated
CALLER_USER="${SUDO_USER:-${PKEXEC_UID:-}}"
if [ -n "${CALLER_USER}" ] && [[ "${CALLER_USER}" =~ ^[0-9]+$ ]]; then
  CALLER_USER="$(id -un "${CALLER_USER}" 2>/dev/null || echo "")"
fi

USER_HOME="${CALLER_HOME:-}"
if [ -z "${USER_HOME}" ] && [ -n "${CALLER_USER}" ] && id -u "${CALLER_USER}" >/dev/null 2>&1; then
  USER_HOME="$(getent passwd "${CALLER_USER}" | cut -d: -f6 || true)"
fi
USER_HOME="${USER_HOME:-${HOME}}"

SCRIPT_DIR="$(cd "$(dirname "${SCRIPT_PATH}")" && pwd)"

# 2. Locate tar archives
APP_TAR="${1:-}"
IDE_TAR="${2:-}"

if [ -z "${APP_TAR}" ] || [ ! -f "${APP_TAR}" ]; then
  APP_CANDIDATES=(
    "${SCRIPT_DIR}/Antigravity.tar.gz"
    "${CALLER_PWD}/Antigravity.tar.gz"
    "${USER_HOME}/Downloads/antigravity-setup/Antigravity.tar.gz"
    "${USER_HOME}/Downloads/Antigravity.tar.gz"
  )
  for candidate in "${APP_CANDIDATES[@]}"; do
    if [ -f "${candidate}" ]; then
      APP_TAR="${candidate}"
      break
    fi
  done
fi

if [ -z "${IDE_TAR}" ] || [ ! -f "${IDE_TAR}" ]; then
  IDE_CANDIDATES=(
    "${SCRIPT_DIR}/Antigravity IDE.tar.gz"
    "${CALLER_PWD}/Antigravity IDE.tar.gz"
    "${USER_HOME}/Downloads/antigravity-setup/Antigravity IDE.tar.gz"
    "${USER_HOME}/Downloads/Antigravity IDE.tar.gz"
  )
  for candidate in "${IDE_CANDIDATES[@]}"; do
    if [ -f "${candidate}" ]; then
      IDE_TAR="${candidate}"
      break
    fi
  done
fi

if [ -z "${APP_TAR}" ] || [ -z "${IDE_TAR}" ]; then
  echo "Error: Could not locate 'Antigravity.tar.gz' and/or 'Antigravity IDE.tar.gz'." >&2
  echo "Please place this script in the directory containing both tar.gz files." >&2
  exit 1
fi

echo "=========================================================="
echo " Antigravity & Antigravity IDE System-wide Installer"
echo "=========================================================="
echo "App Archive: ${APP_TAR}"
echo "IDE Archive: ${IDE_TAR}"

# Target directories
OPT_APP="/opt/antigravity"
OPT_IDE="/opt/antigravity-ide"
TMP_DIR="$(mktemp -d /tmp/antigravity-install-XXXXXX)"

cleanup() {
  rm -rf "${TMP_DIR}"
}
trap cleanup EXIT

# 3. Extract applications directly to /opt
echo "[1/6] Extracting Antigravity App to ${OPT_APP}..."
rm -rf "${OPT_APP}" /opt/antigravity-app
mkdir -p "${OPT_APP}"
tar -xzf "${APP_TAR}" -C "${OPT_APP}" --strip-components=1

# Maintain backward compatibility links
ln -sf "${OPT_APP}" /opt/antigravity-app
ln -sf . "${OPT_APP}/Antigravity-x64"

echo "[2/6] Extracting Antigravity IDE to ${OPT_IDE}..."
rm -rf "${OPT_IDE}"
mkdir -p "${OPT_IDE}"
tar -xzf "${IDE_TAR}" -C "${OPT_IDE}" --strip-components=1

# 4. Set proper permissions & chrome-sandbox setuid
echo "[3/6] Setting permissions and sandbox security..."
chown -R root:root "${OPT_APP}" "${OPT_IDE}"
chmod -R u=rwX,go=rX "${OPT_APP}" "${OPT_IDE}"

if [ -f "${OPT_APP}/chrome-sandbox" ]; then
  chmod 4755 "${OPT_APP}/chrome-sandbox"
fi
if [ -f "${OPT_IDE}/chrome-sandbox" ]; then
  chmod 4755 "${OPT_IDE}/chrome-sandbox"
fi

# Ensure bin executables have execute rights
chmod +x "${OPT_APP}/antigravity" "${OPT_IDE}/antigravity-ide" "${OPT_IDE}/bin/antigravity-ide"

# 5. Extract and generate icon sets
echo "[4/6] Extracting and generating high-resolution icon sets..."
python3 - <<PYEOF
import os, struct, json
from pathlib import Path

tmp_dir = "${TMP_DIR}"
opt_app = "${OPT_APP}"
opt_ide = "${OPT_IDE}"

# --- Extract icon.png directly from Electron app.asar ---
asar_path = os.path.join(opt_app, "resources", "app.asar")
app_icon_extracted = os.path.join(tmp_dir, "antigravity-512.png")

with open(asar_path, "rb") as f:
    f.seek(12)
    json_len = struct.unpack("<I", f.read(4))[0]
    header = json.loads(f.read(json_len).decode("utf-8"))
    base_offset = (16 + json_len + 3) & ~3
    
    icon_info = header["files"]["icon.png"]
    f.seek(base_offset + int(icon_info["offset"]))
    data = f.read(icon_info["size"])
    with open(app_icon_extracted, "wb") as out:
        out.write(data)

# --- Locate IDE icon ---
ide_icon_extracted = os.path.join(opt_ide, "resources", "app", "resources", "linux", "code.png")
if not os.path.exists(ide_icon_extracted):
    # Fallback search if path varies
    for path in Path(opt_ide).glob("**/code.png"):
        ide_icon_extracted = str(path)
        break

# Save copies inside app folders for direct path referencing
for dest in [
    os.path.join(opt_app, "icon.png"),
    os.path.join(opt_app, "resources", "icon.png"),
    os.path.join(opt_app, "assets", "icon.png"),
]:
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    with open(app_icon_extracted, "rb") as src_f, open(dest, "wb") as dst_f:
        dst_f.write(src_f.read())

with open(ide_icon_extracted, "rb") as src_f, open(os.path.join(opt_ide, "icon.png"), "wb") as dst_f:
    dst_f.write(src_f.read())

# --- Install Icons to System ---
sizes = [16, 24, 32, 48, 64, 128, 256, 512]

has_pil = False
try:
    from PIL import Image
    has_pil = True
except ImportError:
    pass

pixmaps_dir = "/usr/share/pixmaps"
os.makedirs(pixmaps_dir, exist_ok=True)

if has_pil:
    app_img = Image.open(app_icon_extracted)
    ide_img = Image.open(ide_icon_extracted)
    
    for s in sizes:
        d = f"/usr/share/icons/hicolor/{s}x{s}/apps"
        os.makedirs(d, exist_ok=True)
        app_img.resize((s, s), Image.Resampling.LANCZOS).save(os.path.join(d, "antigravity.png"))
        app_img.resize((s, s), Image.Resampling.LANCZOS).save(os.path.join(d, "antigravity-app.png"))
        ide_img.resize((s, s), Image.Resampling.LANCZOS).save(os.path.join(d, "antigravity-ide.png"))
        
    # 1024x1024 for IDE
    d1024 = "/usr/share/icons/hicolor/1024x1024/apps"
    os.makedirs(d1024, exist_ok=True)
    ide_img.resize((1024, 1024), Image.Resampling.LANCZOS).save(os.path.join(d1024, "antigravity-ide.png"))
    
    # Pixmaps fallback
    app_img.resize((512, 512), Image.Resampling.LANCZOS).save(os.path.join(pixmaps_dir, "antigravity.png"))
    app_img.resize((512, 512), Image.Resampling.LANCZOS).save(os.path.join(pixmaps_dir, "antigravity-app.png"))
    ide_img.resize((512, 512), Image.Resampling.LANCZOS).save(os.path.join(pixmaps_dir, "antigravity-ide.png"))
else:
    # Direct copy fallback if PIL is missing
    d512 = "/usr/share/icons/hicolor/512x512/apps"
    d1024 = "/usr/share/icons/hicolor/1024x1024/apps"
    os.makedirs(d512, exist_ok=True)
    os.makedirs(d1024, exist_ok=True)
    
    import shutil
    shutil.copyfile(app_icon_extracted, os.path.join(d512, "antigravity.png"))
    shutil.copyfile(app_icon_extracted, os.path.join(d512, "antigravity-app.png"))
    shutil.copyfile(ide_icon_extracted, os.path.join(d1024, "antigravity-ide.png"))
    shutil.copyfile(app_icon_extracted, os.path.join(pixmaps_dir, "antigravity.png"))
    shutil.copyfile(app_icon_extracted, os.path.join(pixmaps_dir, "antigravity-app.png"))
    shutil.copyfile(ide_icon_extracted, os.path.join(pixmaps_dir, "antigravity-ide.png"))

print("Icons processed and installed successfully.")
PYEOF

# 6. Global CLI symlinks in /usr/local/bin
echo "[5/6] Creating global symlinks in /usr/local/bin..."
mkdir -p /usr/local/bin
ln -sf "${OPT_APP}/antigravity" /usr/local/bin/antigravity
ln -sf "${OPT_APP}/antigravity" /usr/local/bin/antigravity-app
ln -sf "${OPT_IDE}/bin/antigravity-ide" /usr/local/bin/antigravity-ide
ln -sf "${OPT_IDE}/bin/antigravity-ide" /usr/local/bin/agy-ide

# 7. Desktop Entries
echo "[6/6] Creating FreeDesktop .desktop entries..."
mkdir -p /usr/share/applications

cat << 'EOF' > /usr/share/applications/antigravity.desktop
[Desktop Entry]
Version=1.0
Type=Application
Name=Antigravity
GenericName=AI Assistant
Comment=Antigravity Desktop Application
Exec=/usr/local/bin/antigravity %U
Icon=antigravity
Terminal=false
StartupNotify=true
StartupWMClass=Antigravity
Categories=Development;
MimeType=x-scheme-handler/antigravity;
Keywords=antigravity;ai;assistant;google;
EOF

cp /usr/share/applications/antigravity.desktop /usr/share/applications/antigravity-app.desktop

cat << 'EOF' > /usr/share/applications/antigravity-ide.desktop
[Desktop Entry]
Version=1.0
Type=Application
Name=Antigravity IDE
GenericName=Code Editor
Comment=Antigravity Integrated Development Environment
Exec=/usr/local/bin/antigravity-ide %F
Icon=antigravity-ide
Terminal=false
StartupNotify=true
StartupWMClass=antigravity-ide
Categories=Development;IDE;
MimeType=text/plain;inode/directory;
Keywords=antigravity;ide;editor;code;development;
Actions=new-empty-window;

[Desktop Action new-empty-window]
Name=New Empty Window
Exec=/usr/local/bin/antigravity-ide --new-window %F
Icon=antigravity-ide
EOF

# Refresh system caches
echo "Updating desktop database and icon caches..."
update-desktop-database /usr/share/applications 2>/dev/null || true
gtk-update-icon-cache -f -t /usr/share/icons/hicolor 2>/dev/null || true

# Refresh user cache if executed via sudo/pkexec
if [ -n "${USER_HOME}" ] && [ "${USER_HOME}" != "/root" ] && [ -d "${USER_HOME}" ]; then
  update-desktop-database "${USER_HOME}/.local/share/applications" 2>/dev/null || true
  gtk-update-icon-cache -f -t "${USER_HOME}/.local/share/icons/hicolor" 2>/dev/null || true
fi

echo ""
echo "=========================================================="
echo " Installation completed successfully!"
echo "=========================================================="
echo " - Core App:       ${OPT_APP}  (CLI: antigravity / antigravity-app)"
echo " - IDE:            ${OPT_IDE}  (CLI: antigravity-ide / agy-ide)"
echo " - Desktop Icons:  Installed to /usr/share/icons/hicolor/ and /usr/share/pixmaps/"
echo " - Desktop Menus:  Installed to /usr/share/applications/"
echo "=========================================================="
