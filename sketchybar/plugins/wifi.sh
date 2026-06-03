#!/usr/bin/env bash
source "$CONFIG_DIR/colors.sh"

# Connection state via the interface IP (fast, reliable). The real SSID *name* is
# written to ~/.cache/wifi-ssid by the WifiSSID LaunchAgent — macOS only unredacts
# it for a launchd/LaunchServices-owned process, never a sketchybar child. If the
# cache is missing/empty (helper not set up, or a future macOS broke it), we fall
# back to a clean connected icon, so the bar always works. See bin/build-wifi-ssid.
power=$(networksetup -getairportpower en0 2>/dev/null | grep -o 'On\|Off' | head -1)
ip=$(ipconfig getifaddr en0 2>/dev/null || true)
ssid=""
[ -r "$HOME/.cache/wifi-ssid" ] && ssid=$(head -1 "$HOME/.cache/wifi-ssid" 2>/dev/null)

if [ "$power" = "Off" ]; then
  ICON="󰖪"; LABEL="off"; COLOR=$OVERLAY1            # radio off
elif [ -n "$ip" ]; then
  ICON="󰖩"; LABEL="$ssid"; COLOR=$WIFI_COLOR        # connected (name if available)
else
  ICON="󰤭"; LABEL="—"; COLOR=$OVERLAY1              # on but not associated
fi

sketchybar --set "$NAME" icon="$ICON" icon.color="$COLOR" label="$LABEL"
