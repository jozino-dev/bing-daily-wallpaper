#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/Library/Application Support/BingWallpaper"
AGENTS="$HOME/Library/LaunchAgents"
LABEL="local.bing.dailywallpaper"
mkdir -p "$DEST" "$AGENTS"
printf 'Installing Bing Daily Wallpaper for %s\n' "$(id -un)"
for FILE in Set-BingWallpaper.sh uninstall.sh; do
  [[ -f "$HERE/$FILE" ]] || { printf 'Missing file: %s (run install.sh from the macos folder)\n' "$HERE/$FILE" >&2; exit 1; }
  cp "$HERE/$FILE" "$DEST/$FILE"
  chmod +x "$DEST/$FILE"
done
printf 'Scripts copied to %s\n' "$DEST"
PLIST="$AGENTS/$LABEL.plist"
cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>$LABEL</string>
<key>ProgramArguments</key><array><string>/bin/bash</string><string>$DEST/Set-BingWallpaper.sh</string></array>
<key>RunAtLoad</key><true/>
<key>StartCalendarInterval</key><dict><key>Hour</key><integer>9</integer><key>Minute</key><integer>5</integer></dict>
<key>StandardOutPath</key><string>$DEST/launchd.out.log</string>
<key>StandardErrorPath</key><string>$DEST/launchd.err.log</string>
</dict></plist>
PLIST
launchctl bootout "gui/$(id -u)" "$PLIST" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"
launchctl kickstart -k "gui/$(id -u)/$LABEL"
printf 'LaunchAgent created: %s\n' "$PLIST"
printf 'Wallpaper update started. Log: %s/wallpaper.log\n' "$DEST"
printf '\nDone. You can delete the downloaded folder.\n'
printf 'To uninstall the application later, run this command in Terminal:\n'
printf '  bash "%s/uninstall.sh"\n' "$DEST"
