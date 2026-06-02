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
chmod +x "$DOTFILES/bin/swap-palette" "$DOTFILES/bin/palette-picker"
link "$DOTFILES/bin/swap-palette"   "$HOME/.local/bin/swap-palette"
link "$DOTFILES/bin/palette-picker" "$HOME/.local/bin/palette-picker"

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
