# dotfiles — Claude Session Console, Phase A Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the read-only "status" half of the centralized Claude session console — one place to see every running Claude Code session, what each is blocked on, and jump to it — with zero change to how sessions run.

**Architecture:** Claude Code hooks write one JSON record per session under `~/.local/state/claude/sessions/<id>.json` (evolving the existing `bin/claude-workspace-alert`). A terminal command `bin/claude-console` renders those records (needs-you first) and jumps via `aerospace workspace N` on Enter. A sketchybar item shows a needs-you count. No blocking, no approve/deny — that's Phase B.

**Tech Stack:** bash 3.2 (macOS stock), `jq`, `fzf`, `aerospace` CLI, sketchybar, `bats` for tests.

**Spec:** `docs/superpowers/specs/2026-06-07-claude-session-console-design.md`

**Conventions for this repo (read before starting):**
- Local-only repo, shared dirty working tree across parallel sessions → **stage only the exact files each task names; never `git add -A`.**
- Work on a branch: `git switch -c feat/claude-session-console` before Task 1.
- Implementation decisions locked for Phase A: keep the script filename `bin/claude-workspace-alert` (it's already wired into hooks/install/tests — renaming is deferred to avoid churn); the `alt-c` global popup is the last, best-effort task (the console is fully usable as a plain terminal command without it).

---

## File Structure

| File | Responsibility |
|---|---|
| `bin/claude-workspace-alert` | (rewrite) hook entrypoint; maintains per-session JSON records |
| `test/claude-workspace-alert.bats` | (rewrite) hermetic tests for the record lifecycle |
| `~/.claude/settings.json` | (modify) add `PreToolUse` hook; repoint modes to new names |
| `bin/claude-console` | (new) terminal renderer + jump |
| `bin/claude-console-popup` | (new, best-effort) open `claude-console` in a Ghostty window for `alt-c` |
| `sketchybar/plugins/claude_sessions.sh` | (new) needs-you count indicator |
| `sketchybar/sketchybarrc` | (modify) add the indicator item + event; retire `claude_dots` |
| `aerospace/aerospace.toml` | (modify) `alt-c` binding |
| `install.sh` | (modify) chmod + symlink the new `bin/` scripts |
| `docs/keymap.md`, `CHEATSHEET.md` | (modify) document `alt-c` |

---

### Task 0: Branch

- [ ] **Step 1: Create the feature branch**

Run:
```bash
cd ~/dotfiles && git switch -c feat/claude-session-console
```
Expected: `Switched to a new branch 'feat/claude-session-console'`

---

### Task 1: Session-state engine (the heart)

**Files:**
- Rewrite: `bin/claude-workspace-alert`
- Rewrite test: `test/claude-workspace-alert.bats`

- [ ] **Step 1: Write the failing tests**

Replace `test/claude-workspace-alert.bats` with:

```bash
#!/usr/bin/env bats
# Hermetic tests for the per-session record engine. aerospace/afplay/sketchybar
# are stubbed via env so nothing touches the real system.

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  SUT="$REPO/bin/claude-workspace-alert"
  STATE="$BATS_TEST_TMPDIR/state"
  SESS="$STATE/sessions"
  export CLAUDE_ALERT_STATE="$STATE"
  export AEROSPACE="$BATS_TEST_TMPDIR/fake-aerospace"   # always reports ws 7
  export SKETCHYBAR=true
  export AFPLAY=true
  printf '#!/usr/bin/env bash\necho 7\n' > "$AEROSPACE"
  chmod +x "$AEROSPACE"
}

# fire a hook: $1=mode, $2=json-on-stdin
fire() { printf '%s' "$2" | "$SUT" "$1"; }

rec() { jq -r "$2" "$SESS/$1.json"; }   # $1=sid $2=jq-filter

@test "start creates a working record pinned to the focused workspace" {
  fire start '{"session_id":"s1","cwd":"/Users/x/dev/myproject","hook_event_name":"SessionStart"}'
  [ -f "$SESS/s1.json" ]
  [ "$(rec s1 '.status')" = "working" ]
  [ "$(rec s1 '.workspace')" = "7" ]
  [ "$(rec s1 '.project')" = "myproject" ]
}

@test "PreToolUse stashes a would-prompt tool but does not change status" {
  fire start  '{"session_id":"s1","cwd":"/Users/x/dev/myproject"}'
  fire pre     '{"session_id":"s1","tool_name":"Bash","tool_input":{"command":"git push origin main"}}'
  [ "$(rec s1 '.status')" = "working" ]
  [ "$(rec s1 '.stash.tool')" = "Bash" ]
  [ "$(rec s1 '.stash.command')" = "git push origin main" ]
}

@test "PreToolUse ignores read-only tools" {
  fire start '{"session_id":"s1","cwd":"/Users/x"}'
  fire pre    '{"session_id":"s1","tool_name":"Read","tool_input":{"file_path":"/etc/hosts"}}'
  [ "$(rec s1 '.stash')" = "null" ]
}

@test "Notification promotes the stash to pending and flips to needs-you" {
  fire start  '{"session_id":"s1","cwd":"/Users/x/dev/myproject"}'
  fire pre     '{"session_id":"s1","tool_name":"Bash","tool_input":{"command":"rm -rf build"}}'
  fire notify  '{"session_id":"s1"}'
  [ "$(rec s1 '.status')" = "needs-you" ]
  [ "$(rec s1 '.pending.tool')" = "Bash" ]
  [ "$(rec s1 '.pending.command')" = "rm -rf build" ]
}

@test "prompt clears pending and returns to working" {
  fire start  '{"session_id":"s1","cwd":"/Users/x"}'
  fire pre     '{"session_id":"s1","tool_name":"Bash","tool_input":{"command":"ls"}}'
  fire notify  '{"session_id":"s1"}'
  fire prompt  '{"session_id":"s1","cwd":"/Users/x"}'
  [ "$(rec s1 '.status')" = "working" ]
  [ "$(rec s1 '.pending')" = "null" ]
  [ "$(rec s1 '.stash')" = "null" ]
}

@test "stop marks done; end deletes the record" {
  fire start '{"session_id":"s1","cwd":"/Users/x"}'
  fire stop   '{"session_id":"s1"}'
  [ "$(rec s1 '.status')" = "done" ]
  fire end    '{"session_id":"s1"}'
  [ ! -f "$SESS/s1.json" ]
}

@test "long commands are sanitized to one truncated line" {
  fire start '{"session_id":"s1","cwd":"/Users/x"}'
  long="$(printf 'echo %0.sX' {1..200})"
  fire pre "$(jq -nc --arg c "$long" '{session_id:"s1",tool_name:"Bash",tool_input:{command:$c}}')"
  cmd="$(rec s1 '.stash.command')"
  [ "${#cmd}" -le 120 ]
  case "$cmd" in *...) : ;; *) false ;; esac
}

@test "missing session_id is a silent no-op" {
  run fire start '{"cwd":"/Users/x"}'
  [ "$status" -eq 0 ]
  [ -z "$(ls -A "$SESS" 2>/dev/null || true)" ]
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `bats test/claude-workspace-alert.bats`
Expected: FAIL (current script writes the old `pin/alert` format, not `sessions/*.json`).

- [ ] **Step 3: Rewrite the engine**

Replace `bin/claude-workspace-alert` with:

```bash
#!/usr/bin/env bash
# claude-workspace-alert — maintain one JSON record per Claude Code session at
# ~/.local/state/claude/sessions/<id>.json, so claude-console and the sketchybar
# indicator can show, in one place, which session needs you and what it's stuck
# on. Invoked by Claude Code hooks; reads hook JSON on stdin; arg 1 is the mode:
#
#   start   SessionStart      create record, status=working, pin workspace
#   prompt  UserPromptSubmit   status=working, clear pending+stash, refresh ws
#   pre     PreToolUse         stash tool+command IFF it's a would-prompt tool
#   notify  Notification       status=needs-you, promote stash->pending, sound
#   stop    Stop               status=done, soft sound
#   end     SessionEnd         delete record
#
# Best-effort: a missing jq/aerospace/afplay/sketchybar must never break a hook.
set -u

mode="${1:-}"
STATE="${CLAUDE_ALERT_STATE:-$HOME/.local/state/claude}"
SESS="$STATE/sessions"
AEROSPACE="${AEROSPACE:-aerospace}"
SKETCHYBAR="${SKETCHYBAR:-sketchybar}"
AFPLAY="${AFPLAY:-afplay}"
JQ="${JQ:-jq}"
SOUND_BLOCK="${CLAUDE_ALERT_SOUND_BLOCK:-/System/Library/Sounds/Submarine.aiff}"
SOUND_DONE="${CLAUDE_ALERT_SOUND_DONE:-/System/Library/Sounds/Tink.aiff}"

JSON="$(cat 2>/dev/null || true)"
command -v "$JQ" >/dev/null 2>&1 || exit 0   # no jq -> no-op; never break a hook

field() { printf '%s' "$JSON" | "$JQ" -r "$1 // empty" 2>/dev/null; }
sid="$(field '.session_id')"
[ -n "$sid" ] || exit 0
mkdir -p "$SESS" 2>/dev/null || true
REC="$SESS/$sid.json"
now="$(date +%s)"

focused_ws() { "$AEROSPACE" list-workspaces --focused 2>/dev/null; }
repaint()    { "$SKETCHYBAR" --trigger claude_sessions >/dev/null 2>&1 || true; }
recf()       { [ -f "$REC" ] && "$JQ" -r "$1 // empty" "$REC" 2>/dev/null || true; }

sound_on() {
  [ -f "$STATE/sound" ] && [ "$(cat "$STATE/sound" 2>/dev/null)" = off ] && return 1
  return 0
}

would_prompt() {
  case "$1" in
    Bash|Write|Edit|MultiEdit|NotebookEdit|WebFetch) return 0 ;;
    mcp__*) return 0 ;;
    *) return 1 ;;
  esac
}

summary() {  # one-line, truncated human summary of the about-to-run tool
  local tool="$1" cmd
  case "$tool" in
    Bash) cmd="$(field '.tool_input.command')" ;;
    Write|Edit|MultiEdit|NotebookEdit) cmd="$(field '.tool_input.file_path')" ;;
    WebFetch) cmd="$(field '.tool_input.url')" ;;
    *) cmd="" ;;
  esac
  cmd="$(printf '%s' "$cmd" | tr '\n\t' '  ')"
  [ "${#cmd}" -gt 120 ] && cmd="${cmd:0:117}..."
  printf '%s' "$cmd"
}

ensure_rec() {  # create a minimal record if one doesn't exist yet
  [ -f "$REC" ] && return 0
  "$JQ" -n --arg sid "$sid" --arg ws "$(focused_ws)" \
    --arg cwd "$(field '.cwd')" --arg project "$(basename "$(field '.cwd')" 2>/dev/null)" \
    --argjson now "$now" \
    '{session_id:$sid,workspace:$ws,cwd:$cwd,project:$project,status:"working",pending:null,stash:null,updated:$now}' \
    > "$REC"
}

update() {  # $1 = jq filter (has $now); remaining args passed to jq (e.g. --arg)
  local filter="$1"; shift
  ensure_rec
  "$JQ" --argjson now "$now" "$@" "$filter" "$REC" > "$REC.tmp" 2>/dev/null \
    && mv "$REC.tmp" "$REC" || rm -f "$REC.tmp"
}

play() {  # $1 = block|done — silent if you're already on that workspace
  sound_on || return 0
  local ws; ws="$(recf '.workspace')"
  [ -n "$ws" ] && [ "$ws" = "$(focused_ws)" ] && return 0
  case "$1" in
    block) "$AFPLAY" "$SOUND_BLOCK" >/dev/null 2>&1 & ;;
    done)  "$AFPLAY" -v 0.4 "$SOUND_DONE" >/dev/null 2>&1 & ;;
  esac
}

case "$mode" in
  start)
    "$JQ" -n --arg sid "$sid" --arg ws "$(focused_ws)" \
      --arg cwd "$(field '.cwd')" --arg project "$(basename "$(field '.cwd')" 2>/dev/null)" \
      --argjson now "$now" \
      '{session_id:$sid,workspace:$ws,cwd:$cwd,project:$project,status:"working",pending:null,stash:null,updated:$now}' \
      > "$REC"; repaint ;;
  prompt)
    update '.status="working" | .pending=null | .stash=null | .workspace=$ws | .updated=$now' \
      --arg ws "$(focused_ws)"; repaint ;;
  pre)
    tool="$(field '.tool_name')"
    would_prompt "$tool" || exit 0
    update '.stash={tool:$tool,command:$cmd} | .updated=$now' \
      --arg tool "$tool" --arg cmd "$(summary "$tool")" ;;
  notify)
    update '.status="needs-you" | .pending=(.stash // .pending) | .updated=$now'
    play block; repaint ;;
  stop)
    update '.status="done" | .pending=null | .stash=null | .updated=$now'
    play done; repaint ;;
  end)
    rm -f "$REC"; repaint ;;
esac
exit 0
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `bats test/claude-workspace-alert.bats`
Expected: PASS (all 8 tests).

- [ ] **Step 5: Commit**

```bash
git add bin/claude-workspace-alert test/claude-workspace-alert.bats
git commit -m "feat(claude-console): per-session JSON record engine"
```

---

### Task 2: Wire the hooks

**Files:**
- Modify: `~/.claude/settings.json` (the `hooks` block)

- [ ] **Step 1: Repoint the hook modes and add PreToolUse**

In `~/.claude/settings.json`, replace the `hooks` block so the modes match the new engine and a `PreToolUse` hook is added. Set it to exactly:

```json
  "hooks": {
    "SessionStart":     [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/claude-workspace-alert start" }] }],
    "UserPromptSubmit": [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/claude-workspace-alert prompt" }] }],
    "PreToolUse":       [{ "matcher": "*", "hooks": [{ "type": "command", "command": "$HOME/.local/bin/claude-workspace-alert pre" }] }],
    "Notification":     [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/claude-workspace-alert notify" }] }],
    "Stop":             [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/claude-workspace-alert stop" }] }],
    "SessionEnd":       [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/claude-workspace-alert end" }] }]
  }
```

The mode words (`start` / `prompt` / `pre` / `notify` / `stop` / `end`) match the engine's `case "$mode"` dispatch exactly.

- [ ] **Step 2: Validate the JSON**

Run: `jq . ~/.claude/settings.json >/dev/null && echo OK`
Expected: `OK`

- [ ] **Step 3: Smoke-test the live hook path**

Run:
```bash
printf '{"session_id":"smoke","cwd":"%s","hook_event_name":"SessionStart"}' "$PWD" \
  | ~/.local/bin/claude-workspace-alert start
jq . ~/.local/state/claude/sessions/smoke.json
printf '{"session_id":"smoke"}' | ~/.local/bin/claude-workspace-alert end
```
Expected: a record prints with `"status": "working"`, then the file is removed.

- [ ] **Step 4: Commit**

`~/.claude/settings.json` lives outside the repo (global), so there's nothing to commit here. Note the change in the PR description instead.

---

### Task 3: The terminal console

**Files:**
- Create: `bin/claude-console`

- [ ] **Step 1: Write the console**

Create `bin/claude-console`:

```bash
#!/usr/bin/env bash
# claude-console — one place to see every Claude Code session and jump to the
# one that needs you. Reads ~/.local/state/claude/sessions/*.json, lists them
# (needs-you first), and on <enter> runs `aerospace workspace N`. Run it in any
# terminal; bind it to a key via claude-console-popup.
set -euo pipefail
export PATH="${PATH:+$PATH:}$HOME/.local/bin:/opt/homebrew/bin"
STATE="${CLAUDE_ALERT_STATE:-$HOME/.local/state/claude}"
SESS="$STATE/sessions"

rows() {
  shopt -s nullglob
  local f status ws project pend icon sortk
  for f in "$SESS"/*.json; do
    status="$(jq -r '.status // "working"' "$f" 2>/dev/null || echo working)"
    ws="$(jq -r '.workspace // "?"' "$f")"
    project="$(jq -r '.project // "—"' "$f")"
    pend="$(jq -r '((.pending.tool // "")+" "+(.pending.command // ""))' "$f" | sed 's/^ *//;s/ *$//')"
    case "$status" in
      needs-you) icon="●"; sortk=0 ;;
      working)   icon="○"; sortk=1 ;;
      done)      icon="✓"; sortk=2 ;;
      *)         icon="·"; sortk=3 ;;
    esac
    # sortkey \t display \t workspace
    printf '%s\t%s %-2s %-14.14s %-9s %s\t%s\n' \
      "$sortk" "$icon" "$ws" "$project" "$status" "$pend" "$ws"
  done
}

mapfile -t lines < <(rows | sort -t"$(printf '\t')" -k1,1)
if [ "${#lines[@]}" -eq 0 ]; then echo "no active Claude sessions"; exit 0; fi

choice="$(printf '%s\n' "${lines[@]}" | cut -f2- \
  | fzf --delimiter="$(printf '\t')" --with-nth=1 \
        --prompt='claude ▸ ' --header='↵ jump · esc close' \
        --height=40% --reverse --no-multi || true)"
[ -n "$choice" ] || exit 0
ws="$(printf '%s' "$choice" | cut -f2)"
[ -n "$ws" ] && [ "$ws" != "?" ] && exec aerospace workspace "$ws"
```

- [ ] **Step 2: Make it executable and seed test data**

Run:
```bash
chmod +x bin/claude-console
S=~/.local/state/claude/sessions; mkdir -p "$S"
jq -n '{session_id:"a",workspace:"7",project:"myproject",status:"needs-you",pending:{tool:"Bash",command:"git push origin main"},stash:null,updated:0}' > "$S/a.json"
jq -n '{session_id:"b",workspace:"3",project:"CORPS",status:"working",pending:null,stash:null,updated:0}' > "$S/b.json"
```

- [ ] **Step 3: Run it and verify rendering + sort order**

Run: `./bin/claude-console`
Expected: an `fzf` list with the **needs-you** row (`● 7 myproject … git push origin main`) sorted above the working row. Press Esc to close (no jump). Pressing Enter on a row would run `aerospace workspace <N>` — try it if you like, then clean up:
```bash
rm -f ~/.local/state/claude/sessions/a.json ~/.local/state/claude/sessions/b.json
```

- [ ] **Step 4: Commit**

```bash
git add bin/claude-console
git commit -m "feat(claude-console): terminal renderer with jump-to-workspace"
```

---

### Task 4: Sketchybar needs-you indicator

**Files:**
- Create: `sketchybar/plugins/claude_sessions.sh`
- Modify: `sketchybar/sketchybarrc`

- [ ] **Step 1: Write the plugin**

Create `sketchybar/plugins/claude_sessions.sh`:

```bash
#!/usr/bin/env bash
# claude_sessions.sh — sketchybar item showing how many Claude Code sessions
# need you. Counts needs-you records; shows a colored glyph+count, hidden at 0.
# Subscribed to the claude_sessions event (fired by claude-workspace-alert) and
# refreshed on a routine.
source "$CONFIG_DIR/colors.sh" 2>/dev/null || true
STATE="${CLAUDE_ALERT_STATE:-$HOME/.local/state/claude}"
SESS="$STATE/sessions"
RED="${RED:-0xffed8796}"

n=0
if [ -d "$SESS" ]; then
  for f in "$SESS"/*.json; do
    [ -e "$f" ] || continue
    [ "$(jq -r '.status // empty' "$f" 2>/dev/null)" = needs-you ] && n=$((n + 1))
  done
fi

if [ "$n" -gt 0 ]; then
  sketchybar --set "$NAME" drawing=on label="$n" icon="󰚩" \
             icon.color="$RED" label.color="$RED"
else
  sketchybar --set "$NAME" drawing=off
fi
```

- [ ] **Step 2: Register the item in `sketchybarrc`**

In `sketchybar/sketchybarrc`, near the existing `claude_dots` item block (around line 108), **add** the event near the other `--add event` line and the item. First add the event (alongside `claude_alert`):

```bash
sketchybar --add event claude_sessions
```

Then add the item (place it where `claude_dots` was, left side):

```bash
sketchybar --add item claude_sessions left \
           --set claude_sessions \
                 icon="󰚩" \
                 icon.font="JetBrainsMono Nerd Font:Bold:14.0" \
                 label.font="JetBrainsMono Nerd Font:Bold:13.0" \
                 drawing=off \
                 click_script="$HOME/.local/bin/claude-console-popup" \
                 script="$PLUGIN_DIR/claude_sessions.sh" \
                 update_freq=5 \
           --subscribe claude_sessions claude_sessions
sketchybar --trigger claude_sessions
```

- [ ] **Step 3: Retire `claude_dots`**

Remove the old `claude_dots` item block (the `--add item claude_dots …` + its `--subscribe … claude_alert …`) from `sketchybarrc`. Leave `bin/claude_dots.sh` / its bats test on disk for now (untouched) — deleting them is a separate cleanup.

- [ ] **Step 4: Reload and verify**

Run:
```bash
chmod +x sketchybar/plugins/claude_sessions.sh
S=~/.local/state/claude/sessions; mkdir -p "$S"
jq -n '{status:"needs-you"}' > "$S/probe.json"
sketchybar --reload
```
Expected: a red `󰚩 1` appears in the bar. Then:
```bash
rm -f "$S/probe.json"; sketchybar --trigger claude_sessions
```
Expected: the indicator hides (count back to 0).

- [ ] **Step 5: Commit**

```bash
git add sketchybar/plugins/claude_sessions.sh sketchybar/sketchybarrc
git commit -m "feat(claude-console): sketchybar needs-you indicator, retire claude_dots"
```

---

### Task 5: `alt-c` popup (best-effort)

**Files:**
- Create: `bin/claude-console-popup`
- Modify: `aerospace/aerospace.toml`

- [ ] **Step 1: Write the popup launcher**

Create `bin/claude-console-popup` — opens `claude-console` in a small Ghostty window (AeroSpace's exec env is bare, so fix PATH):

```bash
#!/usr/bin/env bash
# claude-console-popup — open claude-console in a Ghostty window. Used by the
# alt-c keybind and the sketchybar item's click. Falls back to Terminal if the
# `ghostty` CLI isn't on PATH.
set -u
export PATH="${PATH:+$PATH:}$HOME/.local/bin:/opt/homebrew/bin"
CONSOLE="$HOME/.local/bin/claude-console"
if command -v ghostty >/dev/null 2>&1; then
  exec ghostty --title="claude sessions" -e "$CONSOLE"
fi
# Fallback: AppleScript a Terminal window running the console.
exec osascript -e "tell application \"Terminal\" to do script \"$CONSOLE\"" \
               -e 'tell application "Terminal" to activate'
```

- [ ] **Step 2: Add the keybind**

In `aerospace/aerospace.toml`, alongside the other overlay binds (near `alt-w`/`alt-g`/`alt-up`), add:

```toml
alt-c = 'exec-and-forget /Users/dillards/.local/bin/claude-console-popup'
```

- [ ] **Step 3: Make executable, reload AeroSpace, verify**

Run:
```bash
chmod +x bin/claude-console-popup
ln -sf "$PWD/bin/claude-console-popup" "$HOME/.local/bin/claude-console-popup"
aerospace reload-config
```
Then press **⌥C**. Expected: a Ghostty window opens showing the console list. If the Ghostty `-e` invocation misbehaves on your version, the console is still fully usable by running `claude-console` in any terminal — note the exact failure and adjust the `ghostty` line; do not block the rest of the plan on this.

- [ ] **Step 4: Commit**

```bash
git add bin/claude-console-popup aerospace/aerospace.toml
git commit -m "feat(claude-console): alt-c popup launcher"
```

---

### Task 6: Install wiring + docs

**Files:**
- Modify: `install.sh`, `docs/keymap.md`, `CHEATSHEET.md`

- [ ] **Step 1: Add symlinks to `install.sh`**

Next to the existing `bin/*` chmod + `link` lines (around line 45–48), add:

```bash
chmod +x "$DOTFILES/bin/claude-console" "$DOTFILES/bin/claude-console-popup"
link "$DOTFILES/bin/claude-console"        "$HOME/.local/bin/claude-console"
link "$DOTFILES/bin/claude-console-popup"  "$HOME/.local/bin/claude-console-popup"
```

- [ ] **Step 2: Run install.sh (idempotent) and verify the links**

Run: `./install.sh && ls -l ~/.local/bin/claude-console ~/.local/bin/claude-console-popup`
Expected: both are symlinks into `~/dotfiles/bin/`.

- [ ] **Step 3: Document `alt-c`**

In `docs/keymap.md`, add a row for `⌥C → claude session console` in the same table/section as `⌥W`/`⌥G`/`⌥↑`. In `CHEATSHEET.md`, add `⌥C` — "see all Claude sessions, jump to the one that needs you".

- [ ] **Step 4: Commit**

```bash
git add install.sh docs/keymap.md CHEATSHEET.md
git commit -m "chore(claude-console): install symlinks + document alt-c"
```

---

## End-to-end verification (Phase A done when all pass)

1. Open Claude sessions in **2–3 different AeroSpace workspaces** (include workspace 10).
2. In one, trigger a real permission prompt (e.g. ask it to run a git push). → that session's record flips to **needs-you** with the command; the sketchybar `󰚩` shows the count.
3. Run `claude-console` (or ⌥C) → all sessions listed, **needs-you first**, with the pending command shown. Enter jumps to that workspace.
4. Answer the prompt in-terminal; next user message → row returns to **working**.
5. Let a session finish a turn → **done**; quit it → row disappears.
6. Confirm a session in **workspace 10** renders correctly (the old dots couldn't).

## Self-review (done while writing)

- **Spec coverage:** engine + PreToolUse stash + Notification flip (Task 1), hook wiring (Task 2), terminal console + jump (Task 3), sketchybar indicator replacing pills (Task 4), `alt-c` (Task 5), install + docs (Task 6). All Phase-A spec items mapped. Phase B (blocking + approve/deny) intentionally excluded.
- **Naming consistency:** engine modes `start/prompt/pre/notify/stop/end` match the Task 2 hook args exactly (note the Stop arg is `stop`). Event name `claude_sessions` matches between the engine's `repaint()`, the plugin's `--subscribe`, and `--trigger`.
- **No placeholders:** every script is complete and runnable.

## Not in this plan (Phase B)

Blocking `PreToolUse` poll-loop, the decision file, and `a`/`d` approve/deny in the console — separate spec section, separate plan.
