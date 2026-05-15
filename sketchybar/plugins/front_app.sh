#!/usr/bin/env bash

# sketchybar passes the focused app name in $INFO when front_app_switched fires.
if [ "$SENDER" = "front_app_switched" ]; then
  sketchybar --set "$NAME" label="$INFO"
fi
