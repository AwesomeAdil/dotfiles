#!/usr/bin/env bash
set -euo pipefail

DOTFILES="$HOME/dotfiles"
BACKUP="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"

link() {
  local src="$1" dst="$2"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    echo "✓ already linked: $dst"
    return
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    mkdir -p "$BACKUP"
    mv "$dst" "$BACKUP/"
    echo "→ backed up: $dst → $BACKUP/"
  fi
  mkdir -p "$(dirname "$dst")"
  ln -s "$src" "$dst"
  echo "✓ linked: $dst → $src"
}

# Symlinks
link "$DOTFILES/ghostty/config"         "$HOME/.config/ghostty/config"
link "$DOTFILES/zsh/.zshrc"             "$HOME/.zshrc"
link "$DOTFILES/starship/starship.toml" "$HOME/.config/starship.toml"
link "$DOTFILES/git/.gitconfig"         "$HOME/.gitconfig"
link "$DOTFILES/sketchybar"             "$HOME/.config/sketchybar"
link "$DOTFILES/bottom_bar"             "$HOME/.config/bottom_bar"
link "$DOTFILES/aerospace/aerospace.toml" "$HOME/.config/aerospace/aerospace.toml"
link "$DOTFILES/borders"                "$HOME/.config/borders"
link "$DOTFILES/cava/config"            "$HOME/.config/cava/config"

# Bottom dock — a SECOND sketchybar instance named "bottom_bar". sketchybar
# derives its config dir from the binary name, so we symlink a renamed binary
# (~/.local/bin/bottom_bar) and start it at login via a LaunchAgent.
# Config: bottom_bar/sketchybarrc; switcher engine: bottom_bar/switch.sh.
chmod +x "$DOTFILES/bottom_bar/switch.sh" "$DOTFILES/bottom_bar/sketchybarrc"
link "/opt/homebrew/bin/sketchybar"                  "$HOME/.local/bin/bottom_bar"
link "$DOTFILES/bottom_bar/local.bottom_bar.plist"   "$HOME/Library/LaunchAgents/local.bottom_bar.plist"
launchctl bootout   "gui/$(id -u)/local.bottom_bar" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/local.bottom_bar.plist" 2>/dev/null || true

# Palette picker — system-wide Catppuccin swap (alt-t overlay + swap-palette skill).
chmod +x "$DOTFILES/bin/swap-palette" "$DOTFILES/bin/palette-picker" "$DOTFILES/bin/rename-workspace"
link "$DOTFILES/bin/swap-palette"      "$HOME/.local/bin/swap-palette"
link "$DOTFILES/bin/palette-picker"    "$HOME/.local/bin/palette-picker"
link "$DOTFILES/bin/rename-workspace"  "$HOME/.local/bin/rename-workspace"

# Wallpaper picker (⌥W) + transparency nudge keys (⌥[ / ⌥]). Engines are bash;
# the picker overlay is a SwiftUI binary compiled from bin/wallpaper-picker.swift.
chmod +x "$DOTFILES/bin/set-wallpaper" "$DOTFILES/bin/set-opacity" "$DOTFILES/bin/wallpaper-picker"
link "$DOTFILES/bin/set-wallpaper"    "$HOME/.local/bin/set-wallpaper"
link "$DOTFILES/bin/set-opacity"      "$HOME/.local/bin/set-opacity"
link "$DOTFILES/bin/wallpaper-picker" "$HOME/.local/bin/wallpaper-picker"
if command -v swiftc >/dev/null 2>&1; then
  swiftc -O "$DOTFILES/bin/wallpaper-picker.swift" -o "$HOME/.local/bin/wallpaper-picker-bin" \
    && echo "✓ compiled wallpaper-picker-bin" \
    || echo "⚠ wallpaper-picker compile failed (picker disabled)"
else
  echo "⚠ swiftc not found — skipping wallpaper picker overlay"
fi
# Dedicated per-palette wallpaper folders (images live OUTSIDE the repo).
WALLPAPER_DIR="${WALLPAPER_DIR:-$HOME/Pictures/Wallpapers}"
for slug in latte frappe macchiato mocha tokyo-night gruvbox rose-pine nord; do
  mkdir -p "$WALLPAPER_DIR/$slug"
done
echo "✓ wallpaper folders ready under $WALLPAPER_DIR"

# Workspace overview (⌥↑) — themed SwiftUI 3x3 grid of all 9 AeroSpace
# workspaces painted with real app icons (bin/workspace-overview.swift), plus a
# reversible toggle that disables native Mission Control / App Exposé (the
# unorganized "all windows" pile) that this overview replaces.
chmod +x "$DOTFILES/bin/workspace-overview" "$DOTFILES/bin/native-mission-control" "$DOTFILES/bin/capture-workspace"
link "$DOTFILES/bin/workspace-overview"     "$HOME/.local/bin/workspace-overview"
link "$DOTFILES/bin/native-mission-control" "$HOME/.local/bin/native-mission-control"
link "$DOTFILES/bin/capture-workspace"      "$HOME/.local/bin/capture-workspace"
if command -v swiftc >/dev/null 2>&1; then
  swiftc -O "$DOTFILES/bin/workspace-overview.swift" -o "$HOME/.local/bin/workspace-overview-bin" \
    && echo "✓ compiled workspace-overview-bin" \
    || echo "⚠ workspace-overview compile failed (overview disabled)"
else
  echo "⚠ swiftc not found — skipping workspace overview overlay"
fi
# Disable the native pile once (reversible: native-mission-control --on). Skip
# the Dock restart on re-runs where it's already off.
if [ "$(defaults read com.apple.AppleMultitouchTrackpad TrackpadThreeFingerVertSwipeGesture 2>/dev/null)" = "0" ]; then
  echo "✓ native Mission Control already disabled"
else
  "$DOTFILES/bin/native-mission-control" --off || true
fi

# Doc overlay — a floating themed reader for the specs/plans/explainers Claude
# writes (bin/doc-overlay <file>; alt-g reopens the last one). Engine is bash;
# the overlay is a WebKit binary compiled from bin/doc-overlay.swift, rendering
# markdown from the vendored bin/doc-overlay-web/ assets.
chmod +x "$DOTFILES/bin/doc-overlay"
link "$DOTFILES/bin/doc-overlay" "$HOME/.local/bin/doc-overlay"
if command -v swiftc >/dev/null 2>&1; then
  swiftc -O "$DOTFILES/bin/doc-overlay.swift" -o "$HOME/.local/bin/doc-overlay-bin" \
    && echo "✓ compiled doc-overlay-bin" \
    || echo "⚠ doc-overlay compile failed (reader disabled)"
else
  echo "⚠ swiftc not found — skipping doc-overlay reader"
fi

# Note overlay — a themed notes surface for the Obsidian vault (alt-n): a
# home list of recent notes + new-note capture (folder-routed) + edit-in-place.
# Engine is bash; the overlay is a WebKit binary compiled from
# bin/note-overlay.swift, with UI from bin/note-overlay-web/.
chmod +x "$DOTFILES/bin/note-overlay"
link "$DOTFILES/bin/note-overlay" "$HOME/.local/bin/note-overlay"
if command -v swiftc >/dev/null 2>&1; then
  swiftc -O "$DOTFILES/bin/note-overlay.swift" -o "$HOME/.local/bin/note-overlay-bin" \
    && echo "✓ compiled note-overlay-bin" \
    || echo "⚠ note-overlay compile failed (notes overlay disabled)"
else
  echo "⚠ swiftc not found — skipping note-overlay surface"
fi

# Claude workspace alerts — a red/green ring on the sketchybar pill of any
# workspace whose Claude Code session is blocked / parked (bin/claude-workspace-alert,
# fired by Claude Code hooks), plus a sound toggle (bin/claude-alert-sound).
chmod +x "$DOTFILES/bin/claude-workspace-alert" "$DOTFILES/bin/claude-alert-sound"
link "$DOTFILES/bin/claude-workspace-alert" "$HOME/.local/bin/claude-workspace-alert"
link "$DOTFILES/bin/claude-alert-sound"     "$HOME/.local/bin/claude-alert-sound"

# Wi-Fi SSID helper — compiled CoreLocation/CoreWLAN bundle + LaunchAgent. macOS
# gates the SSID behind Location permission and only unredacts it for a launchd/
# LaunchServices-owned process, so wifi.sh reads ~/.cache/wifi-ssid (refreshed by
# the agent). First run prompts once for Location access — click Allow. If it ever
# breaks on a future macOS, wifi.sh falls back to an icon and you can delete
# ~/.local/share/WifiSSID.app. See bin/build-wifi-ssid.
chmod +x "$DOTFILES/bin/build-wifi-ssid"
"$DOTFILES/bin/build-wifi-ssid" || echo "  (wifi-ssid helper build failed — wifi falls back to icon-only)"

# cava visualizer toggle + bridge (alt-shift-v). Routes audio through the
# Multi-Output device so cava reads system sound; see cava/config-bar.
chmod +x "$DOTFILES/bin/cava-sketchybar" "$DOTFILES/bin/cava-toggle"
link "$DOTFILES/bin/cava-sketchybar" "$HOME/.local/bin/cava-sketchybar"
link "$DOTFILES/bin/cava-toggle"     "$HOME/.local/bin/cava-toggle"

# Bootstrap empty secrets file if missing
SECRETS="$HOME/.config/zsh/secrets.zsh"
if [ ! -f "$SECRETS" ]; then
  mkdir -p "$(dirname "$SECRETS")"
  cp "$DOTFILES/zsh/secrets.zsh.example" "$SECRETS"
  chmod 600 "$SECRETS"
  echo "→ created empty $SECRETS (edit it with real values)"
fi

echo ""
echo "✓ done. Open Ghostty to see the new setup."
[ -d "$BACKUP" ] && echo "  Backups: $BACKUP"
