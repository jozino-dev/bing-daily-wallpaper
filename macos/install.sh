#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/Library/Application Support/BingWallpaper"
AGENTS="$HOME/Library/LaunchAgents"
LABEL="local.bing.dailywallpaper"
CHECK_LABEL="local.bing.dailywallpaper.catchup"
# Daily run time (local time). The hourly catch-up check is active only after it.
RUN_HOUR=9
RUN_MINUTE=5
AFTER="$(printf '%02d:%02d' "$RUN_HOUR" "$RUN_MINUTE")"
# Files from older versions that are no longer used (removed on upgrade)
OBSOLETE=()
# Version of this package (VERSION in the repository root) and of the installed copy
VERSION_FILE="$(dirname "$HERE")/VERSION"
[[ -f "$VERSION_FILE" ]] || { printf 'Missing file: %s (run install.sh from the extracted ZIP)\n' "$VERSION_FILE" >&2; exit 1; }
NEW_VERSION="$(head -n 1 "$VERSION_FILE" | tr -d '\r \t')"
OLD_VERSION=''
if [[ -f "$DEST/VERSION" ]]; then OLD_VERSION="$(head -n 1 "$DEST/VERSION" | tr -d '\r \t')"
elif [[ -f "$DEST/Set-BingWallpaper.sh" ]]; then OLD_VERSION='1.3.1 or older'; fi
mkdir -p "$DEST" "$AGENTS"
if [[ "$OLD_VERSION" == "$NEW_VERSION" ]]; then
  printf 'Reinstalling Bing Daily Wallpaper %s for %s\n' "$NEW_VERSION" "$(id -un)"
elif [[ -n "$OLD_VERSION" ]]; then
  printf 'Upgrading Bing Daily Wallpaper from %s to %s for %s\n' "$OLD_VERSION" "$NEW_VERSION" "$(id -un)"
else
  printf 'Installing Bing Daily Wallpaper %s for %s\n' "$NEW_VERSION" "$(id -un)"
fi
for FILE in "${OBSOLETE[@]+"${OBSOLETE[@]}"}"; do
  if [[ -e "$DEST/$FILE" ]]; then rm -f "$DEST/$FILE"; printf 'Removed obsolete file: %s\n' "$FILE"; fi
done
for FILE in Set-BingWallpaper.sh uninstall.sh; do
  [[ -f "$HERE/$FILE" ]] || { printf 'Missing file: %s (run install.sh from the macos folder)\n' "$HERE/$FILE" >&2; exit 1; }
  cp "$HERE/$FILE" "$DEST/$FILE"
  chmod +x "$DEST/$FILE"
done
cp "$VERSION_FILE" "$DEST/VERSION"
printf 'Scripts copied to %s\n' "$DEST"
PLIST="$AGENTS/$LABEL.plist"
cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>$LABEL</string>
<key>ProgramArguments</key><array><string>/bin/bash</string><string>$DEST/Set-BingWallpaper.sh</string><string>--after</string><string>$AFTER</string></array>
<key>RunAtLoad</key><true/>
<key>StartCalendarInterval</key><dict><key>Hour</key><integer>$RUN_HOUR</integer><key>Minute</key><integer>$RUN_MINUTE</integer></dict>
<key>StandardOutPath</key><string>$DEST/launchd.out.log</string>
<key>StandardErrorPath</key><string>$DEST/launchd.err.log</string>
</dict></plist>
PLIST
# Hourly catch-up check: sets today's wallpaper if the daily run failed (e.g. no network).
CHECK_PLIST="$AGENTS/$CHECK_LABEL.plist"
cat > "$CHECK_PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>$CHECK_LABEL</string>
<key>ProgramArguments</key><array><string>/bin/bash</string><string>$DEST/Set-BingWallpaper.sh</string><string>--catch-up</string><string>--after</string><string>$AFTER</string></array>
<key>StartInterval</key><integer>3600</integer>
<key>StandardOutPath</key><string>$DEST/launchd.out.log</string>
<key>StandardErrorPath</key><string>$DEST/launchd.err.log</string>
</dict></plist>
PLIST
for P in "$PLIST" "$CHECK_PLIST"; do
  launchctl bootout "gui/$(id -u)" "$P" 2>/dev/null || true
  launchctl bootstrap "gui/$(id -u)" "$P"
done
launchctl kickstart -k "gui/$(id -u)/$LABEL"
printf 'LaunchAgents created: %s (daily at %s and at login), %s (hourly catch-up)\n' "$LABEL" "$AFTER" "$CHECK_LABEL"
printf 'Wallpaper update started. Log: %s/wallpaper.log\n' "$DEST"
printf '\nDone. Installed version: %s\n' "$NEW_VERSION"
printf 'You can delete the downloaded folder.\n'
printf 'To uninstall the application later, run this command in Terminal:\n'
printf '  bash "%s/uninstall.sh"\n' "$DEST"
