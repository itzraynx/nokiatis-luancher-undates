#!/bin/sh
# Nokiatis Launcher — Flatpak wrapper for the official AppImage.
#
# Writes a log (launcher.log) and works around known silent-startup failures:
#   - NVIDIA + WebKitGTK: the DMABUF renderer can freeze the window at
#     startup — WEBKIT_DISABLE_DMABUF_RENDERER=1 is set on NVIDIA systems
#   - FUSE is unavailable in the sandbox: the AppImage is extracted once and
#     the extracted copy is run directly (fast startup on every run)
set -e

APPIMAGE="/app/extra/nokiatis-launcher.AppImage"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/nokiatis-launcher"
EXTRACTED="$DATA_DIR/squashfs-root"
STAMP="$DATA_DIR/.appimage-stamp"
LOG="$DATA_DIR/launcher.log"

# WebKitGTK can freeze at startup on NVIDIA drivers (DMABUF renderer).
if [ -e /proc/driver/nvidia/version ] || command -v nvidia-smi >/dev/null 2>&1 || lsmod 2>/dev/null | grep -q '^nvidia'; then
  export WEBKIT_DISABLE_DMABUF_RENDERER=1
fi

echo "=== started $(date) | nvidia-dmabuf-fix=${WEBKIT_DISABLE_DMABUF_RENDERER:-off} ===" >> "$LOG"

ident="$(stat -c '%s_%Y' "$APPIMAGE" 2>/dev/null || echo 0)"
if [ ! -x "$EXTRACTED/AppRun" ] || [ "$(cat "$STAMP" 2>/dev/null)" != "$ident" ]; then
  echo "extracting AppImage (one-time)…" >> "$LOG"
  rm -rf "$EXTRACTED"
  mkdir -p "$DATA_DIR"
  ( cd "$DATA_DIR" && "$APPIMAGE" --appimage-extract >/dev/null 2>>"$LOG" )
  printf '%s' "$ident" > "$STAMP"
fi

if [ -t 1 ]; then
  exec "$EXTRACTED/AppRun" "$@"
else
  exec "$EXTRACTED/AppRun" "$@" >> "$LOG" 2>&1
fi
