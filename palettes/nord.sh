# Nord — palette data (single source of truth).
# Named colors are 0xff (sketchybar/borders format); the engine derives
# #rrggbb for starship/cava and 0xcc<base> for the bar background.

GHOSTTY_THEME="Nord"
STARSHIP_PALETTE="nord"
VARIANT_LABEL="Nord"

ROSEWATER=0xffd08770
FLAMINGO=0xffd08770
PINK=0xffb48ead
MAUVE=0xffb48ead
RED=0xffbf616a
MAROON=0xffbf616a
PEACH=0xffd08770
YELLOW=0xffebcb8b
GREEN=0xffa3be8c
TEAL=0xff8fbcbb
SKY=0xff88c0d0
SAPPHIRE=0xff81a1c1
BLUE=0xff5e81ac
LAVENDER=0xff81a1c1
TEXT=0xffeceff4
SUBTEXT1=0xffe5e9f0
SUBTEXT0=0xffd8dee9
OVERLAY2=0xffaeb5c3
OVERLAY1=0xff8b93a3
OVERLAY0=0xff687183
SURFACE2=0xff4c566a
SURFACE1=0xff434c5e
SURFACE0=0xff3b4252
BASE=0xff2e3440
MANTLE=0xff252a33
CRUST=0xff1c1f26

# cava gradient: 6 named colors, low band → high band.
CAVA_GRADIENT=(BLUE SAPPHIRE TEAL SKY MAUVE BLUE)
# borders focused-window accent (named color).
BORDER_ACCENT=SAPPHIRE
