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
link "$DOTFILES/aerospace/aerospace.toml" "$HOME/.config/aerospace/aerospace.toml"
link "$DOTFILES/borders"                "$HOME/.config/borders"
link "$DOTFILES/cava/config"            "$HOME/.config/cava/config"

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
