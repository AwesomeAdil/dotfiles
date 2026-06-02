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

@test "--list emits the four variants light→dark" {
  run "$SUT" --list
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "latte" ]
  [ "${lines[1]}" = "frappe" ]
  [ "${lines[2]}" = "macchiato" ]
  [ "${lines[3]}" = "mocha" ]
}

@test "--current reads the variant from ghostty config line 1" {
  export DOTFILES="$BATS_TEST_TMPDIR/df"
  mkdir -p "$DOTFILES/ghostty" "$DOTFILES/palettes"
  cp "$REPO"/palettes/catppuccin-*.sh "$DOTFILES/palettes/"
  printf 'theme = "Catppuccin Mocha"\n' > "$DOTFILES/ghostty/config"
  run "$SUT" --current
  [ "$status" -eq 0 ]
  [ "$output" = "mocha" ]
}

@test "rgb helper strips 0xff to #rrggbb" {
  ( . "$SUT" >/dev/null 2>&1 || true; MAUVE=0xffc6a0f6; [ "$(rgb MAUVE)" = "#c6a0f6" ] )
}
