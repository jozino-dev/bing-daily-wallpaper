#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
DAILY="$ROOT/daily"
LOG="$ROOT/wallpaper.log"
MARKET="sk-SK"
mkdir -p "$DAILY"
log() { printf '%s - %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$LOG"; }
VERSION="$(head -n 1 "$ROOT/VERSION" 2>/dev/null | tr -d '\r \t' || true)"

# Arguments (set by install.sh in the LaunchAgents):
#   --after HH:MM  daily run time; a success at or after it marks the day as done
#   --catch-up     hourly check: run only after HH:MM and only if today is not done
MODE=main
AFTER=''
while (( $# > 0 )); do
  case "$1" in
    --catch-up) MODE=catch-up ;;
    --after) AFTER="${2:-}"; shift ;;
  esac
  shift
done
DONE_FILE="$ROOT/last-update"
TODAY="$(date +%Y-%m-%d)"
NOW_HHMM="$(date +%H%M)"
AFTER_HHMM="${AFTER/:/}"
PAST_AFTER=false
if [[ "$AFTER_HHMM" =~ ^[0-9]{4}$ ]] && (( 10#$NOW_HHMM >= 10#$AFTER_HHMM )); then PAST_AFTER=true; fi

# Only one run at a time. The catch-up check simply skips when another run is active.
LOCK="$ROOT/.running"
if [[ -n "$(find "$LOCK" -maxdepth 0 -mmin +20 2>/dev/null)" ]]; then rmdir "$LOCK" 2>/dev/null || true; fi   # stale lock
if mkdir "$LOCK" 2>/dev/null; then
  trap 'rmdir "$LOCK" 2>/dev/null || true' EXIT
elif [[ "$MODE" == catch-up ]]; then
  exit 0
fi

if [[ "$MODE" == catch-up ]]; then
  # Silent exit (no log line) when there is nothing to do
  [[ "$PAST_AFTER" == true ]] || exit 0
  [[ "$(cat "$DONE_FILE" 2>/dev/null || true)" != "$TODAY" ]] || exit 0
  log "Catch-up: today's wallpaper not set yet (v${VERSION:-unknown})"
  RETRY_SECONDS=0     # one attempt; the next check comes in about an hour
else
  log "Starting Bing wallpaper update (v${VERSION:-unknown})"
  RETRY_SECONDS=600   # right after wake the network is often not ready yet
fi

API="https://www.bing.com/HPImageArchive.aspx?format=js&idx=0&n=1&mkt=$MARKET"
# Retry every 10 s until RETRY_SECONDS have passed (DNS fails until Wi-Fi is up).
TRY=0
while :; do
  TRY=$((TRY + 1))
  if JSON="$(curl -fsSL --connect-timeout 15 --max-time 35 "$API" 2>/dev/null)"; then break; fi
  if (( SECONDS + 10 > RETRY_SECONDS )); then
    if [[ "$MODE" == catch-up ]]; then log 'Catch-up: Bing API unavailable, next check in about an hour'
    else log "ERROR: Bing API unavailable after $TRY attempts"; fi
    exit 1
  fi
  if (( TRY == 1 )); then log "Bing API unavailable (network not ready?), retrying for up to $((RETRY_SECONDS / 60)) minutes"; fi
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
# Mark the day as done only after the daily time (Bing changes the image in the morning)
if [[ "$PAST_AFTER" == true ]]; then printf '%s\n' "$TODAY" > "$DONE_FILE"; fi
log 'Bing wallpaper update finished'
