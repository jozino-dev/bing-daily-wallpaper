#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
DAILY="$ROOT/daily"
LOG="$ROOT/wallpaper.log"
MARKET="sk-SK"
mkdir -p "$DAILY"
log() { printf '%s - %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$LOG"; }
VERSION="$(head -n 1 "$ROOT/VERSION" 2>/dev/null | tr -d '\r \t' || true)"
log "Starting Bing wallpaper update (v${VERSION:-unknown})"
API="https://www.bing.com/HPImageArchive.aspx?format=js&idx=0&n=1&mkt=$MARKET"
# Right after wake the network is often not ready yet (DNS fails).
# Retry every 10 s for up to 2 minutes before giving up.
ATTEMPTS=12
for ((TRY = 1; TRY <= ATTEMPTS; TRY++)); do
  if JSON="$(curl -fsSL --connect-timeout 15 --max-time 35 "$API" 2>/dev/null)"; then break; fi
  if (( TRY == ATTEMPTS )); then log "ERROR: Bing API unavailable after $ATTEMPTS attempts"; exit 1; fi
  if (( TRY == 1 )); then log 'Bing API unavailable (network not ready?), retrying for up to 2 minutes'; fi
  sleep 10
done
if (( TRY > 1 )); then log "Bing API reachable (attempt $TRY)"; fi
# Parse JSON with JavaScript for Automation (built into macOS 10.10+).
# No Swift, Python or Command Line Developer Tools required.
JXA='function run(argv) {
  var i = JSON.parse(argv[0]).images[0];
  if (typeof i.startdate !== "string" || typeof i.urlbase !== "string") { throw new Error("missing startdate/urlbase"); }
  return i.startdate + "\n" + i.urlbase;
}'
if ! DATA="$(/usr/bin/osascript -l JavaScript -e "$JXA" "$JSON" 2>>"$LOG")"; then log 'ERROR: Invalid Bing API response'; exit 1; fi
DATE="$(printf '%s\n' "$DATA" | sed -n '1p')"
BASE="$(printf '%s\n' "$DATA" | sed -n '2p')"
ID="$(printf '%s' "$BASE" | sed -E 's/.*[?&]id=([^&]+).*/\1/' | sed -E 's/[^A-Za-z0-9._-]/_/g')"
[[ "$ID" != "$BASE" && -n "$DATE" ]] || { log 'ERROR: Missing image ID'; exit 1; }
IMAGE=''
for RES in UHD 1920x1080; do
  if [[ "$RES" == UHD ]]; then SUFFIX=UHD; MINW=3840; MINH=2160; else SUFFIX=FHD; MINW=1920; MINH=1080; fi
  TARGET="$DAILY/${DATE}_${ID}_${SUFFIX}.jpg"
  if [[ ! -f "$TARGET" ]]; then
    TMP="$(mktemp "$DAILY/.bing.XXXXXX")"
    if curl -fsSL --connect-timeout 15 --max-time 70 "https://www.bing.com${BASE}_${RES}.jpg" -o "$TMP"; then
      WIDTH="$(sips -g pixelWidth "$TMP" 2>/dev/null | awk '/pixelWidth/{print $2}')"
      HEIGHT="$(sips -g pixelHeight "$TMP" 2>/dev/null | awk '/pixelHeight/{print $2}')"
      if [[ "$WIDTH" =~ ^[0-9]+$ && "$HEIGHT" =~ ^[0-9]+$ ]] && (( WIDTH >= MINW && HEIGHT >= MINH )); then mv "$TMP" "$TARGET"; log "Downloaded $SUFFIX: $TARGET"; fi
    fi
    rm -f "$TMP"
  fi
  if [[ -f "$TARGET" ]]; then IMAGE="$TARGET"; log "Using $SUFFIX: $IMAGE"; break; fi
done
[[ -n "$IMAGE" ]] || { log 'ERROR: No valid image downloaded'; exit 1; }
if /usr/bin/osascript - "$IMAGE" <<'APPLESCRIPT'
on run argv
  set imageFile to POSIX file (item 1 of argv)
  tell application "System Events"
    repeat with d in desktops
      set picture of d to imageFile
    end repeat
  end tell
end run
APPLESCRIPT
then log "Desktop wallpaper applied: $IMAGE"; else log 'ERROR: Could not set wallpaper (check Automation permission)'; exit 1; fi
log 'Bing wallpaper update finished'
