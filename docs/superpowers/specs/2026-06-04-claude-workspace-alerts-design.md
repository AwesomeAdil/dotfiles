# Claude workspace alerts — notify when a thread needs you

Multiple Claude Code sessions run in parallel, each in its own AeroSpace
workspace. They constantly stop for permission prompts, decision points, or
just finish a turn and sit waiting. Today there is no way to tell *which*
workspace is blocked without visiting each one. This feature surfaces, the
instant it happens, a small notification dot on the blocked workspace's
sketchybar pill (plus a sound), so you can jump straight to the thread that
needs you (`alt-N`).

Event-driven off Claude Code's own hooks — no polling, no daemon. Hangs onto
the existing sketchybar space painter (`spaces.sh`) rather than building
anything parallel.

## Goal

A Claude session blocks → within a beat, that workspace's pill grows a small
**red dot** in its bottom-left corner and a sound plays → you `alt-N` to it,
deal with it, send your next message → the dot clears. A session that merely
*finishes its turn* and parks gets a **green dot** and a softer sound. The dot
is the signal the eye catches; the sound is the signal you catch without
looking at the bar.

## Non-goals

- **No polling / no daemon.** Claude Code hooks are the event source. They fire
  the instant a session blocks or finishes; a poller would only add latency and
  a process to babysit.
- **No new bar widget.** We reuse the existing per-space pills, not a separate
  "alerts" item. Lighting the actual workspace pill is more spatially intuitive
  than a `🔔 3 5`-style list elsewhere in the bar.
- **No pill recolor.** Considered tinting the whole pill red/green; rejected as
  too loud and as fighting the focused-MAUVE / inactive-CRUST scheme. A corner
  dot is calmer and unmistakable.
- **No cross-machine / remote awareness.** Local sessions on this Mac only.
- **No per-project scoping.** Hooks live in the *global* `~/.claude/settings.json`
  so every session everywhere is covered, which is the whole point.
- **No auto-commit of the feature code.** Per repo rule, new/edited files are
  left for the user to diff. (This *spec* is committed on its own, as the
  brainstorming flow requires.)

## Decision: event source

| Option | Verdict |
|--------|---------|
| **Claude Code hooks** (chosen) | `Notification`, `Stop`, `UserPromptSubmit`, `SessionStart`, `SessionEnd` give every state transition we need, on stdin as JSON, the instant it happens. Zero latency, no process to run. |
| Poll a daemon | No clean way to read "is this session blocked" externally; the hooks *are* that signal. Adds latency + a launchd job. Rejected. |
| Parse terminal scrollback | Fragile, racy, per-terminal. Rejected. |

The decisive hook is **`Notification`**, which Claude Code fires exactly when a
session needs permission or has been idle waiting on input — i.e. "this thread
is blocked." `Stop` covers "turn finished, parked."

## Decision: visual indicator

| Option | Verdict |
|--------|---------|
| **Corner dot item** (chosen) | A tiny circle item tucked under each pill's bottom-left corner via negative padding + downward `y_offset`, hidden until alerting. The pill's left edge is fixed regardless of app-glyph count, so the dot lands consistently; the right edge would drift. |
| Pill background recolor | Too loud; fights the focused/inactive color scheme. Rejected (one-line add later if more emphasis is ever wanted). |
| Nerd Font badge glyph in label | A single label has one color; can't tint just a badge char. The dot is a separate item with its own color. Rejected. |

## State model

Two state dirs under the existing `~/.local/state/claude/`:

- `pin/<session_id>` → the workspace number (`1`–`9`) the session lives in.
  Written at `SessionStart` and refreshed on every `UserPromptSubmit` (you are
  looking at that window when you type, so it self-corrects). Removed at
  `SessionEnd`.
- `alert/<session_id>` → one tab-separated line `WORKSPACE⇥STATE⇥EPOCH` where
  `STATE` is `block` or `done`. Exists only while the session is waiting on you.
  Removed at `UserPromptSubmit` and `SessionEnd`.

Splitting *pin* (lifetime of session) from *alert* (lifetime of a single wait)
keeps the "which workspace" answer available across turns while letting the
alert come and go.

Per-workspace status, computed by the painter: a workspace is **block** if any
of its sessions' alerts are `block`, else **done** if any are `done`, else
clear. `block` always wins (it needs action; `done` just needs a glance).

```
SessionStart      → write pin
UserPromptSubmit  → refresh pin, delete alert        (you addressed it)
Notification      → write alert=block,  sound (loud)
Stop              → write alert=done,   sound (soft)
SessionEnd        → delete pin + alert
```

Sound is **suppressed when the alerting workspace is the focused one** (you are
already there). `block` always beats `done` if a turn both pauses for
permission and then ends.

## Components

**1. Dispatcher — `bin/claude-workspace-alert`** (symlinked to `~/.local/bin`)

One script, all hooks call it. Reads the hook JSON from stdin (needs
`session_id`; `Notification` also has `message`). First arg is the mode:

| Mode | Called by | Does |
|------|-----------|------|
| `pin`   | SessionStart | write `pin/<id>` = focused workspace |
| `prompt`| UserPromptSubmit | refresh `pin/<id>`, delete `alert/<id>`, trigger repaint |
| `block` | Notification | write `alert/<id>` = `block`, sound, trigger repaint |
| `done`  | Stop | write `alert/<id>` = `done`, soft sound, trigger repaint |
| `end`   | SessionEnd | delete `pin/<id>` + `alert/<id>`, trigger repaint |

- Focused workspace via `aerospace list-workspaces --focused`.
- "Trigger repaint" = `sketchybar --trigger claude_alert`.
- Sound (block): `afplay /System/Library/Sounds/Submarine.aiff` (distinct,
  noticeable). Sound (done, soft): `afplay -v 0.4 /System/Library/Sounds/Tink.aiff`.
  Both gated on the toggle (below) and on focus-suppression. Sound paths are
  constants at the top of the script, easy to swap.
- All work is best-effort: missing `aerospace`/`sketchybar`/state dir must never
  break a hook (hooks should be invisible when the desktop tooling isn't
  running). `mkdir -p` the state dirs on first use.

**2. Sound toggle — `bin/claude-alert-sound`** (symlinked to `~/.local/bin`)

Flips `~/.local/state/claude/sound` between `on`/`off` (missing = `on`), prints
the new state. Optional later: bind to a key or a zsh alias; not wired by
default.

**3. sketchybar dot items — `sketchybar/sketchybarrc`**

- `sketchybar --add event claude_alert`.
- For each `sid` in 1..9, add `space.$sid.dot` **immediately before**
  `space.$sid` so negative padding tucks it under the pill's left edge:

  ```
  sketchybar --add item space.$sid.dot left \
    --set space.$sid.dot \
      icon.drawing=off label.drawing=off \
      background.drawing=off \
      background.color=$RED \
      background.height=8 background.corner_radius=4 \
      width=8 y_offset=-8 padding_left=0 padding_right=-8
  ```

  Hidden (`background.drawing=off`) until the painter turns it on. Exact
  `y_offset` / `padding_right` are **tuned visually** during build to sit in the
  bottom-left corner across pill widths.
- The dummy item that runs `spaces.sh` (currently subscribed to
  `aerospace_workspace_change` + `front_app_switched`) also subscribes to
  `claude_alert`.

**4. Painter — `sketchybar/plugins/spaces.sh`**

After the existing pill-painting loop, read `alert/*`, fold into per-workspace
status, and set each dot:

```bash
ALERT_DIR="$HOME/.local/state/claude/alert"
declare -A dot
if [ -d "$ALERT_DIR" ]; then
  for f in "$ALERT_DIR"/*; do
    [ -e "$f" ] || continue
    IFS=$'\t' read -r ws st _ < "$f"
    [[ "$ws" =~ ^[1-9]$ ]] || continue
    if [ "$st" = block ]; then dot[$ws]=block
    elif [ "${dot[$ws]:-}" != block ]; then dot[$ws]=done; fi
  done
fi
for sid in 1 2 3 4 5 6 7 8 9; do
  case "${dot[$sid]:-}" in
    block) sketchybar --set space.$sid.dot background.drawing=on background.color=$RED ;;
    done)  sketchybar --set space.$sid.dot background.drawing=on background.color=$GREEN ;;
    *)     sketchybar --set space.$sid.dot background.drawing=off ;;
  esac
done
```

`$RED`/`$GREEN` already exist in `colors.sh` (`0xffed8796` / `0xffa6da95`), so
the dots auto-follow `swap-palette`.

**5. Hooks — `~/.claude/settings.json`** (global)

```json
{
  "hooks": {
    "SessionStart":     [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/claude-workspace-alert pin" }] }],
    "UserPromptSubmit": [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/claude-workspace-alert prompt" }] }],
    "Notification":     [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/claude-workspace-alert block" }] }],
    "Stop":             [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/claude-workspace-alert done" }] }],
    "SessionEnd":       [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/claude-workspace-alert end" }] }]
  }
}
```

Merged into the existing (currently `{}`) hooks block — do not clobber other
keys. CLAUDE.md permits direct writes to `~/.claude/**`. The dispatcher must
exit 0 fast and never print to stdout in a way that interferes (hooks treat
stdout per event; we only need side effects).

**6. Installer — `install.sh`**

Symlink `bin/claude-workspace-alert` and `bin/claude-alert-sound` into
`~/.local/bin`, following the existing `capture-workspace` pattern.

## Repo layout

```
bin/claude-workspace-alert          # dispatcher (new)
bin/claude-alert-sound              # toggle (new)
sketchybar/sketchybarrc             # +claude_alert event, +space.N.dot items (edit)
sketchybar/plugins/spaces.sh        # +dot-painting tail (edit)
install.sh                          # +2 symlinks (edit)
~/.claude/settings.json             # +5 hooks (edit, outside repo)
~/.local/state/claude/{pin,alert}/  # runtime state (created on first use)
~/.local/state/claude/sound         # toggle flag (on/off)
```

## Data flow

```
Claude session blocks for permission
  └─ Notification hook → claude-workspace-alert block
       ├─ read pin/<id> → workspace N
       ├─ write alert/<id> = "N⇥block⇥<epoch>"
       ├─ focused != N ? afplay Submarine (if sound=on)
       └─ sketchybar --trigger claude_alert
            └─ spaces.sh → space.N.dot background.drawing=on color=RED
You alt-N to workspace N, type your reply
  └─ UserPromptSubmit hook → claude-workspace-alert prompt
       ├─ refresh pin/<id> = N
       ├─ rm alert/<id>
       └─ sketchybar --trigger claude_alert
            └─ spaces.sh → space.N.dot background.drawing=off
```

## Edge cases / safety

- **Window moved, no prompt since.** If you `alt-shift-N` a Claude window to a
  new workspace and it blocks before you next prompt, the dot lights the *old*
  workspace. Self-heals on your next message. Documented, accepted.
- **Multiple sessions, one workspace.** Status folds across sessions: the
  workspace shows `block` if any session blocks. The dot clears only when *that*
  session prompts; other waiting sessions keep it lit. Correct.
- **Focused workspace blocks.** Dot still shows (harmless — clears on your next
  prompt), but no sound (you're already there).
- **Desktop tooling absent.** If `aerospace`/`sketchybar` aren't running, every
  branch is a silent best-effort no-op; the hook still exits 0. Claude is never
  slowed or broken by a missing desktop.
- **Stale state after a crash.** Orphan `pin/`/`alert/` files just mean a stale
  dot; cleared on next paint once that workspace has no live alert, or on the
  next `SessionEnd`. A `SessionStart` could opportunistically prune alert files
  older than ~12h — deferred unless it bites.
- **Stop hook loop.** We never block or re-prompt from the hook (no exit-2, no
  stdout decision), so `stop_hook_active` looping is not a risk.
- **Sound spam.** Only `block` uses the full sound; `done` is quieter (`-v 0.4`)
  and both honor the toggle + focus-suppression.

## Verification

- Open two Ghostty windows in workspaces 2 and 3, run `claude` in each.
- In workspace 3's session, trigger a permission prompt (e.g. a command needing
  approval) → workspace 3's pill grows a red dot, Submarine sound plays (you're
  focused on 2, so it's audible).
- `alt-3`, approve, send a follow-up → red dot clears.
- Let a session finish a turn → green dot, soft Tink.
- `claude-alert-sound` → flips to `off`; repeat a block → dot only, no sound.
- `cat ~/.local/state/claude/alert/*` mid-block shows the expected line.
- Kill a session → its `pin`/`alert` files gone, dot cleared.

## Deferred enhancements

- Keybind / zsh alias for `claude-alert-sound`.
- `SessionStart` prune of alert files older than N hours.
- Distinct sounds per workspace, or a spoken/banner option.
- A bar-wide count of waiting workspaces as an optional complement.
- Click a dotted pill to jump to that workspace (sketchybar `click_script`).

## Open follow-ups (not blocking)

- **Bring `~/.claude/settings.json` under repo management?** It isn't symlinked
  today and `settings.local.json` (permissions, ~30 KB) is local. Tracking just
  the hooks half would version-control this wiring; deferred to a separate
  decision so this feature isn't gated on dotfiles-layout choices.

## BACKLOG updates

Add a shipped/active entry once built (mirrors how other Stage-6 desktop UX
features are tracked).
