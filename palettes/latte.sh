# Catppuccin Latte — palette data (single source of truth).
# Named colors are 0xff (sketchybar/borders format); the engine derives
# #rrggbb for starship/cava and 0xcc<base> for the bar background.

GHOSTTY_THEME="Catppuccin Latte"
STARSHIP_PALETTE="catppuccin_latte"
VARIANT_LABEL="Catppuccin Latte"

ROSEWATER=0xffdc8a78
FLAMINGO=0xffdd7878
PINK=0xffea76cb
MAUVE=0xff8839ef
RED=0xffd20f39
MAROON=0xffe64553
PEACH=0xfffe640b
YELLOW=0xffdf8e1d
GREEN=0xff40a02b
TEAL=0xff179299
SKY=0xff04a5e5
SAPPHIRE=0xff209fb5
BLUE=0xff1e66f5
LAVENDER=0xff7287fd
TEXT=0xff4c4f69
SUBTEXT1=0xff5c5f77
SUBTEXT0=0xff6c6f85
OVERLAY2=0xff7c7f93
OVERLAY1=0xff8c8fa1
OVERLAY0=0xff9ca0b0
SURFACE2=0xffacb0be
SURFACE1=0xffbcc0cc
SURFACE0=0xffccd0da
BASE=0xffeff1f5
MANTLE=0xffe6e9ef
CRUST=0xffdce0e8

# cava gradient: 6 named colors, low band → high band (light-background-friendly).
# Mapped from latte cava/config: #1e66f5=BLUE, #7287fd=LAVENDER, #8839ef=MAUVE, #ea76cb=PINK
CAVA_GRADIENT=(BLUE LAVENDER MAUVE MAUVE PINK MAUVE)
# borders focused-window accent (named color).
BORDER_ACCENT=MAUVE
