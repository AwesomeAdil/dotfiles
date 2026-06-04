#!/usr/bin/env bats

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  SUT="$REPO/sketchybar/plugins/claude_dots.sh"
  export CLAUDE_ALERT_STATE="$BATS_TEST_TMPDIR/state"
  export SB_LOG="$BATS_TEST_TMPDIR/sb.log"
  : > "$SB_LOG"
  mkdir -p "$CLAUDE_ALERT_STATE/alert"
  cat > "$BATS_TEST_TMPDIR/sketchybar" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$SB_LOG"
EOF
  chmod +x "$BATS_TEST_TMPDIR/sketchybar"
  export SKETCHYBAR="$BATS_TEST_TMPDIR/sketchybar"
}

mkalert() {  # $1=session $2=ws $3=state
  printf '%s\t%s\t%s\n' "$2" "$3" "111" > "$CLAUDE_ALERT_STATE/alert/$1"
}

@test "a blocked workspace rings its pill red" {
  mkalert s1 3 block
  run "$SUT"
  [ "$status" -eq 0 ]
  grep -q "set space.3 background.border_color=0xffed8796" "$SB_LOG"
}

@test "a done workspace rings its pill green" {
  mkalert s1 5 done
  run "$SUT"
  grep -q "set space.5 background.border_color=0xffa6da95" "$SB_LOG"
}

@test "block wins over done on the same workspace" {
  mkalert s1 3 done
  mkalert s2 3 block
  run "$SUT"
  grep -q "set space.3 background.border_color=0xffed8796" "$SB_LOG"
  ! grep -q "set space.3 background.border_color=0xffa6da95" "$SB_LOG"
}

@test "workspaces with no alert have a transparent (cleared) border" {
  mkalert s1 3 block
  run "$SUT"
  grep -q "set space.7 background.border_color=0x00000000" "$SB_LOG"
}

@test "no alerts → every pill border cleared, none colored" {
  run "$SUT"
  [ "$status" -eq 0 ]
  [ "$(grep -cE 'border_color=0xffed8796|border_color=0xffa6da95' "$SB_LOG")" -eq 0 ]
}
