# Tokyo Night — palette data (single source of truth).
# Named colors are 0xff (sketchybar/borders format); the engine derives
# #rrggbb for starship/cava and 0xcc<base> for the bar background.

GHOSTTY_THEME="TokyoNight Night"
STARSHIP_PALETTE="tokyo_night"
VARIANT_LABEL="Tokyo Night"

ROSEWATER=0xffff9e64
FLAMINGO=0xffff9e64
PINK=0xffff007c
MAUVE=0xffbb9af7
RED=0xfff7768e
MAROON=0xffdb4b4b
PEACH=0xffff9e64
YELLOW=0xffe0af68
GREEN=0xff9ece6a
TEAL=0xff1abc9c
SKY=0xff7dcfff
SAPPHIRE=0xff2ac3de
BLUE=0xff7aa2f7
LAVENDER=0xff9d7cd8
TEXT=0xffc0caf5
SUBTEXT1=0xffb4bee6
SUBTEXT0=0xffa9b1d6
OVERLAY2=0xff8e96bc
OVERLAY1=0xff737aa2
OVERLAY0=0xff565f89
SURFACE2=0xff414868
SURFACE1=0xff3b4261
SURFACE0=0xff292e42
BASE=0xff1a1b26
MANTLE=0xff16161e
CRUST=0xff0c0e14

# cava gradient: 6 named colors, low band → high band.
CAVA_GRADIENT=(BLUE SAPPHIRE LAVENDER MAUVE PINK MAUVE)
# borders focused-window accent (named color).
BORDER_ACCENT=MAUVE
