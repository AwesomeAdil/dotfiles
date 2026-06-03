#!/usr/bin/env bash

# Shared sketchybar look constants. Sourced by sketchybarrc and item scripts so
# dimensions / fonts / animation live in one place (FelixKratz-style modularity).

export FONT="JetBrainsMono Nerd Font"

# Animation curve + duration for workspace switches and show/hide transitions.
export ANIM_CURVE="sin"
export ANIM_DURATION=15

# Island geometry (the grouped right-side widget cluster).
export ISLAND_RADIUS=12
export ISLAND_HEIGHT=24
