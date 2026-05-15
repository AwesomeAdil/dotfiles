#!/usr/bin/env bash

# Driven by the space_change event sketchybar fires when the active space
# changes (also subscribed to associated_space via NAME=space.N). NAME and
# SELECTED are provided by sketchybar; no shell-out, no polling.
source "$CONFIG_DIR/colors.sh"

if [ "$SELECTED" = "true" ]; then
  sketchybar --set "$NAME" \
                   background.color=$ACTIVE_SPACE_BG \
                   icon.color=$ACTIVE_SPACE_FG
else
  sketchybar --set "$NAME" \
                   background.color=$INACTIVE_SPACE_BG \
                   icon.color=$INACTIVE_SPACE_FG
fi
