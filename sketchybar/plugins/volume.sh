#!/usr/bin/env bash
source "$CONFIG_DIR/colors.sh"

# When output is a Multi-Output/aggregate device (e.g. cava visualizer mode),
# macOS can't report or set the volume — `osascript` returns "missing value".
# In that case show a dimmed, dashed icon instead of garbage, and ignore clicks.
is_num() { case "$1" in ''|*[!0-9]*) return 1;; *) return 0;; esac; }
unavailable() { sketchybar --set "$NAME" icon="󰖁" icon.color="$OVERLAY1" label="—"; exit 0; }

vol=$(osascript -e 'output volume of (get volume settings)' 2>/dev/null)
is_num "$vol" || unavailable

# Interactivity: click toggles mute, scroll adjusts volume by 5.
if [ "$SENDER" = "mouse.clicked" ]; then
  muted=$(osascript -e 'output muted of (get volume settings)')
  if [ "$muted" = "true" ]; then
    osascript -e 'set volume without output muted'
  else
    osascript -e 'set volume with output muted'
  fi
elif [ "$SENDER" = "mouse.scrolled" ]; then
  case "$SCROLL_DELTA" in
    -*) new=$((vol - 5)) ;;
    *)  new=$((vol + 5)) ;;
  esac
  ((new < 0)) && new=0
  ((new > 100)) && new=100
  osascript -e "set volume output volume $new"
fi

vol=$(osascript -e 'output volume of (get volume settings)' 2>/dev/null)
is_num "$vol" || unavailable
muted=$(osascript -e 'output muted of (get volume settings)')

if [ "$muted" = "true" ] || [ "$vol" -eq 0 ]; then
  ICON="󰖁"   # muted
elif [ "$vol" -lt 34 ]; then
  ICON="󰕿"
elif [ "$vol" -lt 67 ]; then
  ICON="󰖀"
else
  ICON="󰕾"
fi

sketchybar --set "$NAME" icon="$ICON" icon.color="$VOLUME_COLOR" label="${vol}%"
