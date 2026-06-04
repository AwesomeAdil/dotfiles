#!/usr/bin/env bash
# claude_dots.sh — ring the workspace pill of any AeroSpace workspace whose
# Claude Code session needs you. Run by sketchybar on the claude_alert event
# (and on workspace change, to re-assert). Folds ~/.local/state/claude/alert/*
# into a per-workspace status (block beats done) and recolors each space.N
# pill's border: red=blocked, green=turn-done, transparent=clear. A border
# draws on top of the pill and reserves no layout width, so spacing never moves.
source "$CONFIG_DIR/colors.sh" 2>/dev/null || true
STATE="${CLAUDE_ALERT_STATE:-$HOME/.local/state/claude}"
SKETCHYBAR="${SKETCHYBAR:-sketchybar}"
ALERT_DIR="$STATE/alert"
RED="${RED:-0xffed8796}"
GREEN="${GREEN:-0xffa6da95}"
CLEAR="0x00000000"

# Plain indexed array (keys are the digits 1-9) — works under macOS's stock
# bash 3.2, which lacks the `declare -A` associative arrays the other plugins
# also avoid.
dot=()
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
    block) "$SKETCHYBAR" --set space.$sid background.border_color=$RED ;;
    done)  "$SKETCHYBAR" --set space.$sid background.border_color=$GREEN ;;
    *)     "$SKETCHYBAR" --set space.$sid background.border_color=$CLEAR ;;
  esac
done
