# dotfiles — Centralized Claude session console

> **Working directory:** `~/dotfiles` · **Status:** design approved — ready for
> implementation plan · **Date:** 2026-06-07
>
> A single surface to **see every running Claude Code session** and **act on
> the ones that need you** — especially granting permissions — without hunting
> through AeroSpace workspaces. Built in two stages: **A (status) → B (approve
> in place)**.

---

## The itch

You run Claude sessions across several AeroSpace workspaces. Checking *which*
one has finished, or is sitting on a permission/decision, means cycling through
workspaces. The colored workspace-pill borders were the first attempt and
**aren't doing the job** (too subtle, fragile, and can't even represent your
new workspace 10). The real want: **centralized control** — one glance, one
action, from anywhere.

This started as "can we mod **Atoll** (the notch app) to do it?" — and the
answer landed at **no, not worth it**: forking a big SwiftUI app (self-signing,
losing auto-updates, re-merging upstream forever) just duplicates a surface you
already own at the top of the screen.

## What already exists (≈80% of the "status" half)

| Piece | What it does |
|---|---|
| Claude hooks → `claude-workspace-alert` | SessionStart/UserPromptSubmit/Notification/Stop/SessionEnd already fire into a script |
| `~/.local/state/claude/{pin,alert}/` | per-session workspace + block/done state on disk |
| `claude_dots.sh` | sketchybar plugin that recolors workspace pills (red/green) |
| `workspace-overview.swift` (⌥↑) | Mission-Control grid; click / 1–9 to `aerospace workspace N` |
| overlay patterns | `wallpaper-picker`, `doc-overlay`, `palette-picker` — themed native overlays you build routinely |

So the genuinely missing pieces are only: **(1) richer detail** (which session,
what it's waiting on, how long) and **(2) acting on it from one place**.

## Decisions locked

- **No Atoll fork.** Wrong effort/leverage trade.
- **Staged A → B.** Status console first (reversible, fast, reuses what
  exists), prove the surface, *then* layer in-place approve/deny.
- **Console shape:** a **dedicated session list** keyed on **`alt-c`** (not the
  ⌥↑ grid) — best fit for per-session rows + the pending command + (Phase B)
  approve/deny. The renderer is **pluggable over the shared `sessions/*.json`**:
  ship a **terminal TUI first** (lightest, runnable anywhere, easy to iterate,
  can sit open as a live dashboard), then add the native themed overlay as a
  thin re-skin — both read the same state, so neither is throwaway.
- **Rests only on primitives already proven here** — command hooks + state
  files + polling, exactly like the current `claude-workspace-alert`. Not
  betting on unverified extras (HTTP hooks, etc.).

## Feasibility verdict — the qualitative change is real

The make-or-break question was: *can an external surface approve a permission
for a session running in another terminal?* **Yes** — via a `PreToolUse` hook
(the same kind of command hook the dots already use), confirmed against Claude
Code v2.1.x docs **and** matching your own `debug.log`:

> A `PreToolUse` hook runs **before** any tool. It's a subprocess, so it can
> write "session 7 wants to run `git push`" to a file, **block while it polls**
> for a decision your console writes back, then return `allow` / `deny` / `ask`.
> While it waits, that Claude session simply pauses. **That turns every
> permission prompt into something you answer from one place.**

**Three caveats that shape the design (not blockers):**

1. **Blocking has a timeout.** If you walk away the tool is eventually killed.
   → The hook **self-times-out early and returns `ask`**, which falls through to
   the normal in-terminal prompt — so nothing is ever lost; the console is just
   the *fast* path.
2. **Don't intercept everything.** You don't want every `Read`/`Grep` freezing
   on your click. → Only divert *would-prompt* tools (Bash/Write/Edit/WebFetch/
   MCP…); safe reads sail straight through.
3. **Subagents are separate sessions** (own `session_id`). → A Task-tool agent
   just shows as its own row. Minor.

---

## Section 1 — the engine (shared by A and B)

**One state file per session**, replacing the fragile per-workspace fold:

```
~/.local/state/claude/sessions/<session_id>.json
  { workspace: 7, project: "myproject", cwd: "...",
    status: "working" | "needs-you" | "done",
    pending: { tool: "Bash", command: "git push origin main" },  # when needs-you
    updated: <epoch> }
```

The hooks evolve `claude-workspace-alert` into a richer session-state writer
(keeping the existing sound logic). The one new piece is a `PreToolUse` hook —
it's what lets the console show *what* a session is stuck on, not just *that* it
is:

| Hook event | What it records |
|---|---|
| SessionStart | create record — workspace, project, `status=working` |
| UserPromptSubmit | `status=working`, clear `pending`, refresh workspace |
| **PreToolUse** *(new)* | for a *would-prompt* tool: **stash** `tool`+`command`. Safe reads return instantly, untouched. |
| Notification (`permission_prompt`) | flip `status=needs-you`, copy stashed `tool`+`command` into `pending`, play sound |
| Stop | `status=done` |
| SessionEnd | delete the record |

**Two clever bits:**

- **Accurate "what it's blocked on", no false positives.** `PreToolUse` only
  *stashes* the command; the generic `Notification` (which fires only on a
  *real* prompt) is what flips the row to **needs-you** and pulls that command
  into view. `session_id` ties them together → "Workspace 7 · myproject · waiting
  on `git push origin main`".
- **The A→B seam is one function.** Phase A: the `PreToolUse` hook records and
  returns. Phase B: add a poll-loop to that *same hook* — wait for the console's
  decision, return `allow`/`deny`, self-time-out to `ask`. Same hook, same data.
  B is an upgrade, not a rewrite.

This also fixes the dots' failings: per-session records (not a brittle
per-workspace fold), handles workspace 10+, and a louder surface than border
tints.

---

## Section 2 — the surfaces

**Passive indicator** (replaces the too-subtle pills): a sketchybar item near
the workspace pills — e.g. `󰚩 2` — colored when any session needs you, dim/empty
when none do; **click → opens the `alt-c` console**. Louder and clearer than a
border tint, and it survives workspace 10+.

**The console — a dedicated session list, `alt-c`** (free key; mnemonic *C =
Claude*; sits with `alt-w`/`alt-g`/`alt-up`). The renderer is pluggable over the
shared `sessions/*.json` state, sorted **needs-you → working → done**, one row
per session. Two interchangeable front-ends, same data:

- **Terminal TUI (ship first).** `bin/claude-console` renders/refreshes the list
  in a terminal — lightest to build and iterate, runnable from any shell, and
  can sit open as a live dashboard pane.
- **Native overlay (follow-on re-skin).** A borderless themed `NSPanel`
  (near-twin of `bin/wallpaper-picker.swift`), popped globally by `alt-c`,
  themed from the live palette. Nicer glance, identical content.

Both render the same rows:

```
  claude sessions            (alt-c)
  ──────────────────────────────────
  ● 7  myproject        needs you
       └ Bash: git push origin main
  ● 3  CORPS Report    needs you
       └ Write: report.sql
  ○ 1  Dots           working…
  ✓ 5  Legislative     done
  ──────────────────────────────────
  ↵ jump   a approve   d deny   esc
```

- **Phase A keys:** ↑/↓ select, **↵ / click → `aerospace workspace N`** (jump,
  reusing the overview's jump logic), esc closes.
- **Phase B keys:** **`a` approve / `d` deny** the selected needs-you row →
  writes the decision file the blocking `PreToolUse` hook is polling for.
- Auto-dismiss on focus loss / outside click (same pattern as
  `workspace-overview.swift`).

## Phase split

- **Phase A (status):** state-file engine + `PreToolUse` stash + Notification
  flip + the sketchybar indicator + the console (terminal TUI first, native
  `alt-c` overlay as a cheap re-skin) with **Jump**. No blocking — zero behavior
  change to how sessions run.
- **Phase B (approve in place):** upgrade the `PreToolUse` hook to block/poll;
  add **Approve / Deny** to the console; self-time-out → `ask` fall-through.

## Resolved defaults *(adjustable on review)*

- **Sounds:** keep the existing Submarine (needs-you) / Tink (done) cues and the
  `~/.local/state/claude/sound` on/off toggle — unchanged.
- **Phase B — which tools divert to the console:** `Bash`, `Write`, `Edit`,
  `NotebookEdit`, `WebFetch`, and MCP tools (`mcp__*`). Read-only tools (`Read`,
  `Grep`, `Glob`, `LS`, `TodoWrite`) never divert.
- **Phase B — self-timeout:** ~**280s**, comfortably under the hook timeout, then
  return `ask` so the session falls back to its own terminal prompt. Never a
  silent hard-deny.

## Files touched

| File | Phase | Change |
|---|---|---|
| `bin/claude-workspace-alert` → `claude-session-state` | A | rewrite to per-session JSON records; add a `pre` (PreToolUse stash) mode; keep sounds |
| `~/.claude/settings.json` | A | add `PreToolUse` hook; keep existing hook wiring |
| `bin/claude-console` (new) | A | terminal TUI: render `sessions/*.json`, select + jump |
| `bin/claude-console.swift` (new) | A.5 | optional native overlay re-skin (twin of `wallpaper-picker.swift`) |
| `sketchybar/plugins/claude_sessions.sh` (new) | A | the needs-you count indicator |
| `sketchybar/sketchybarrc` | A | add the indicator item; retire/replace `claude_dots` |
| `aerospace/aerospace.toml` | A | `alt-c` → `claude-console` (terminal popup, or direct for the overlay) |
| `install.sh` | A | chmod + symlink the new `bin/` scripts |
| `docs/keymap.md`, `CHEATSHEET.md` | A | document `alt-c` |
| `bin/claude-session-state` | B | add the blocking poll-loop + decision read |
| `bin/claude-console` (+`.swift`) | B | add `a`/`d` approve/deny → write decision file |

## Verification

- **A:** start sessions in 2–3 workspaces; one hits a permission prompt → its
  row flips to **needs-you** with the right command; the sketchybar count shows
  `1`; `alt-c` lists all sessions; ↵ jumps to the blocked one; Stop → **done**;
  SessionEnd → row vanishes. Workspace 10 represents correctly.
- **B:** a blocked session pauses at the tool; `alt-c` → `a` approves and the
  tool runs; `d` denies and Claude sees the reason; walking away ~280s falls
  through to the in-terminal prompt (nothing lost).

## Next step

This spec is approved in shape. On your sign-off it moves to an implementation
plan (`writing-plans`), built **Phase A first**.
