#!/bin/sh
# Nokiatis Launcher — Flatpak wrapper for the official AppImage.
#
# /app/extra is read-only inside the sandbox and FUSE is not available there,
# so unpack the AppImage once into the app's own data dir and run the extracted
# copy. Re-extracts automatically when the bundled AppImage changes (updates).
set -e

APPIMAGE="/app/extra/nokiatis-launcher.AppImage"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/nokiatis-launcher"
EXTRACTED="$DATA_DIR/squashfs-root"
STAMP="$DATA_DIR/.appimage-stamp"

ident="$(stat -c '%s_%Y' "$APPIMAGE" 2>/dev/null || echo 0)"
if [ ! -x "$EXTRACTED/AppRun" ] || [ "$(cat "$STAMP" 2>/dev/null)" != "$ident" ]; then
  rm -rf "$EXTRACTED"
  mkdir -p "$DATA_DIR"
  ( cd "$DATA_DIR" && "$APPIMAGE" --appimage-extract >/dev/null 2>&1 )
  printf '%s' "$ident" > "$STAMP"
fi

exec "$EXTRACTED/AppRun" "$@"
