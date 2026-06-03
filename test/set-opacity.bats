#!/usr/bin/env bats

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  SUT="$REPO/bin/set-opacity"
  export DOTFILES="$BATS_TEST_TMPDIR/df"
  mkdir -p "$DOTFILES/ghostty"
  cat > "$DOTFILES/ghostty/config" <<'EOF'
theme = "Nord"
font-size = 15
background-opacity = 0.70
background-blur-radius = 5
EOF
}

@test "--current reads background-opacity from the config" {
  run "$SUT" --current
  [ "$status" -eq 0 ]
  [ "$output" = "0.70" ]
}

@test "set clamps above 1.00 to 1.00" {
  run "$SUT" 1.5
  [ "$status" -eq 0 ]
  grep -q "^background-opacity = 1.00$" "$DOTFILES/ghostty/config"
}

@test "set clamps below the floor (0.30)" {
  run "$SUT" 0.05
  [ "$status" -eq 0 ]
  grep -q "^background-opacity = 0.30$" "$DOTFILES/ghostty/config"
}

@test "set rewrites only the opacity line" {
  "$SUT" 0.85
  grep -q "^background-opacity = 0.85$" "$DOTFILES/ghostty/config"
  grep -q '^theme = "Nord"$' "$DOTFILES/ghostty/config"
  grep -q "^background-blur-radius = 5$" "$DOTFILES/ghostty/config"
}

@test "--up adds the default step" {
  run "$SUT" --up
  [ "$status" -eq 0 ]
  grep -q "^background-opacity = 0.75$" "$DOTFILES/ghostty/config"
}

@test "--down subtracts the default step" {
  run "$SUT" --down
  [ "$status" -eq 0 ]
  grep -q "^background-opacity = 0.65$" "$DOTFILES/ghostty/config"
}

@test "--up respects a custom step" {
  run "$SUT" --up 0.10
  [ "$status" -eq 0 ]
  grep -q "^background-opacity = 0.80$" "$DOTFILES/ghostty/config"
}

@test "--down never goes below the floor" {
  "$SUT" 0.32
  "$SUT" --down
  grep -q "^background-opacity = 0.30$" "$DOTFILES/ghostty/config"
}
