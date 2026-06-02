#!/usr/bin/env bash
# App-switcher engine for the bottom dock (the `bottom_bar` sketchybar instance).
# Driven by the aerospace `dock` mode bindings (see aerospace/aerospace.toml).
#
#   switch.sh open      show dock, highlight first app, enter `dock` mode
#   switch.sh next      move highlight to next app (wraps)
#   switch.sh prev      move highlight to previous app (wraps)
#   switch.sh select    launch highlighted app, hide dock, return to `main`
#   switch.sh cancel    hide dock, return to `main`, launch nothing
#
# No `set -e`: we must always restore aerospace `main` mode even if a single
# `--set` call hiccups, otherwise the user could get stuck in `dock` mode.

BB="$HOME/.local/bin/bottom_bar"
AS="/opt/homebrew/bin/aerospace"
STATE="${TMPDIR:-/tmp}/bottom_bar_switch_index"

source "$HOME/.config/bottom_bar/apps.sh"     # DOCK_APPS=(...)
source "$HOME/.config/sketchybar/colors.sh"   # $MAUVE, $SURFACE2, ...

N=${#DOCK_APPS[@]}

read_idx() {
  local i; i=$(cat "$STATE" 2>/dev/null || echo 0)
  [[ "$i" =~ ^[0-9]+$ ]] || i=0
  echo "$i"
}
write_idx() { echo "$1" > "$STATE"; }

clear_highlight() {
  local app
  for app in "${DOCK_APPS[@]}"; do
    "$BB" --set "dock.$app" background.drawing=off 2>/dev/null
  done
}

highlight() {
  local sel="$1" i
  for i in "${!DOCK_APPS[@]}"; do
    if [ "$i" -eq "$sel" ]; then
      "$BB" --set "dock.${DOCK_APPS[$i]}" \
            background.drawing=on \
            background.color="$SURFACE2" \
            background.border_color="$MAUVE" \
            background.border_width=2 \
            background.corner_radius=14 \
            background.height=44 2>/dev/null
    else
      "$BB" --set "dock.${DOCK_APPS[$i]}" background.drawing=off 2>/dev/null
    fi
  done
}

case "${1:-}" in
  open)
    write_idx 0
    "$BB" --bar hidden=off 2>/dev/null
    highlight 0
    "$AS" mode dock
    ;;
  next)
    idx=$(( ( $(read_idx) + 1 ) % N )); write_idx "$idx"; highlight "$idx" ;;
  prev)
    idx=$(( ( $(read_idx) - 1 + N ) % N )); write_idx "$idx"; highlight "$idx" ;;
  select)
    idx=$(read_idx)
    /usr/bin/open -a "${DOCK_APPS[$idx]}"
    clear_highlight
    "$BB" --bar hidden=on 2>/dev/null
    "$AS" mode main
    ;;
  cancel)
    clear_highlight
    "$BB" --bar hidden=on 2>/dev/null
    "$AS" mode main
    ;;
  *)
    echo "usage: switch.sh {open|next|prev|select|cancel}" >&2; exit 1 ;;
esac
