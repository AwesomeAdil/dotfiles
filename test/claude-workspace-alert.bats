#!/usr/bin/env bats

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  SUT="$REPO/bin/claude-workspace-alert"

  export CLAUDE_ALERT_STATE="$BATS_TEST_TMPDIR/state"
  export SB_LOG="$BATS_TEST_TMPDIR/sb.log"
  export AFPLAY_LOG="$BATS_TEST_TMPDIR/afplay.log"
  : > "$SB_LOG"; : > "$AFPLAY_LOG"

  # Stub aerospace: `list-workspaces --focused` echoes $FOCUSED_WS (default 1).
  cat > "$BATS_TEST_TMPDIR/aerospace" <<'EOF'
#!/usr/bin/env bash
[ "$1" = list-workspaces ] && printf '%s\n' "${FOCUSED_WS:-1}"
EOF
  # Stub sketchybar + afplay: log their args.
  cat > "$BATS_TEST_TMPDIR/sketchybar" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$SB_LOG"
EOF
  cat > "$BATS_TEST_TMPDIR/afplay" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$AFPLAY_LOG"
EOF
  chmod +x "$BATS_TEST_TMPDIR"/aerospace "$BATS_TEST_TMPDIR"/sketchybar "$BATS_TEST_TMPDIR"/afplay
  export AEROSPACE="$BATS_TEST_TMPDIR/aerospace"
  export SKETCHYBAR="$BATS_TEST_TMPDIR/sketchybar"
  export AFPLAY="$BATS_TEST_TMPDIR/afplay"

  SID="sess-abc"
  JSON='{"session_id":"sess-abc","hook_event_name":"Notification","message":"needs permission"}'
}

alert_field() {  # $1 = field index (1=ws,2=state). Reads alert/$SID.
  IFS=$'\t' read -r ws st _ < "$CLAUDE_ALERT_STATE/alert/$SID"
  case "$1" in 1) printf '%s' "$ws" ;; 2) printf '%s' "$st" ;; esac
}

@test "pin writes the focused workspace to pin/<id>" {
  FOCUSED_WS=4 run "$SUT" pin <<< "$JSON"
  [ "$status" -eq 0 ]
  [ "$(cat "$CLAUDE_ALERT_STATE/pin/$SID")" = "4" ]
}

@test "block writes alert=block at the pinned workspace and triggers a repaint" {
  FOCUSED_WS=4 "$SUT" pin <<< "$JSON"            # pin to 4
  FOCUSED_WS=2 run "$SUT" block <<< "$JSON"      # blocked while you're on 2
  [ "$status" -eq 0 ]
  [ "$(alert_field 1)" = "4" ]
  [ "$(alert_field 2)" = "block" ]
  grep -q "trigger claude_alert" "$SB_LOG"
}

@test "block plays the block sound when not focused on that workspace" {
  FOCUSED_WS=4 "$SUT" pin <<< "$JSON"
  FOCUSED_WS=2 "$SUT" block <<< "$JSON"
  sleep 0.2   # afplay is backgrounded
  grep -q "Submarine.aiff" "$AFPLAY_LOG"
}

@test "block is silent when you are already focused on that workspace" {
  FOCUSED_WS=4 "$SUT" pin <<< "$JSON"
  FOCUSED_WS=4 "$SUT" block <<< "$JSON"
  sleep 0.2
  [ ! -s "$AFPLAY_LOG" ]
}

@test "block is silent when the sound toggle is off" {
  mkdir -p "$CLAUDE_ALERT_STATE"; printf 'off' > "$CLAUDE_ALERT_STATE/sound"
  FOCUSED_WS=4 "$SUT" pin <<< "$JSON"
  FOCUSED_WS=2 "$SUT" block <<< "$JSON"
  sleep 0.2
  [ ! -s "$AFPLAY_LOG" ]
}

@test "done writes alert=done and plays the soft sound at reduced volume" {
  FOCUSED_WS=4 "$SUT" pin <<< "$JSON"
  FOCUSED_WS=2 "$SUT" done <<< "$JSON"
  sleep 0.2
  [ "$(alert_field 2)" = "done" ]
  grep -q "0.4" "$AFPLAY_LOG"
  grep -q "Tink.aiff" "$AFPLAY_LOG"
}

@test "prompt clears the alert, refreshes the pin, and repaints" {
  FOCUSED_WS=4 "$SUT" pin <<< "$JSON"
  FOCUSED_WS=4 "$SUT" block <<< "$JSON"
  [ -f "$CLAUDE_ALERT_STATE/alert/$SID" ]
  FOCUSED_WS=5 run "$SUT" prompt <<< "$JSON"
  [ "$status" -eq 0 ]
  [ ! -f "$CLAUDE_ALERT_STATE/alert/$SID" ]
  [ "$(cat "$CLAUDE_ALERT_STATE/pin/$SID")" = "5" ]
  grep -q "trigger claude_alert" "$SB_LOG"
}

@test "end removes pin and alert" {
  FOCUSED_WS=4 "$SUT" pin <<< "$JSON"
  FOCUSED_WS=4 "$SUT" block <<< "$JSON"
  run "$SUT" end <<< "$JSON"
  [ "$status" -eq 0 ]
  [ ! -f "$CLAUDE_ALERT_STATE/pin/$SID" ]
  [ ! -f "$CLAUDE_ALERT_STATE/alert/$SID" ]
}

@test "empty stdin is a no-op exit 0" {
  run "$SUT" block <<< ""
  [ "$status" -eq 0 ]
  [ ! -d "$CLAUDE_ALERT_STATE/alert" ] || [ -z "$(ls -A "$CLAUDE_ALERT_STATE/alert" 2>/dev/null)" ]
}

@test "a missing aerospace binary never breaks the hook" {
  export AEROSPACE="$BATS_TEST_TMPDIR/nope-does-not-exist"
  run "$SUT" block <<< "$JSON"
  [ "$status" -eq 0 ]
}
