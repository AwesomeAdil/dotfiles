#!/usr/bin/env bash

# Gruvbox palette (matches Ghostty terminal theme).
# https://github.com/catppuccin/catppuccin

export ROSEWATER=0xffd3869b
export FLAMINGO=0xfffb4934
export PINK=0xffd3869b
export MAUVE=0xffd3869b
export RED=0xfffb4934
export MAROON=0xffcc241d
export PEACH=0xfffe8019
export YELLOW=0xfffabd2f
export GREEN=0xffb8bb26
export TEAL=0xff8ec07c
export SKY=0xff83a598
export SAPPHIRE=0xff83a598
export BLUE=0xff83a598
export LAVENDER=0xff83a598

export TEXT=0xfffbf1c7
export SUBTEXT1=0xffebdbb2
export SUBTEXT0=0xffd5c4a1
export OVERLAY2=0xffbdae93
export OVERLAY1=0xffa89984
export OVERLAY0=0xff928374
export SURFACE2=0xff7c6f64
export SURFACE1=0xff504945
export SURFACE0=0xff3c3836
export BASE=0xff282828
export MANTLE=0xff222424
export CRUST=0xff1d2021

# Translucent variants (matches Ghostty's ~80% opacity).
export BAR_COLOR=0xcc3c3836            # SURFACE0 gray @ 80% — lighter than CRUST pills (contrast)
export BAR_BORDER_COLOR=0x00000000     # no border

# Semantic
export ITEM_BG_COLOR=$SURFACE0
export ACTIVE_SPACE_BG=$MAUVE
export ACTIVE_SPACE_FG=$CRUST
export INACTIVE_SPACE_BG=$CRUST
export INACTIVE_SPACE_FG=$SUBTEXT1
export LABEL_COLOR=$TEXT
export ICON_COLOR=$TEXT

# ---- widget accents (modern bar) ---------------------------------------------
# Reference semantic names so they auto-follow swap-palette (which only seds the
# `=0x...` value lines, never these reference lines).
export TITLE_COLOR=$LAVENDER
export WIFI_COLOR=$TEAL
export VOLUME_COLOR=$SKY
export MEDIA_COLOR=$GREEN
export PILL_BG=$CRUST           # darker-than-bar pill background (segmented look)
