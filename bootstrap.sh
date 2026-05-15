#!/usr/bin/env bash
set -euo pipefail

# Homebrew (install if missing)
if ! command -v brew >/dev/null; then
  /bin/bash -c \
    "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

# Make sure the current shell can see brew (Apple Silicon path)
eval "$(/opt/homebrew/bin/brew shellenv)"

# Tap fonts cask (needed for Nerd Fonts on older Homebrew)
brew tap homebrew/cask-fonts 2>/dev/null || true

# Core packages
brew install --cask ghostty
brew install --cask font-jetbrains-mono-nerd-font
brew install starship

echo ""
echo "✓ bootstrap done"
echo "  Next: edit dotfiles, then run ./install.sh"
