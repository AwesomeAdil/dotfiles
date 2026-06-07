#!/usr/bin/env bats

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  SUT="$REPO/bin/note-overlay"
}

# Stub note-overlay-bin (print NOTE_* env instead of launching the GUI) and
# swap-palette (force the macchiato branch) so the test is machine-independent.
make_stub() {
  STUB="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$STUB"
  cat > "$STUB/note-overlay-bin" <<'EOF'
#!/usr/bin/env bash
printf 'NOTE_BG=%s\n' "$NOTE_BG"
printf 'NOTE_ACCENT=%s\n' "$NOTE_ACCENT"
printf 'NOTE_SEL=%s\n' "$NOTE_SEL"
printf 'NOTE_PANEL=%s\n' "$NOTE_PANEL"
printf 'VAULT=%s\n' "$VAULT"
printf 'NOTE_ASSETS=%s\n' "$NOTE_ASSETS"
printf 'NOTE_FOLDERS_FILE=%s\n' "$NOTE_FOLDERS_FILE"
printf 'NOTE_EXCLUDE_FILE=%s\n' "$NOTE_EXCLUDE_FILE"
EOF
  cat > "$STUB/swap-palette" <<'EOF'
#!/usr/bin/env bash
echo macchiato
EOF
  chmod +x "$STUB/note-overlay-bin" "$STUB/swap-palette"
  export PATH="$STUB:$PATH"
}

@test "wrapper exports NOTE_* macchiato colours + asset/folder paths" {
  export DOTFILES="$BATS_TEST_TMPDIR/df"
  mkdir -p "$DOTFILES/palettes"
  cp "$REPO"/palettes/*.sh "$DOTFILES/palettes/"
  make_stub
  run "$SUT"
  [ "$status" -eq 0 ]
  [[ "$output" == *"NOTE_BG=24273a"* ]]
  [[ "$output" == *"NOTE_ACCENT=c6a0f6"* ]]
  [[ "$output" == *"NOTE_SEL=363a4f"* ]]
  [[ "$output" == *"NOTE_PANEL=1e2030"* ]]
  [[ "$output" == *"NOTE_ASSETS=$DOTFILES/bin/note-overlay-web"* ]]
  [[ "$output" == *"NOTE_FOLDERS_FILE=$DOTFILES/note-overlay/folders"* ]]
  [[ "$output" == *"NOTE_EXCLUDE_FILE=$DOTFILES/note-overlay/exclude"* ]]
}

@test "wrapper defaults VAULT to the obsidian vault" {
  export DOTFILES="$BATS_TEST_TMPDIR/df"
  mkdir -p "$DOTFILES/palettes"
  cp "$REPO"/palettes/*.sh "$DOTFILES/palettes/"
  unset VAULT
  make_stub
  run "$SUT"
  [ "$status" -eq 0 ]
  [[ "$output" == *"VAULT=$HOME/Documents/obsidian"* ]]
}
