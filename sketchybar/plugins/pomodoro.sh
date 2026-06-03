#!/usr/bin/env bash

# Pomodoro timer for sketchybar.
# Click the item to start a 25-minute timer; click again to cancel.
# When time runs out the label flips to red and counts up (overrun) so
# you notice you're past due. Click to dismiss.
#
# State is a single file under /tmp containing the unix-epoch end-time.
# When the file is missing → idle.

source "$CONFIG_DIR/colors.sh"

STATE=/tmp/sketchybar_pomodoro
DURATION=$((25 * 60))   # 25 minutes

# --- click handling -----------------------------------------------------------
if [[ "$SENDER" == "mouse.clicked" ]]; then
  if [[ -f "$STATE" ]]; then
    rm -f "$STATE"
  else
    echo $(($(date +%s) + DURATION)) > "$STATE"
  fi
fi

# --- render -------------------------------------------------------------------
if [[ -f "$STATE" ]]; then
  end=$(<"$STATE")
  now=$(date +%s)
  rem=$((end - now))
  if (( rem >= 0 )); then
    mm=$((rem / 60))
    ss=$((rem % 60))
    sketchybar --set pomodoro \
      icon=󱎫 \
      icon.color=$MAUVE \
      label="$(printf '%d:%02d' $mm $ss)" \
      label.color=$TEXT
  else
    over=$((-rem))
    mm=$((over / 60))
    ss=$((over % 60))
    sketchybar --set pomodoro \
      icon=󱎫 \
      icon.color=$RED \
      label="$(printf '+%d:%02d' $mm $ss)" \
      label.color=$RED
  fi
else
  sketchybar --set pomodoro \
    icon=󱎫 \
    icon.color=$SUBTEXT0 \
    label=
fi
# Note: the pill is drawn by the `clock_bracket` in sketchybarrc (pomodoro + clock
# share one pill), so this script no longer sets its own background.
