#!/usr/bin/env bash
# ============================================================
#  Nokiatis Launcher — Linux installer
#
#  Installs the Nokiatis Launcher on any x86_64 Linux distro.
#  Nothing is compiled or built — it downloads the official,
#  signed release artifact and installs it.
#
#  One-command install:
#    curl -fsSL https://raw.githubusercontent.com/itzraynx/nokiatis-luancher-undates/main/install.sh | bash
#
#  Flags:
#    --appimage   force the portable AppImage install (user-level, no sudo)
#    --deb        force the .deb package (Debian/Ubuntu family, needs sudo)
#    --rpm        force the .rpm package (Fedora/openSUSE family, needs sudo)
#    --uninstall  remove everything this script installed
#    --help       show this help
# ============================================================
set -euo pipefail

REPO_RAW="https://raw.githubusercontent.com/itzraynx/nokiatis-luancher-undates/main"
REPO_RELEASES="https://github.com/itzraynx/nokiatis-luancher-undates/releases"
API_LATEST="https://api.github.com/repos/itzraynx/nokiatis-luancher-undates/releases/latest"
MANIFEST_URL="$REPO_RAW/latest.json"

DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}"
INSTALL_DIR="$DATA_DIR/nokiatis-launcher"
APPIMAGE="$INSTALL_DIR/nokiatis-launcher.AppImage"
BIN_DIR="$HOME/.local/bin"
WRAPPER="$BIN_DIR/nokiatis-launcher"
DESKTOP_DIR="$DATA_DIR/applications"
DESKTOP_FILE="$DESKTOP_DIR/nokiatis-launcher.desktop"
ICON_FILE="$DATA_DIR/icons/hicolor/128x128/apps/nokiatis-launcher.png"
ICON_NAME="nokiatis-launcher"

# ---------- output helpers ----------
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  C_G="\033[1;32m"; C_Y="\033[1;33m"; C_R="\033[1;31m"; C_B="\033[1;34m"; C_0="\033[0m"
else
  C_G=""; C_Y=""; C_R=""; C_B=""; C_0=""
fi
info() { printf "${C_B}[i]${C_0} %s\n" "$*"; }
ok()   { printf "${C_G}[✓]${C_0} %s\n" "$*"; }
warn() { printf "${C_Y}[!]${C_0} %s\n" "$*" >&2; }
die()  { printf "${C_R}[✗]${C_0} %s\n" "$*" >&2; exit 1; }

# ---------- tiny helpers ----------
need_cmd() { command -v "$1" >/dev/null 2>&1; }

run_as_root() {
  if [ "$(id -u)" -eq 0 ]; then "$@"
  elif need_cmd sudo; then sudo "$@"
  else return 1
  fi
}

can_root() { [ "$(id -u)" -eq 0 ] || need_cmd sudo; }

fetch() { # fetch URL -> stdout
  if need_cmd curl; then curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 15 "$1"
  elif need_cmd wget; then wget -qO- "$1"
  else die "Neither curl nor wget found — please install one and retry."
  fi
}

download() { # download URL FILE
  if need_cmd curl; then
    if [ -t 1 ]; then curl -fL --retry 3 --retry-delay 2 --connect-timeout 15 --progress-bar -o "$2" "$1"
    else curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 15 -o "$2" "$1"; fi
  elif need_cmd wget; then
    if [ -t 1 ]; then wget -q --show-progress -O "$2" "$1"
    else wget -qO "$2" "$1"; fi
  else die "Neither curl nor wget found — please install one and retry."
  fi
}

# ---------- system detection ----------
detect_arch() {
  ARCH="$(uname -m)"
  case "$ARCH" in
    x86_64|amd64) ;;
    aarch64|arm64) die "Linux ARM builds are not available yet (macOS/Windows only). This installer supports x86_64 Linux." ;;
    *) die "Unsupported CPU architecture: $ARCH (this installer supports x86_64 Linux)." ;;
  esac
}

detect_distro() {
  OS_ID="unknown"; OS_ID_LIKE=""
  if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    OS_ID="$(. /etc/os-release; printf '%s' "${ID:-unknown}" | tr '[:upper:]' '[:lower:]')"
    OS_ID_LIKE="$(. /etc/os-release; printf '%s' "${ID_LIKE:-}" | tr '[:upper:]' '[:lower:]')"
  fi
  case " $OS_ID $OS_ID_LIKE " in
    *cachyos*|*arch*|*manjaro*|*endeavouros*|*garuda*|*artix*|*archcraft*) DISTRO_FAMILY="arch" ;;
    *debian*|*ubuntu*|*mint*|*pop*|*kali*|*elementary*|*zorin*|*neon*|*deepin*) DISTRO_FAMILY="debian" ;;
    *fedora*|*rhel*|*centos*|*rocky*|*almalinux*|*nobara*|*mageia*|*mandriva*) DISTRO_FAMILY="fedora" ;;
    *suse*|*sles*) DISTRO_FAMILY="suse" ;;
    *) DISTRO_FAMILY="other" ;;
  esac
}

# ---------- manifest (latest.json) ----------
# Fields are extracted with grep/sed only — no jq/python required.
# Each asset block in latest.json looks like:
#   { "name": "...", "browser_download_url": "...", "download_count": N, "sha256": "..." }
manifest_asset() { # $1 = extended regex matching the asset name
  printf '%s\n' "$MANIFEST" | sed -n 's/.*"name": "\([^"]*\)".*/\1/p' | grep -m1 -E "$1" || true
}
manifest_url() { # $1 = exact asset name
  printf '%s\n' "$MANIFEST" | grep -F -A4 "\"name\": \"$1\"" | sed -n 's/.*"browser_download_url": "\([^"]*\)".*/\1/p' | head -n1 || true
}
manifest_sha() { # $1 = exact asset name
  printf '%s\n' "$MANIFEST" | grep -F -A4 "\"name\": \"$1\"" | sed -n 's/.*"sha256": "\([^"]*\)".*/\1/p' | head -n1 || true
}

load_manifest() {
  info "Fetching release manifest (latest.json)…"
  if MANIFEST="$(fetch "$MANIFEST_URL" 2>/dev/null)"; then
    TAG="$(printf '%s\n' "$MANIFEST" | sed -n 's/.*"tag_name": "\([^"]*\)".*/\1/p' | head -n1)"
  else
    warn "latest.json not reachable — falling back to the GitHub releases API."
    MANIFEST=""
    TAG="$(fetch "$API_LATEST" | sed -n 's/.*"tag_name": "\([^"]*\)".*/\1/p' | head -n1 || true)"
  fi
  [ -n "$TAG" ] || die "Could not determine the latest release version."
  VERSION="${TAG#v}"
  ok "Latest version: $VERSION"
}

verify_sha256() { # $1 = file, $2 = expected sha256 (may be empty)
  if [ -z "$2" ]; then
    warn "No SHA-256 checksum available for this download — skipping verification."
    return 0
  fi
  info "Verifying SHA-256…"
  local actual
  actual="$(sha256sum "$1" | awk '{print $1}')"
  if [ "$actual" != "$2" ]; then
    die "SHA-256 mismatch for $1
  expected: $2
  actual:   $actual"
  fi
  ok "Checksum verified."
}

# ---------- AppImage install (user-level, no sudo, works everywhere) ----------
write_wrapper() {
  mkdir -p "$BIN_DIR"
  cat > "$WRAPPER" <<'WRAP'
#!/bin/sh
# Nokiatis Launcher — created by install.sh
#
# Robust launcher: writes a log (launcher.log) and works around known
# silent-startup failures:
#   - NVIDIA + WebKitGTK: the DMABUF renderer can freeze the window at
#     startup — WEBKIT_DISABLE_DMABUF_RENDERER=1 is set on NVIDIA systems
#   - no working FUSE/libfuse2: the AppImage is extracted once and the
#     extracted copy is run directly (fast startup on every run)

APPDIR="__INSTALL_DIR__"
APPIMAGE="$APPDIR/nokiatis-launcher.AppImage"
LOG="$APPDIR/launcher.log"
EXTRACTED="$APPDIR/squashfs-root"
STAMP="$APPDIR/.appimage-stamp"

# WebKitGTK can freeze at startup on NVIDIA drivers (DMABUF renderer).
if [ -e /proc/driver/nvidia/version ] || command -v nvidia-smi >/dev/null 2>&1 || lsmod 2>/dev/null | grep -q '^nvidia'; then
  export WEBKIT_DISABLE_DMABUF_RENDERER=1
fi

echo "=== started $(date) | nvidia-dmabuf-fix=${WEBKIT_DISABLE_DMABUF_RENDERER:-off} ===" >> "$LOG"

fuse_ok() {
  [ -e /dev/fuse ] || return 1
  { [ -x /usr/bin/fusermount ] || [ -x /bin/fusermount ]; } || return 1
  command -v ldconfig >/dev/null 2>&1 || return 1
  ldconfig -p 2>/dev/null | grep -q 'libfuse\.so\.2' || return 1
  return 0
}

launch() {
  if [ -t 1 ]; then
    "$@"
  else
    "$@" >> "$LOG" 2>&1
  fi
}

if fuse_ok; then
  launch "$APPIMAGE" "$@"
  rc=$?
else
  ident="$(stat -c '%s_%Y' "$APPIMAGE" 2>/dev/null || echo 0)"
  if [ ! -x "$EXTRACTED/AppRun" ] || [ "$(cat "$STAMP" 2>/dev/null)" != "$ident" ]; then
    echo "no working FUSE — extracting AppImage (one-time)…" >> "$LOG"
    rm -rf "$EXTRACTED"
    ( cd "$APPDIR" && "$APPIMAGE" --appimage-extract >/dev/null 2>>"$LOG" ) || true
    printf '%s' "$ident" > "$STAMP"
  fi
  if [ -x "$EXTRACTED/AppRun" ]; then
    launch "$EXTRACTED/AppRun" "$@"
    rc=$?
  else
    echo "ERROR: could not extract the AppImage" >> "$LOG"
    rc=1
  fi
fi

if [ "$rc" -ne 0 ]; then
  echo "exited with code $rc" >> "$LOG"
  command -v notify-send >/dev/null 2>&1 && notify-send -u critical "Nokiatis Launcher" "The launcher exited unexpectedly (code $rc). Details: $LOG" 2>/dev/null
fi
exit "$rc"
WRAP
  sed -i "s|__INSTALL_DIR__|$INSTALL_DIR|" "$WRAPPER"
  chmod +x "$WRAPPER"
  ln -sf "$WRAPPER" "$BIN_DIR/nokiatis"
}

extract_icon() {
  # Best effort: pull the embedded icon out of the AppImage (no FUSE needed).
  ( cd "$INSTALL_DIR" && "$APPIMAGE" --appimage-extract 'usr/share/icons/*' >/dev/null 2>&1 ) || return 1
  local src
  src="$(find "$INSTALL_DIR/squashfs-root/usr/share/icons" -name '*.png' -path '*128x128*' 2>/dev/null | head -n1)"
  [ -n "$src" ] || src="$(find "$INSTALL_DIR/squashfs-root/usr/share/icons" -name '*.png' 2>/dev/null | head -n1)"
  [ -n "$src" ] || return 1
  mkdir -p "$(dirname "$ICON_FILE")"
  cp "$src" "$ICON_FILE"
  rm -rf "$INSTALL_DIR/squashfs-root"
  return 0
}

write_desktop_entry() { # $1 = icon name
  mkdir -p "$DESKTOP_DIR"
  cat > "$DESKTOP_FILE" <<EOF
[Desktop Entry]
Categories=Game;
Comment=A sleek Minecraft launcher with its own identity
Exec=$WRAPPER %U
Icon=$1
MimeType=application/x-modrinth-modpack+zip;x-scheme-handler/modrinth
Name=Nokiatis Launcher
Terminal=false
Type=Application
EOF
  need_cmd update-desktop-database && update-desktop-database "$DESKTOP_DIR" >/dev/null 2>&1 || true
}

ensure_path() {
  case ":$PATH:" in *":$BIN_DIR:"*) return 0 ;; esac
  export PATH="$BIN_DIR:$PATH"
  local rc
  for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
    [ -f "$rc" ] || continue
    if ! grep -qs '\.local/bin' "$rc"; then
      printf '\n# Nokiatis Launcher\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$rc"
      ok "Added ~/.local/bin to PATH in $rc"
    fi
  done
}

try_install_fuse() {
  # AppImages normally need libfuse2 + the fusermount helper. Install them when
  # we can; the wrapper falls back to one-time extraction either way.
  if [ -e /dev/fuse ] && { [ -x /usr/bin/fusermount ] || [ -x /bin/fusermount ]; } \
     && need_cmd ldconfig && ldconfig -p 2>/dev/null | grep -q 'libfuse\.so\.2'; then
    return 0
  fi
  info "libfuse2/fusermount not found — trying to install them (AppImage support)…"
  case "$DISTRO_FAMILY" in
    arch)   run_as_root pacman -S --noconfirm --needed fuse2 && return 0 || true ;;
    debian) { run_as_root apt-get install -y libfuse2t64 2>/dev/null || run_as_root apt-get install -y libfuse2; } && return 0 || true ;;
    fedora) run_as_root dnf install -y fuse-libs fuse && return 0 || true ;;
    suse)   run_as_root zypper --non-interactive install fuse && return 0 || true ;;
  esac
  warn "Could not install libfuse2 — the launcher will extract itself once at first start (works fine either way)."
  return 0
}

install_appimage() {
  local asset url sha
  asset="$(manifest_asset '_(amd64|x86_64)\.AppImage$')"
  if [ -z "$asset" ]; then asset="Nokiatis.Launcher_${VERSION}_amd64.AppImage"; fi
  url="$(manifest_url "$asset")"
  [ -n "$url" ] || url="$REPO_RELEASES/download/$TAG/$asset"
  sha="$(manifest_sha "$asset")"

  info "Installing Nokiatis Launcher $VERSION (portable AppImage, user-level)…"
  mkdir -p "$INSTALL_DIR"
  info "Downloading $asset (~110 MB, this may take a minute)…"
  download "$url" "$APPIMAGE.part"
  verify_sha256 "$APPIMAGE.part" "$sha"
  mv "$APPIMAGE.part" "$APPIMAGE"
  chmod +x "$APPIMAGE"

  write_wrapper
  try_install_fuse

  local icon_name="$ICON_NAME"
  info "Extracting the launcher icon…"
  extract_icon || { icon_name="applications-games"; warn "Could not extract the icon — using a generic one."; }
  write_desktop_entry "$icon_name"
  ensure_path

  [ -x "$APPIMAGE" ] || die "Installation failed — the AppImage file is missing."
  [ -x "$WRAPPER" ] || die "Installation failed — the nokiatis-launcher command is missing."
  ok "Nokiatis Launcher $VERSION installed!"
  echo
  info "Start it from your app menu (“Nokiatis Launcher”) or run:  nokiatis-launcher"
}

# ---------- native package installs ----------
package_installed_deb() {
  need_cmd dpkg && dpkg -s nokiatis-launcher 2>/dev/null | grep -q '^Status: install ok installed'
}
package_installed_rpm() {
  need_cmd rpm && rpm -q nokiatis-launcher >/dev/null 2>&1
}

install_deb() {
  need_cmd dpkg || { warn "dpkg not found — falling back to the AppImage install."; install_appimage; return 0; }
  local asset url sha
  asset="$(manifest_asset '_(amd64|x86_64)\.deb$')"
  [ -n "$asset" ] || asset="Nokiatis.Launcher_${VERSION}_amd64.deb"
  url="$(manifest_url "$asset")"
  [ -n "$url" ] || url="$REPO_RELEASES/download/$TAG/$asset"
  sha="$(manifest_sha "$asset")"

  info "Installing Nokiatis Launcher $VERSION (.deb package)…"
  local tmp; tmp="$(mktemp -d)"
  info "Downloading $asset…"
  download "$url" "$tmp/$asset"
  verify_sha256 "$tmp/$asset" "$sha"

  if run_as_root apt-get install -y "$tmp/$asset" && package_installed_deb; then
    rm -rf "$tmp"
    ok "Nokiatis Launcher $VERSION installed!"
    echo
    info "Start it from your app menu (“Nokiatis Launcher”) or run:  nokiatis-launcher"
    return 0
  fi

  warn "apt install failed — trying dpkg + dependency fix…"
  run_as_root dpkg -i "$tmp/$asset" || true
  run_as_root apt-get install -f -y || true

  # Only claim success if the package is REALLY installed and configured.
  if package_installed_deb; then
    rm -rf "$tmp"
    ok "Nokiatis Launcher $VERSION installed!"
    echo
    info "Start it from your app menu (“Nokiatis Launcher”) or run:  nokiatis-launcher"
    return 0
  fi

  # The package really did not install (e.g. missing dependencies like
  # libwebkit2gtk-4.1-0, or no root permissions) — clean up any broken
  # leftover state and fall back to the portable AppImage, which bundles
  # everything it needs and installs user-level without sudo.
  warn "The .deb package could NOT be installed (missing dependencies or not enough permissions)."
  run_as_root dpkg --remove --force-remove-reinstreq nokiatis-launcher >/dev/null 2>&1 || true
  rm -rf "$tmp"
  warn "Falling back to the portable AppImage — it bundles all required libraries."
  install_appimage
}

install_rpm() {
  local asset url sha
  asset="$(manifest_asset '(x86_64|amd64)\.rpm$')"
  [ -n "$asset" ] || asset="Nokiatis.Launcher-${VERSION}-1.x86_64.rpm"
  url="$(manifest_url "$asset")"
  [ -n "$url" ] || url="$REPO_RELEASES/download/$TAG/$asset"
  sha="$(manifest_sha "$asset")"

  info "Installing Nokiatis Launcher $VERSION (.rpm package)…"
  local tmp; tmp="$(mktemp -d)"
  info "Downloading $asset…"
  download "$url" "$tmp/$asset"
  verify_sha256 "$tmp/$asset" "$sha"

  if need_cmd dnf; then run_as_root dnf install -y "$tmp/$asset" || true
  elif need_cmd yum; then run_as_root yum localinstall -y "$tmp/$asset" || true
  elif need_cmd zypper; then run_as_root zypper --non-interactive install "$tmp/$asset" || true
  elif need_cmd rpm; then run_as_root rpm -Uvh "$tmp/$asset" || true
  else
    rm -rf "$tmp"
    warn "No supported RPM tool found — falling back to the AppImage install."
    install_appimage; return 0
  fi

  # Only claim success if the package is REALLY installed.
  if package_installed_rpm; then
    rm -rf "$tmp"
    ok "Nokiatis Launcher $VERSION installed!"
    echo
    info "Start it from your app menu (“Nokiatis Launcher”) or run:  nokiatis-launcher"
    return 0
  fi

  warn "The .rpm package could NOT be installed (missing dependencies or not enough permissions)."
  run_as_root rpm -e --allmatches nokiatis-launcher >/dev/null 2>&1 || true
  rm -rf "$tmp"
  warn "Falling back to the portable AppImage — it bundles all required libraries."
  install_appimage
}

# ---------- uninstall ----------
uninstall() {
  info "Removing Nokiatis Launcher…"
  rm -f "$WRAPPER" "$BIN_DIR/nokiatis" "$DESKTOP_FILE" "$ICON_FILE"
  rm -rf "$INSTALL_DIR"
  ok "Removed AppImage install, terminal command and menu entry."

  if need_cmd dpkg && dpkg -s nokiatis-launcher >/dev/null 2>&1; then
    info "Removing the .deb package…"
    run_as_root apt-get remove -y nokiatis-launcher || warn "Could not remove the .deb package — run: sudo apt-get remove nokiatis-launcher"
  elif need_cmd rpm && rpm -q nokiatis-launcher >/dev/null 2>&1; then
    info "Removing the .rpm package…"
    run_as_root rpm -e nokiatis-launcher || warn "Could not remove the .rpm package — run: sudo rpm -e nokiatis-launcher"
  fi
  ok "Uninstall complete."
}

# ---------- help ----------
usage() {
  cat <<'HELP'
Nokiatis Launcher — Linux installer

Usage: install.sh [OPTIONS]

  (no option)  auto-detect your distro and install the best build
  --appimage   force the portable AppImage install (user-level, no sudo)
  --deb        force the .deb package (Debian/Ubuntu family, needs sudo)
  --rpm        force the .rpm package (Fedora/openSUSE family, needs sudo)
  --uninstall  remove everything this script installed
  --help       show this help

One-command install:
  curl -fsSL https://raw.githubusercontent.com/itzraynx/nokiatis-luancher-undates/main/install.sh | bash
HELP
}

# ============================================================
#  main
# ============================================================
MODE="auto"
for arg in "$@"; do
  case "$arg" in
    --appimage) MODE="appimage" ;;
    --deb)      MODE="deb" ;;
    --rpm)      MODE="rpm" ;;
    --uninstall) uninstall; exit 0 ;;
    --help|-h)  usage; exit 0 ;;
    *) die "Unknown option: $arg (try --help)" ;;
  esac
done

echo
printf "${C_B}===========================================${C_0}\n"
printf "${C_B}   Nokiatis Launcher — Linux Installer${C_0}\n"
printf "${C_B}===========================================${C_0}\n"
echo

detect_arch
detect_distro
case "$OS_ID" in
  cachyos) ok "CachyOS detected — installing the ready-to-run build (nothing is compiled)." ;;
  *)       info "Detected: $OS_ID (family: $DISTRO_FAMILY, arch: $ARCH)" ;;
esac

if [ "$MODE" = "auto" ]; then
  case "$DISTRO_FAMILY" in
    debian) MODE="deb" ;;
    fedora|suse) MODE="rpm" ;;
    *) MODE="appimage" ;;
  esac
fi

# Native packages need root/sudo — otherwise fall back to the user-level AppImage.
if [ "$MODE" != "appimage" ] && ! can_root; then
  warn "No sudo available — falling back to the user-level AppImage install."
  MODE="appimage"
fi

load_manifest

case "$MODE" in
  appimage) install_appimage ;;
  deb)      install_deb ;;
  rpm)      install_rpm ;;
esac
