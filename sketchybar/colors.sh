#!/usr/bin/env bash

# Nord palette (matches Ghostty terminal theme).
# https://github.com/catppuccin/catppuccin

export ROSEWATER=0xffd08770
export FLAMINGO=0xffd08770
export PINK=0xffb48ead
export MAUVE=0xffb48ead
export RED=0xffbf616a
export MAROON=0xffbf616a
export PEACH=0xffd08770
export YELLOW=0xffebcb8b
export GREEN=0xffa3be8c
export TEAL=0xff8fbcbb
export SKY=0xff88c0d0
export SAPPHIRE=0xff81a1c1
export BLUE=0xff5e81ac
export LAVENDER=0xff81a1c1

export TEXT=0xffeceff4
export SUBTEXT1=0xffe5e9f0
export SUBTEXT0=0xffd8dee9
export OVERLAY2=0xffaeb5c3
export OVERLAY1=0xff8b93a3
export OVERLAY0=0xff687183
export SURFACE2=0xff4c566a
export SURFACE1=0xff434c5e
export SURFACE0=0xff3b4252
export BASE=0xff2e3440
export MANTLE=0xff252a33
export CRUST=0xff1c1f26

# Translucent variants (matches Ghostty's ~80% opacity).
export BAR_COLOR=0xcc3b4252            # SURFACE0 gray @ 80% — lighter than CRUST pills (contrast)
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
