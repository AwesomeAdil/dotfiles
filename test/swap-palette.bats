#!/usr/bin/env bats

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  SUT="$REPO/bin/swap-palette"
}

@test "all four palette data files exist and define the key vars" {
  for v in latte frappe macchiato mocha; do
    f="$REPO/palettes/$v.sh"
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
  ( . "$REPO/palettes/macchiato.sh"; [ "$MAUVE" = "0xffc6a0f6" ] && [ "$BASE" = "0xff24273a" ] )
  ( . "$REPO/palettes/mocha.sh";     [ "$MAUVE" = "0xffcba6f7" ] && [ "$BASE" = "0xff1e1e2e" ] )
}

@test "--list emits the four variants in glob (alphabetical) order" {
  run "$SUT" --list
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "frappe" ]
  [ "${lines[1]}" = "latte" ]
  [ "${lines[2]}" = "macchiato" ]
  [ "${lines[3]}" = "mocha" ]
}

@test "--current reads the variant from ghostty config line 1" {
  export DOTFILES="$BATS_TEST_TMPDIR/df"
  mkdir -p "$DOTFILES/ghostty" "$DOTFILES/palettes"
  cp "$REPO"/palettes/*.sh "$DOTFILES/palettes/"
  printf 'theme = "Catppuccin Mocha"\n' > "$DOTFILES/ghostty/config"
  run "$SUT" --current
  [ "$status" -eq 0 ]
  [ "$output" = "mocha" ]
}

@test "rgb helper strips 0xff to #rrggbb" {
  ( . "$SUT" >/dev/null 2>&1 || true; MAUVE=0xffc6a0f6; [ "$(rgb MAUVE)" = "#c6a0f6" ] )
}

# Copy the themeable configs into a throwaway DOTFILES and never reload.
make_fixture() {
  export DOTFILES="$BATS_TEST_TMPDIR/df"
  export PALETTE_RELOAD=0
  mkdir -p "$DOTFILES"/{ghostty,sketchybar,starship,cava,borders,palettes}
  cp "$REPO/ghostty/config"          "$DOTFILES/ghostty/config"
  cp "$REPO/sketchybar/colors.sh"    "$DOTFILES/sketchybar/colors.sh"
  cp "$REPO/sketchybar/sketchybarrc" "$DOTFILES/sketchybar/sketchybarrc"
  cp "$REPO/starship/starship.toml"  "$DOTFILES/starship/starship.toml"
  cp "$REPO/cava/config"             "$DOTFILES/cava/config"
  cp "$REPO/borders/bordersrc"       "$DOTFILES/borders/bordersrc"
  cp "$REPO"/palettes/*.sh           "$DOTFILES/palettes/"
}

@test "full swap to mocha rewrites all six targets with known-good values" {
  make_fixture
  run "$SUT" mocha
  [ "$status" -eq 0 ]

  # ghostty
  [ "$(sed -n '1p' "$DOTFILES/ghostty/config")" = 'theme = "Catppuccin Mocha"' ]
  # sketchybar colors + derived bar bg
  grep -qx 'export MAUVE=0xffcba6f7'   "$DOTFILES/sketchybar/colors.sh"
  grep -qx 'export BASE=0xff1e1e2e'    "$DOTFILES/sketchybar/colors.sh"
  grep -q  '^export BAR_COLOR=0xcc1e1e2e' "$DOTFILES/sketchybar/colors.sh"
  # semantic aliases must be preserved untouched
  grep -qx 'export ITEM_BG_COLOR=$SURFACE0' "$DOTFILES/sketchybar/colors.sh"
  # starship
  grep -qx "palette = 'catppuccin_mocha'" "$DOTFILES/starship/starship.toml"
  grep -qFx '[palettes.catppuccin_mocha]'  "$DOTFILES/starship/starship.toml"
  grep -qx 'mauve = "#cba6f7"'            "$DOTFILES/starship/starship.toml"
  # cava (gradient_3 = mauve, gradient_1 = blue)
  grep -qx "gradient_color_1 = '#89b4fa'" "$DOTFILES/cava/config"
  grep -qx "gradient_color_3 = '#cba6f7'" "$DOTFILES/cava/config"
  # borders
  grep -q  'active_color=0xffcba6f7' "$DOTFILES/borders/bordersrc"
}

@test "--ghostty-only touches only ghostty/config" {
  make_fixture
  cp "$DOTFILES/sketchybar/colors.sh" "$BATS_TEST_TMPDIR/colors.before"
  run "$SUT" --ghostty-only latte
  [ "$status" -eq 0 ]
  [ "$(sed -n '1p' "$DOTFILES/ghostty/config")" = 'theme = "Catppuccin Latte"' ]
  # everything else unchanged
  diff "$BATS_TEST_TMPDIR/colors.before" "$DOTFILES/sketchybar/colors.sh"
}

@test "reloads are skipped when PALETTE_RELOAD=0 (no signals fired)" {
  make_fixture            # sets PALETTE_RELOAD=0
  run "$SUT" mocha        # would otherwise call sketchybar/pkill/kill
  [ "$status" -eq 0 ]     # succeeds with no external processes touched
}

@test "relabel: swapping macchiato→mocha rewrites old label to new in comments" {
  make_fixture

  # Seed the fixture configs with "Catppuccin Macchiato" in the comment lines
  # so the relabel has something concrete to replace.
  sed -i '' "1s|.*|theme = \"Catppuccin Macchiato\"|" "$DOTFILES/ghostty/config"
  # Ensure colors.sh has the old label comment
  printf '# Catppuccin Macchiato palette\n' >> "$DOTFILES/sketchybar/colors.sh"
  printf '# Catppuccin Macchiato palette\n' >> "$DOTFILES/starship/starship.toml"
  printf '# Catppuccin Macchiato palette\n' >> "$DOTFILES/borders/bordersrc"

  run "$SUT" mocha
  [ "$status" -eq 0 ]

  # Old label must be gone
  run grep -l 'Catppuccin Macchiato' \
    "$DOTFILES/sketchybar/colors.sh" \
    "$DOTFILES/starship/starship.toml" \
    "$DOTFILES/borders/bordersrc"
  [ "$status" -ne 0 ]   # grep exits 1 when nothing matches → no stranded old label

  # New label must be present in those files
  grep -q 'Catppuccin Mocha' "$DOTFILES/sketchybar/colors.sh"
  grep -q 'Catppuccin Mocha' "$DOTFILES/starship/starship.toml"
  grep -q 'Catppuccin Mocha' "$DOTFILES/borders/bordersrc"

  # starship must have exactly one [palettes.] block
  local count
  count="$(grep -c '^\[palettes\.' "$DOTFILES/starship/starship.toml" || true)"
  [ "$count" -eq 1 ]
}
