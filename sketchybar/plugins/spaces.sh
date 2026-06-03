#!/usr/bin/env bash

# Runs once per event (aerospace_workspace_change or front_app_switched).
# Iterates workspaces 1..9 and paints each space.N with its app glyphs,
# highlights the focused one, hides empties.
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/plugins/icon_map.sh"

focused=$(aerospace list-workspaces --focused 2>/dev/null)

for sid in 1 2 3 4 5 6 7 8 9; do
  apps=$(aerospace list-windows --workspace "$sid" 2>/dev/null |
         awk -F '|' '{gsub(/^ *| *$/, "", $2); if (!seen[$2]++) print $2}')

  icon_strip=""
  if [ -n "$apps" ]; then
    while IFS= read -r app; do
      __icon_map "$app"
      icon_strip+=" $icon_result"
    done <<< "$apps"
    unset seen 2>/dev/null
  fi

  if [ "$sid" = "$focused" ]; then
    sketchybar --set "space.$sid" \
                     drawing=on \
                     label="$icon_strip" \
                     background.color=$ACTIVE_SPACE_BG \
                     icon.color=$ACTIVE_SPACE_FG \
                     label.color=$ACTIVE_SPACE_FG
  elif [ -n "$apps" ]; then
    sketchybar --set "space.$sid" \
                     drawing=on \
                     label="$icon_strip" \
                     background.color=$INACTIVE_SPACE_BG \
                     icon.color=$INACTIVE_SPACE_FG \
                     label.color=$INACTIVE_SPACE_FG
  else
    sketchybar --set "space.$sid" drawing=off
  fi
done

# --- workspace title ----------------------------------------------------------
NAMES_FILE="$CONFIG_DIR/workspace_names"
title=$(grep "^${focused}|" "$NAMES_FILE" 2>/dev/null | head -1)
title="${title#*|}"
[ -n "$title" ] || title="Workspace $focused"
sketchybar --set workspace_title label="$title"
