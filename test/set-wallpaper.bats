#!/usr/bin/env bats

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  SUT="$REPO/bin/set-wallpaper"
  export WALLPAPER_DIR="$BATS_TEST_TMPDIR/walls"
  export XDG_STATE_HOME="$BATS_TEST_TMPDIR/state"
  mkdir -p "$WALLPAPER_DIR/nord" "$WALLPAPER_DIR/macchiato"
  : > "$WALLPAPER_DIR/nord/snow-peak.jpg"
  : > "$WALLPAPER_DIR/nord/fjord.png"
  : > "$WALLPAPER_DIR/macchiato/dune.jpg"
  : > "$WALLPAPER_DIR/macchiato/notes.txt"   # non-image, must be ignored

  # Stub osascript: 'get picture' echoes $OSA_CURRENT; 'set picture' logs args.
  export OSA_LOG="$BATS_TEST_TMPDIR/osa.log"
  export OSA_CURRENT="$BATS_TEST_TMPDIR/original.jpg"
  : > "$OSA_CURRENT"
  cat > "$BATS_TEST_TMPDIR/osascript" <<'EOF'
#!/usr/bin/env bash
if printf '%s ' "$@" | grep -q 'get picture'; then
  printf '%s\n' "${OSA_CURRENT}"
else
  printf '%s\n' "$*" >> "$OSA_LOG"
fi
EOF
  chmod +x "$BATS_TEST_TMPDIR/osascript"
  export OSASCRIPT="$BATS_TEST_TMPDIR/osascript"
}

@test "--list lists all images across palettes, sorted, ignoring non-images" {
  run "$SUT" --list
  [ "$status" -eq 0 ]
  printf '%s\n' "${lines[@]}" | grep -q "macchiato/dune.jpg"
  printf '%s\n' "${lines[@]}" | grep -q "nord/snow-peak.jpg"
  printf '%s\n' "${lines[@]}" | grep -q "nord/fjord.png"
  ! printf '%s\n' "${lines[@]}" | grep -q "notes.txt"
}

@test "--list <slug> scopes to one palette folder" {
  run "$SUT" --list nord
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 2 ]
  printf '%s\n' "${lines[@]}" | grep -q "nord/fjord.png"
  ! printf '%s\n' "${lines[@]}" | grep -q "macchiato"
}

@test "--current prints what osascript reports" {
  run "$SUT" --current
  [ "$status" -eq 0 ]
  [ "$output" = "$OSA_CURRENT" ]
}

@test "set <path> logs an osascript set call with that path" {
  run "$SUT" "$WALLPAPER_DIR/nord/snow-peak.jpg"
  [ "$status" -eq 0 ]
  grep -q "set picture of every desktop" "$OSA_LOG"
  grep -q "nord/snow-peak.jpg" "$OSA_LOG"
}

@test "set <path> saves the previous wallpaper for restore" {
  "$SUT" "$WALLPAPER_DIR/nord/snow-peak.jpg"
  [ -f "$XDG_STATE_HOME/dotfiles/wallpaper.prev" ]
  run cat "$XDG_STATE_HOME/dotfiles/wallpaper.prev"
  [ "$output" = "$OSA_CURRENT" ]
}

@test "set <missing> errors" {
  run "$SUT" "$WALLPAPER_DIR/nope.jpg"
  [ "$status" -ne 0 ]
}

@test "--restore re-sets the saved previous wallpaper" {
  "$SUT" "$WALLPAPER_DIR/nord/snow-peak.jpg"   # prev = original
  : > "$OSA_LOG"                                 # clear log
  run "$SUT" --restore
  [ "$status" -eq 0 ]
  grep -q "set picture of every desktop" "$OSA_LOG"
  grep -q "$OSA_CURRENT" "$OSA_LOG"
}

@test "--random <slug> sets a file from that palette folder" {
  run "$SUT" --random nord
  [ "$status" -eq 0 ]
  grep -qE "nord/(snow-peak.jpg|fjord.png)" "$OSA_LOG"
  ! grep -q "macchiato" "$OSA_LOG"
}

@test "--random errors when the folder is empty" {
  mkdir -p "$WALLPAPER_DIR/latte"
  run "$SUT" --random latte
  [ "$status" -ne 0 ]
}
