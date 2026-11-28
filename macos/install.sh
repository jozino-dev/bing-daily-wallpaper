#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/Library/Application Support/BingWallpaper"
AGENTS="$HOME/Library/LaunchAgents"
LABEL="local.bing.dailywallpaper"
mkdir -p "$DEST" "$AGENTS"
cp "$HERE/Set-BingWallpaper.sh" "$DEST/Set-BingWallpaper.sh"
chmod +x "$DEST/Set-BingWallpaper.sh"
PLIST="$AGENTS/$LABEL.plist"
cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>$LABEL</string>
<key>ProgramArguments</key><array><string>/bin/bash</string><string>$DEST/Set-BingWallpaper.sh</string></array>
<key>RunAtLoad</key><true/>
<key>StartInterval</key><integer>86400</integer>
<key>StandardOutPath</key><string>$DEST/launchd.out.log</string>
<key>StandardErrorPath</key><string>$DEST/launchd.err.log</string>
</dict></plist>
PLIST
launchctl bootout "gui/$(id -u)" "$PLIST" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"
launchctl kickstart -k "gui/$(id -u)/$LABEL"
printf 'Installed: %s\nLogs: %s/wallpaper.log\n' "$PLIST" "$DEST"
