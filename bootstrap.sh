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
brew install --cask raycast
brew install --cask font-jetbrains-mono-nerd-font
brew install starship
brew install bats-core    # shell test runner (dotfiles test suite)
brew install choose-gui   # native borderless chooser — the alt-t palette picker

# cava (audio visualizer) + BlackHole (virtual audio loopback for system audio)
# Post-install GUI step (one-time, per machine): Audio MIDI Setup → create
# Multi-Output Device with built-in output + BlackHole 2ch; set as system output.
brew install cava
brew install --cask blackhole-2ch

# Fun: random Pokémon ASCII on shell startup (used by zsh/welcome.zsh)
# Upstream is GitLab-only; brew tap was unavailable. User-local install.
POKE_DIR="$HOME/.local/share/pokemon-colorscripts"
POKE_BIN="$HOME/.local/bin/pokemon-colorscripts"
if [ -d "$POKE_DIR/.git" ]; then
  git -C "$POKE_DIR" pull --quiet
else
  mkdir -p "$(dirname "$POKE_DIR")"
  git clone --depth 1 https://gitlab.com/phoneybadger/pokemon-colorscripts.git "$POKE_DIR"
fi
mkdir -p "$HOME/.local/bin"
ln -sfn "$POKE_DIR/pokemon-colorscripts.py" "$POKE_BIN"

# AeroSpace trackpad gestures — 3-finger swipe → workspace prev/next via
# acsandmann/aerospace-swipe, a tiny launchd daemon built from source. The
# LaunchAgent references the binary inside this clone, so it must persist.
# First run prompts once for Accessibility permission — click Allow. Config is
# aerospace-swipe/config.json (symlinked by install.sh). See docs/aerospace-swipe.md.
SWIPE_DIR="$HOME/.local/src/aerospace-swipe"
if [ -d "$SWIPE_DIR/.git" ]; then
  git -C "$SWIPE_DIR" pull --quiet || true
else
  mkdir -p "$(dirname "$SWIPE_DIR")"
  git clone --depth 1 https://github.com/acsandmann/aerospace-swipe.git "$SWIPE_DIR"
fi
launchctl unload "$HOME/Library/LaunchAgents/com.acsandmann.swipe.plist" 2>/dev/null || true
make -C "$SWIPE_DIR" install || echo "⚠ aerospace-swipe build failed (gestures off)"

echo ""
echo "✓ bootstrap done"
echo "  Next: edit dotfiles, then run ./install.sh"
