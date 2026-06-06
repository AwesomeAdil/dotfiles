#!/usr/bin/env bats

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  SUT="$REPO/bin/doc-overlay"
  export DOTFILES="$BATS_TEST_TMPDIR/df"
  export DOC_OVERLAY_STATE="$BATS_TEST_TMPDIR/state"
  mkdir -p "$DOTFILES/palettes" "$BATS_TEST_TMPDIR/bin"
  cp "$REPO"/palettes/macchiato.sh "$REPO"/palettes/mocha.sh "$DOTFILES/palettes/"
  # fake binary: prints the target + every DOC_* env var, then exits 0
  cat > "$BATS_TEST_TMPDIR/bin/doc-overlay-bin" <<'EOF'
#!/usr/bin/env bash
echo "TARGET=$1"
for v in DOC_BG DOC_PANEL DOC_CODE_BG DOC_BORDER DOC_TEXT DOC_BODY DOC_H DOC_SUB DOC_ACCENT DOC_CODE DOC_ASSETS; do
  echo "$v=${!v}"
done
EOF
  chmod +x "$BATS_TEST_TMPDIR/bin/doc-overlay-bin"
}

# fake `swap-palette --current` echoing $1, on PATH ahead of everything
stub_palette() {
  cat > "$BATS_TEST_TMPDIR/bin/swap-palette" <<EOF
#!/usr/bin/env bash
echo "$1"
EOF
  chmod +x "$BATS_TEST_TMPDIR/bin/swap-palette"
  export PATH="$BATS_TEST_TMPDIR/bin:$PATH"
}

@test "passes the target path through to the binary" {
  stub_palette macchiato
  echo "# doc" > "$BATS_TEST_TMPDIR/doc.md"
  run "$SUT" "$BATS_TEST_TMPDIR/doc.md"
  [ "$status" -eq 0 ]
  [[ "$output" == *"TARGET=$BATS_TEST_TMPDIR/doc.md"* ]]
}

@test "exports DOC_* colours sourced from the current palette" {
  stub_palette mocha
  echo "# doc" > "$BATS_TEST_TMPDIR/doc.md"
  run "$SUT" "$BATS_TEST_TMPDIR/doc.md"
  [ "$status" -eq 0 ]
  [[ "$output" == *"DOC_BG=1e1e2e"* ]]      # mocha BASE
  [[ "$output" == *"DOC_ACCENT=cba6f7"* ]]  # mocha MAUVE
}

@test "falls back to macchiato when swap-palette is unavailable" {
  export PATH="$BATS_TEST_TMPDIR/bin:$PATH"   # no swap-palette stub present
  echo "# doc" > "$BATS_TEST_TMPDIR/doc.md"
  run "$SUT" "$BATS_TEST_TMPDIR/doc.md"
  [ "$status" -eq 0 ]
  [[ "$output" == *"DOC_BG=24273a"* ]]        # macchiato BASE
}

@test "records the shown doc and reopens it with --last" {
  stub_palette macchiato
  echo "# doc" > "$BATS_TEST_TMPDIR/doc.md"
  run "$SUT" "$BATS_TEST_TMPDIR/doc.md"
  [ "$status" -eq 0 ]
  [ "$(cat "$DOC_OVERLAY_STATE/last")" = "$BATS_TEST_TMPDIR/doc.md" ]
  run "$SUT" --last
  [ "$status" -eq 0 ]
  [[ "$output" == *"TARGET=$BATS_TEST_TMPDIR/doc.md"* ]]
}

@test "--last with no history exits non-zero" {
  stub_palette macchiato
  run "$SUT" --last
  [ "$status" -ne 0 ]
}

@test "missing argument errors with usage" {
  stub_palette macchiato
  run "$SUT"
  [ "$status" -eq 2 ]
}
