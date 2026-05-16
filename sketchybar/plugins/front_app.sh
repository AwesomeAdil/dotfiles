#!/usr/bin/env bash

# Renders the active app as a sketchybar-app-font glyph + name label.
# Fires only on front_app_switched (built-in event), so no polling.
source "$CONFIG_DIR/plugins/icon_map.sh"

if [ "$SENDER" = "front_app_switched" ]; then
  __icon_map "$INFO"
  sketchybar --set "$NAME" icon="$icon_result" label="$INFO"
fi
