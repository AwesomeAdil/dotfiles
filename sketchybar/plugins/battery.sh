#!/usr/bin/env bash

# Fires on power_source_change, system_woke, and a slow 120s refresh.
source "$CONFIG_DIR/colors.sh"

BATT=$(pmset -g batt)
PCT=$(echo "$BATT" | grep -Eo '[0-9]+%' | head -1 | tr -d '%')
[ -z "$PCT" ] && exit 0

CHARGING=0
echo "$BATT" | grep -q "AC Power" && CHARGING=1

# nf-md battery glyphs (same family as the volume/wifi icons, so they render).
if [ "$CHARGING" = "1" ]; then
  ICON="󰂄"; COLOR=$GREEN          # charging
elif [ "$PCT" -ge 90 ]; then
  ICON="󰂁"; COLOR=$GREEN
elif [ "$PCT" -ge 70 ]; then
  ICON="󰂀"; COLOR=$GREEN
elif [ "$PCT" -ge 50 ]; then
  ICON="󰁾"; COLOR=$PEACH
elif [ "$PCT" -ge 30 ]; then
  ICON="󰁼"; COLOR=$PEACH
elif [ "$PCT" -ge 15 ]; then
  ICON="󰁻"; COLOR=$RED
else
  ICON="󰂃"; COLOR=$RED           # low / alert
fi

sketchybar --set "$NAME" icon="$ICON" icon.color="$COLOR" label="${PCT}%"
