#!/bin/bash
# Bing Daily Wallpaper - macOS uninstaller
# Usage: bash uninstall.sh [--remove-images]
set -euo pipefail
DEST="$HOME/Library/Application Support/BingWallpaper"
LABEL="local.bing.dailywallpaper"
for L in "$LABEL" "$LABEL.catchup"; do
  launchctl bootout "gui/$(id -u)/$L" 2>/dev/null || true
  rm -f "$HOME/Library/LaunchAgents/$L.plist"
  printf 'LaunchAgent removed: %s\n' "$L"
done

if [[ -d "$DEST" ]]; then
  if [[ "${1:-}" == "--remove-images" ]]; then
    rm -rf "$DEST"
    printf 'Removed: %s\n' "$DEST"
  else
    # Safe even when this script runs from $DEST: bash keeps the open file
    rm -f "$DEST/Set-BingWallpaper.sh" "$DEST/uninstall.sh" "$DEST/VERSION" "$DEST/last-update" "$DEST"/*.log
    rmdir "$DEST/.running" 2>/dev/null || true
    printf 'Scripts and logs removed. Images kept in: %s/daily\n' "$DEST"
  fi
fi
printf 'Done. The current wallpaper stays as it is.\n'
