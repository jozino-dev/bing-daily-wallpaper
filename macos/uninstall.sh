#!/bin/bash
# Bing Daily Wallpaper - macOS uninstaller
# Usage: bash uninstall.sh [--remove-images]
set -euo pipefail
DEST="$HOME/Library/Application Support/BingWallpaper"
LABEL="local.bing.dailywallpaper"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
rm -f "$PLIST"
printf 'LaunchAgent removed: %s\n' "$LABEL"

if [[ -d "$DEST" ]]; then
  if [[ "${1:-}" == "--remove-images" ]]; then
    rm -rf "$DEST"
    printf 'Removed: %s\n' "$DEST"
  else
    # Safe even when this script runs from $DEST: bash keeps the open file
    rm -f "$DEST/Set-BingWallpaper.sh" "$DEST/uninstall.sh" "$DEST/VERSION" "$DEST"/*.log
    printf 'Scripts and logs removed. Images kept in: %s/daily\n' "$DEST"
  fi
fi
printf 'Done. The current wallpaper stays as it is.\n'
