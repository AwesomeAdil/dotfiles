#!/usr/bin/env bats

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  SUT="$REPO/bin/claude-alert-sound"
  export CLAUDE_ALERT_STATE="$BATS_TEST_TMPDIR/state"
}

@test "first run turns sound off and reports it" {
  run "$SUT"
  [ "$status" -eq 0 ]
  [ "$(cat "$CLAUDE_ALERT_STATE/sound")" = "off" ]
  printf '%s' "$output" | grep -qi "off"
}

@test "second run toggles back on" {
  "$SUT"            # → off
  run "$SUT"        # → on
  [ "$status" -eq 0 ]
  [ "$(cat "$CLAUDE_ALERT_STATE/sound")" = "on" ]
  printf '%s' "$output" | grep -qi "on"
}

@test "status reports current state without flipping" {
  "$SUT"                    # → off
  run "$SUT" status
  [ "$status" -eq 0 ]
  printf '%s' "$output" | grep -qi "off"
  [ "$(cat "$CLAUDE_ALERT_STATE/sound")" = "off" ]   # unchanged
}
