# Claude Workspace Alerts Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** When a Claude Code session blocks for permission/decision (or finishes a turn), light a small notification dot on its AeroSpace workspace's sketchybar pill and play a sound, the instant it happens.

**Architecture:** Claude Code hooks call one bash dispatcher that writes per-session state files under `~/.local/state/claude/` and fires a `claude_alert` sketchybar event. A dedicated sketchybar painter (`claude_dots.sh`) reads that state and toggles a per-workspace dot item. Session→workspace is pinned at `SessionStart` and refreshed on every `UserPromptSubmit`. Everything is best-effort: a missing `aerospace`/`sketchybar`/`afplay` never breaks a hook.

**Tech Stack:** bash, AeroSpace CLI, sketchybar CLI, `afplay`, `bats` for tests. No new dependencies (session_id is extracted from hook JSON with `sed`; no `jq`/`python`).

**Spec:** `docs/superpowers/specs/2026-06-04-claude-workspace-alerts-design.md`

**Repo git rule:** local-only repo with a shared dirty working tree shared by parallel feature branches. **Every commit stages only this feature's exact files — never `git add -A`.**

---

## File Structure

| File | Responsibility |
|------|----------------|
| `bin/claude-workspace-alert` (new) | Dispatcher. All 5 hooks call it; reads hook JSON on stdin, mode is `$1`. Owns state writes + sound + repaint trigger. |
| `bin/claude-alert-sound` (new) | Flip the `~/.local/state/claude/sound` toggle (`on`/`off`). |
| `sketchybar/plugins/claude_dots.sh` (new) | Painter. Folds `alert/*` → per-workspace status, toggles each `space.N.dot`. |
| `sketchybar/sketchybarrc` (edit) | Add `claude_alert` event, a `space.N.dot` item per workspace, a `claude_dots` subscriber item, an initial trigger. |
| `install.sh` (edit) | Symlink the two new `bin/` scripts into `~/.local/bin`. |
| `~/.claude/settings.json` (edit, outside repo) | Register the 5 hooks globally. |
| `test/claude-workspace-alert.bats` (new) | Dispatcher tests. |
| `test/claude-alert-sound.bats` (new) | Toggle tests. |
| `test/claude-dots.bats` (new) | Painter tests. |

Runtime state (created on first use, not in repo): `~/.local/state/claude/pin/<id>`, `~/.local/state/claude/alert/<id>`, `~/.local/state/claude/sound`.

**Injectable seams** (so scripts are unit-testable, mirroring `test/set-wallpaper.bats`): the scripts read `$AEROSPACE`, `$SKETCHYBAR`, `$AFPLAY` (default to the bare command names) and `$CLAUDE_ALERT_STATE` (default `$HOME/.local/state/claude`). Tests point these at stub binaries / temp dirs.

---

### Task 0: Preflight

- [ ] **Step 1: Confirm bats is installed**

Run: `command -v bats`
Expected: a path (e.g. `/opt/homebrew/bin/bats`). If missing: `brew install bats-core`.

---

### Task 1: Dispatcher script `bin/claude-workspace-alert`

**Files:**
- Create: `bin/claude-workspace-alert`
- Test: `test/claude-workspace-alert.bats`

- [ ] **Step 1: Write the failing test**

Create `test/claude-workspace-alert.bats`:

```bash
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
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `bats test/claude-workspace-alert.bats`
Expected: FAIL — every test errors (`$SUT` does not exist yet).

- [ ] **Step 3: Write the dispatcher**

Create `bin/claude-workspace-alert`:

```bash
#!/usr/bin/env bash
# claude-workspace-alert — surface which AeroSpace workspace a Claude Code
# session needs you in, via a sketchybar corner dot + a sound. Invoked by
# Claude Code hooks; reads the hook JSON on stdin, first arg is the mode:
#
#   pin     SessionStart      → record this session's workspace
#   prompt  UserPromptSubmit  → refresh workspace, clear this session's alert
#   block   Notification      → mark blocked (permission/decision), sound
#   done    Stop              → mark turn-done (parked), soft sound
#   end     SessionEnd        → clear this session's state
#
# Best-effort: a missing aerospace/sketchybar/afplay must never break the hook.
set -u

mode="${1:-}"

STATE="${CLAUDE_ALERT_STATE:-$HOME/.local/state/claude}"
AEROSPACE="${AEROSPACE:-aerospace}"
SKETCHYBAR="${SKETCHYBAR:-sketchybar}"
AFPLAY="${AFPLAY:-afplay}"
SOUND_BLOCK="${CLAUDE_ALERT_SOUND_BLOCK:-/System/Library/Sounds/Submarine.aiff}"
SOUND_DONE="${CLAUDE_ALERT_SOUND_DONE:-/System/Library/Sounds/Tink.aiff}"

PIN_DIR="$STATE/pin"
ALERT_DIR="$STATE/alert"

JSON="$(cat)"
json_str() {  # $1 = key → first matching JSON string value (UUIDs only; safe)
  printf '%s' "$JSON" | sed -n 's/.*"'"$1"'"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -1
}
sid="$(json_str session_id)"
[ -n "$sid" ] || exit 0

mkdir -p "$PIN_DIR" "$ALERT_DIR" 2>/dev/null || true

focused_ws() { "$AEROSPACE" list-workspaces --focused 2>/dev/null; }
repaint()    { "$SKETCHYBAR" --trigger claude_alert >/dev/null 2>&1 || true; }

sound_on() {
  local f="$STATE/sound"
  [ -f "$f" ] && [ "$(cat "$f" 2>/dev/null)" = off ] && return 1
  return 0
}

RESOLVED_WS=""
write_alert() {  # $1 = block|done
  local ws; ws="$(cat "$PIN_DIR/$sid" 2>/dev/null || true)"
  [[ "$ws" =~ ^[1-9]$ ]] || ws="$(focused_ws)"
  [[ "$ws" =~ ^[1-9]$ ]] || return 0
  RESOLVED_WS="$ws"
  printf '%s\t%s\t%s\n' "$ws" "$1" "$(date +%s)" > "$ALERT_DIR/$sid"
}

play() {  # $1 = block|done
  sound_on || return 0
  [ -n "$RESOLVED_WS" ] && [ "$RESOLVED_WS" = "$(focused_ws)" ] && return 0
  case "$1" in
    block) "$AFPLAY" "$SOUND_BLOCK" >/dev/null 2>&1 & ;;
    done)  "$AFPLAY" -v 0.4 "$SOUND_DONE" >/dev/null 2>&1 & ;;
  esac
}

case "$mode" in
  pin)
    ws="$(focused_ws)"; [[ "$ws" =~ ^[1-9]$ ]] && printf '%s' "$ws" > "$PIN_DIR/$sid" ;;
  prompt)
    ws="$(focused_ws)"; [[ "$ws" =~ ^[1-9]$ ]] && printf '%s' "$ws" > "$PIN_DIR/$sid"
    rm -f "$ALERT_DIR/$sid"; repaint ;;
  block)
    write_alert block; play block; repaint ;;
  done)
    write_alert done; play done; repaint ;;
  end)
    rm -f "$PIN_DIR/$sid" "$ALERT_DIR/$sid"; repaint ;;
esac
exit 0
```

- [ ] **Step 4: Make it executable and run the tests**

Run: `chmod +x bin/claude-workspace-alert && bats test/claude-workspace-alert.bats`
Expected: PASS — all tests green.

- [ ] **Step 5: Commit**

```bash
git add bin/claude-workspace-alert test/claude-workspace-alert.bats
git commit -m "feat(claude-alerts): hook dispatcher for per-workspace block/done state

Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>"
```

---

### Task 2: Sound toggle `bin/claude-alert-sound`

**Files:**
- Create: `bin/claude-alert-sound`
- Test: `test/claude-alert-sound.bats`

- [ ] **Step 1: Write the failing test**

Create `test/claude-alert-sound.bats`:

```bash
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
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `bats test/claude-alert-sound.bats`
Expected: FAIL — `$SUT` does not exist.

- [ ] **Step 3: Write the toggle**

Create `bin/claude-alert-sound`:

```bash
#!/usr/bin/env bash
# claude-alert-sound — flip the Claude workspace-alert sound on/off.
#   claude-alert-sound          toggle and print the new state
#   claude-alert-sound status   print the current state, no change
set -u
STATE="${CLAUDE_ALERT_STATE:-$HOME/.local/state/claude}"
FILE="$STATE/sound"
mkdir -p "$STATE" 2>/dev/null || true

current() { [ -f "$FILE" ] && [ "$(cat "$FILE" 2>/dev/null)" = off ] && echo off || echo on; }

if [ "${1:-}" = status ]; then
  echo "Claude alert sound: $(current)"
  exit 0
fi

if [ "$(current)" = on ]; then printf 'off' > "$FILE"; else printf 'on' > "$FILE"; fi
echo "Claude alert sound: $(current)"
```

- [ ] **Step 4: Make it executable and run the tests**

Run: `chmod +x bin/claude-alert-sound && bats test/claude-alert-sound.bats`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add bin/claude-alert-sound test/claude-alert-sound.bats
git commit -m "feat(claude-alerts): claude-alert-sound on/off toggle

Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>"
```

---

### Task 3: Dot painter `sketchybar/plugins/claude_dots.sh`

**Files:**
- Create: `sketchybar/plugins/claude_dots.sh`
- Test: `test/claude-dots.bats`

- [ ] **Step 1: Write the failing test**

Create `test/claude-dots.bats`:

```bash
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
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `bats test/claude-dots.bats`
Expected: FAIL — `$SUT` does not exist.

- [ ] **Step 3: Write the painter**

Create `sketchybar/plugins/claude_dots.sh`:

```bash
#!/usr/bin/env bash
# claude_dots.sh — paint per-workspace Claude alert dots. Run by sketchybar on
# the claude_alert event (and on workspace change, to re-assert). Folds
# ~/.local/state/claude/alert/* into a per-workspace status (block beats done)
# and toggles each space.N.dot item.
source "$CONFIG_DIR/colors.sh" 2>/dev/null || true
STATE="${CLAUDE_ALERT_STATE:-$HOME/.local/state/claude}"
SKETCHYBAR="${SKETCHYBAR:-sketchybar}"
ALERT_DIR="$STATE/alert"
RED="${RED:-0xffed8796}"
GREEN="${GREEN:-0xffa6da95}"

declare -A dot
if [ -d "$ALERT_DIR" ]; then
  for f in "$ALERT_DIR"/*; do
    [ -e "$f" ] || continue
    IFS=$'\t' read -r ws st _ < "$f" || continue
    [[ "$ws" =~ ^[1-9]$ ]] || continue
    if [ "$st" = block ]; then dot[$ws]=block
    elif [ "${dot[$ws]:-}" != block ]; then dot[$ws]=done; fi
  done
fi

for sid in 1 2 3 4 5 6 7 8 9; do
  case "${dot[$sid]:-}" in
    block) "$SKETCHYBAR" --set space.$sid.dot icon.drawing=on icon.color=$RED ;;
    done)  "$SKETCHYBAR" --set space.$sid.dot icon.drawing=on icon.color=$GREEN ;;
    *)     "$SKETCHYBAR" --set space.$sid.dot icon.drawing=off ;;
  esac
done
```

- [ ] **Step 4: Make it executable and run the tests**

Run: `chmod +x sketchybar/plugins/claude_dots.sh && bats test/claude-dots.bats`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add sketchybar/plugins/claude_dots.sh test/claude-dots.bats
git commit -m "feat(claude-alerts): sketchybar painter for per-workspace alert dots

Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>"
```

---

### Task 4: Wire the dots into `sketchybar/sketchybarrc`

**Files:**
- Modify: `sketchybar/sketchybarrc` (event at ~line 49; dot item inside the `for sid` loop at ~line 68; subscriber after `spaces_dummy` at ~line 96; initial trigger at end)

- [ ] **Step 1: Add the `claude_alert` event**

After the line `sketchybar --add event display_change` (~line 49), add:

```bash
sketchybar --add event claude_alert
```

- [ ] **Step 2: Add a dot item to each space, inside the existing loop**

In the `for sid in 1 2 3 4 5 6 7 8 9; do` loop, **before** the existing `sketchybar --add item space.$sid left \` line, insert the dot item so it sits just left of its pill (hidden until the painter turns it on; collapses to ~0 width when hidden, so it does not disturb layout):

```bash
  sketchybar --add item space.$sid.dot left \
             --set space.$sid.dot \
                   icon="●" \
                   icon.font="$FONT:Bold:8.0" \
                   icon.color=$RED \
                   icon.padding_left=0 \
                   icon.padding_right=0 \
                   icon.drawing=off \
                   label.drawing=off \
                   background.drawing=off \
                   padding_left=0 \
                   padding_right=0 \
                   y_offset=-7
```

- [ ] **Step 3: Add the `claude_dots` subscriber item**

After the `spaces_dummy` block (after its `--subscribe spaces_dummy ...` line, ~line 96), add:

```bash
# Claude alert dots — repaint the per-workspace notification dots when a Claude
# Code hook fires claude_alert (also on workspace switch, to re-assert on reload).
sketchybar --add item claude_dots left \
           --set claude_dots \
                 width=0 \
                 updates=on \
                 background.drawing=off \
                 icon.drawing=off \
                 label.drawing=off \
                 script="$PLUGIN_DIR/claude_dots.sh" \
           --subscribe claude_dots claude_alert aerospace_workspace_change
```

- [ ] **Step 4: Paint the initial state**

At the very end of `sketchybarrc` (after the final `sketchybar --update` if present, else as the last line), add:

```bash
sketchybar --trigger claude_alert
```

- [ ] **Step 5: Syntax-check, reload, and visually verify**

Run: `bash -n sketchybar/sketchybarrc && echo OK`
Expected: `OK`.

Reload the bar: `sketchybar --reload` (the repo's normal reload path).

Manually drive a dot on without touching Claude:
```bash
mkdir -p ~/.local/state/claude/alert
printf '3\tblock\t0\n' > ~/.local/state/claude/alert/manual-test
sketchybar --trigger claude_alert
```
Expected: a small **red** dot appears at workspace 3's pill (bottom-left area). Then:
```bash
printf '3\tdone\t0\n' > ~/.local/state/claude/alert/manual-test
sketchybar --trigger claude_alert
```
Expected: the dot turns **green**. Clean up:
```bash
rm ~/.local/state/claude/alert/manual-test
sketchybar --trigger claude_alert
```
Expected: the dot disappears.

- [ ] **Step 6: Tune the dot position (visual)**

If the dot doesn't sit in the bottom-left corner, adjust `y_offset` (more negative = lower) in Step 2. If the pill visibly jumps right when the dot appears and that bothers you, change the dot's `padding_right=0` to a small negative value (e.g. `-10`) so it overlaps the pill's left edge instead of nudging it. Re-run Step 5's manual check after each tweak.

- [ ] **Step 7: Commit**

```bash
git add sketchybar/sketchybarrc
git commit -m "feat(claude-alerts): wire per-workspace alert dots into sketchybar

Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>"
```

---

### Task 5: Symlink the scripts via `install.sh`

**Files:**
- Modify: `install.sh` (after the `capture-workspace` symlink block, ~line 82)

- [ ] **Step 1: Add the symlink lines**

After the line `link "$DOTFILES/bin/capture-workspace"      "$HOME/.local/bin/capture-workspace"` (~line 82), add:

```bash
chmod +x "$DOTFILES/bin/claude-workspace-alert" "$DOTFILES/bin/claude-alert-sound"
link "$DOTFILES/bin/claude-workspace-alert" "$HOME/.local/bin/claude-workspace-alert"
link "$DOTFILES/bin/claude-alert-sound"     "$HOME/.local/bin/claude-alert-sound"
```

- [ ] **Step 2: Run the installer and verify the symlinks**

Run: `./install.sh && ls -l ~/.local/bin/claude-workspace-alert ~/.local/bin/claude-alert-sound`
Expected: both are symlinks pointing into `…/dotfiles/bin/`. `install.sh` is idempotent, so re-running is safe.

- [ ] **Step 3: Commit**

```bash
git add install.sh
git commit -m "feat(claude-alerts): symlink claude-workspace-alert + claude-alert-sound

Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>"
```

---

### Task 6: Register the hooks in `~/.claude/settings.json`

**Files:**
- Modify: `~/.claude/settings.json` (outside the repo; CLAUDE.md permits direct writes to `~/.claude/**`). No git commit.

- [ ] **Step 1: Add the `hooks` block**

The file currently has no `hooks` key. Add this top-level key (sibling of `env`, `statusLine`, etc.), preserving every existing key:

```json
"hooks": {
  "SessionStart":     [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/claude-workspace-alert pin" }] }],
  "UserPromptSubmit": [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/claude-workspace-alert prompt" }] }],
  "Notification":     [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/claude-workspace-alert block" }] }],
  "Stop":             [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/claude-workspace-alert done" }] }],
  "SessionEnd":       [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/claude-workspace-alert end" }] }]
}
```

- [ ] **Step 2: Verify the JSON is valid**

Run: `python3 -c "import json; json.load(open('$HOME/.claude/settings.json')); print('valid')"`
Expected: `valid`.

- [ ] **Step 3: Verify the hook fires end-to-end via the real symlinked path**

Simulate what Claude Code does — pipe a hook payload to the installed script:
```bash
printf '{"session_id":"verify-1","hook_event_name":"SessionStart"}' | ~/.local/bin/claude-workspace-alert pin
cat ~/.local/state/claude/pin/verify-1   # → your currently-focused workspace number
printf '{"session_id":"verify-1"}' | ~/.local/bin/claude-workspace-alert block
cat ~/.local/state/claude/alert/verify-1 # → "<ws>\tblock\t<epoch>"
```
Expected: the pin file holds the focused workspace; the alert file holds a `block` line; a dot lights that workspace. Clean up:
```bash
printf '{"session_id":"verify-1"}' | ~/.local/bin/claude-workspace-alert end
```

---

### Task 7: End-to-end live verification + BACKLOG

- [ ] **Step 1: Run the full test suite**

Run: `bats test/claude-workspace-alert.bats test/claude-alert-sound.bats test/claude-dots.bats`
Expected: all PASS.

- [ ] **Step 2: Real two-session smoke test**

1. Open a Ghostty window in workspace 2 and another in workspace 3; run `claude` in each.
2. In the workspace-3 session, run a command that needs approval (e.g. something not on your allowlist) so Claude raises a permission prompt. While you sit on workspace 2: workspace 3's pill should grow a **red** dot and the Submarine sound should play.
3. `alt-3`, approve, send a follow-up message → the red dot clears.
4. Let a session finish a turn and sit idle → its pill shows a **green** dot with the soft Tink.
5. `claude-alert-sound` (toggle off), repeat step 2 → dot only, no sound. Toggle back on.

- [ ] **Step 3: Update BACKLOG.md**

Add a shipped entry under the relevant Stage-6 desktop-UX section noting the per-workspace Claude alert dots are live (mirror the format of existing shipped entries). 

Run: `git add BACKLOG.md && git commit -m "docs(claude-alerts): mark workspace alert dots shipped in BACKLOG

Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>"`

- [ ] **Step 4: Finish the branch**

Use the superpowers:finishing-a-development-branch skill to decide how to integrate (merge / PR / cleanup) per the repo's local-only workflow.

---

## Self-Review notes

- **Spec coverage:** dispatcher modes (Task 1) ↔ spec §Components.1; toggle (Task 2) ↔ §Components.2; painter (Task 3) ↔ §Components.4; sketchybar wiring (Task 4) ↔ §Components.3; install (Task 5) ↔ §Components.6; hooks (Task 6) ↔ §Components.5; verification (Task 7) ↔ §Verification. Focus-suppression, sound-toggle, and block>done precedence are each covered by a dedicated test.
- **Deviation from spec:** the spec sketched the dot logic as a tail appended to `spaces.sh`; this plan extracts it into its own `claude_dots.sh` painter on a dedicated `claude_alert` subscriber item. Same behavior, better isolation (spaces.sh stays focused on pills) and independently testable. Net improvement, intent preserved.
- **State format consistency:** `WS⇥STATE⇥EPOCH` is written by `write_alert` (Task 1) and parsed identically by `claude_dots.sh` (Task 3) and the Task-3 tests.
- **Naming consistency:** event `claude_alert`, items `space.N.dot` + `claude_dots`, state dirs `pin/`/`alert/`, toggle file `sound` — identical across Tasks 1, 3, 4, 6.
