#!/usr/bin/env bats

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  SUT="$REPO/bin/swap-palette"
}

@test "all four palette data files exist and define the key vars" {
  for v in latte frappe macchiato mocha; do
    f="$REPO/palettes/catppuccin-$v.sh"
    [ -f "$f" ]
    ( . "$f"
      [ -n "$GHOSTTY_THEME" ]
      [ -n "$STARSHIP_PALETTE" ]
      [ -n "$VARIANT_LABEL" ]
      [ -n "$MAUVE" ]
      [ -n "$BASE" ]
      [ "${#CAVA_GRADIENT[@]}" -eq 6 ]
      [ -n "$BORDER_ACCENT" ] )
  done
}

@test "macchiato and mocha carry known-good accent values" {
  ( . "$REPO/palettes/catppuccin-macchiato.sh"; [ "$MAUVE" = "0xffc6a0f6" ] && [ "$BASE" = "0xff24273a" ] )
  ( . "$REPO/palettes/catppuccin-mocha.sh";     [ "$MAUVE" = "0xffcba6f7" ] && [ "$BASE" = "0xff1e1e2e" ] )
}
