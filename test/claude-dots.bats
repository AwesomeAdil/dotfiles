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

@test "a blocked workspace turns its dot on red" {
  mkalert s1 3 block
  run "$SUT"
  [ "$status" -eq 0 ]
  grep -q "set space.3.dot icon.drawing=on icon.color=0xffed8796" "$SB_LOG"
}

@test "a done workspace turns its dot on green" {
  mkalert s1 5 done
  run "$SUT"
  grep -q "set space.5.dot icon.drawing=on icon.color=0xffa6da95" "$SB_LOG"
}

@test "block wins over done on the same workspace" {
  mkalert s1 3 done
  mkalert s2 3 block
  run "$SUT"
  grep -q "set space.3.dot icon.drawing=on icon.color=0xffed8796" "$SB_LOG"
  ! grep -q "set space.3.dot icon.drawing=on icon.color=0xffa6da95" "$SB_LOG"
}

@test "workspaces with no alert have their dot turned off" {
  mkalert s1 3 block
  run "$SUT"
  grep -q "set space.7.dot icon.drawing=off" "$SB_LOG"
}

@test "no alerts → every dot off" {
  run "$SUT"
  [ "$status" -eq 0 ]
  [ "$(grep -c 'icon.drawing=on' "$SB_LOG")" -eq 0 ]
}
