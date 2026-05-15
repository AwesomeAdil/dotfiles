#!/usr/bin/env bash

# Fires on power_source_change and system_woke events only.
source "$CONFIG_DIR/colors.sh"

BATT=$(pmset -g batt)
PCT=$(echo "$BATT" | grep -Eo '[0-9]+%' | head -1 | tr -d '%')
[ -z "$PCT" ] && exit 0

CHARGING=0
echo "$BATT" | grep -q "AC Power" && CHARGING=1

if [ "$CHARGING" = "1" ]; then
  ICON=""   # nf-md-power_plug
  COLOR=$YELLOW
elif [ "$PCT" -ge 90 ]; then
  ICON=""   # nf-md-battery
  COLOR=$GREEN
elif [ "$PCT" -ge 60 ]; then
  ICON=""
  COLOR=$GREEN
elif [ "$PCT" -ge 40 ]; then
  ICON=""
  COLOR=$PEACH
elif [ "$PCT" -ge 20 ]; then
  ICON=""
  COLOR=$PEACH
else
  ICON=""
  COLOR=$RED
fi

sketchybar --set "$NAME" \
                 icon="$ICON" \
                 icon.color=$COLOR \
                 label="${PCT}%"
