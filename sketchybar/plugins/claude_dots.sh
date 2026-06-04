#!/usr/bin/env bash
# claude_dots.sh — paint per-workspace Claude alert dots. Run by sketchybar on
# the claude_alert event (and on workspace change, to re-assert). Folds
# ~/.local/state/claude/alert/* into a per-workspace status (block beats done)
# and toggles each space.N.dot item.
source "$CONFIG_DIR/colors.sh" 2>/dev/null || true
STATE="${CLAUDE_ALERT_STATE:-$HOME/.local/state/claude}"
SKETCHYBAR="${SKETCHYBAR:-sketchybar}"
ALERT_DIR="$STATE/alert"
RED="${RED:-0xffed8796}"
GREEN="${GREEN:-0xffa6da95}"

declare -A dot
if [ -d "$ALERT_DIR" ]; then
  for f in "$ALERT_DIR"/*; do
    [ -e "$f" ] || continue
    IFS=$'\t' read -r ws st _ < "$f" || continue
    [[ "$ws" =~ ^[1-9]$ ]] || continue
    if [ "$st" = block ]; then dot[$ws]=block
    elif [ "${dot[$ws]:-}" != block ]; then dot[$ws]=done; fi
  done
fi

for sid in 1 2 3 4 5 6 7 8 9; do
  case "${dot[$sid]:-}" in
    block) "$SKETCHYBAR" --set space.$sid.dot icon.drawing=on icon.color=$RED ;;
    done)  "$SKETCHYBAR" --set space.$sid.dot icon.drawing=on icon.color=$GREEN ;;
    *)     "$SKETCHYBAR" --set space.$sid.dot icon.drawing=off ;;
  esac
done
