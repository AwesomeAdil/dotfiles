# Window Manager Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace Amethyst with AeroSpace as the macOS tiling window manager, using a forward-compatible keymap so a future migration to yabai+skhd is mechanical.

**Architecture:** AeroSpace (i3-inspired, no animations, no SIP changes) installed via Homebrew Cask. Config lives in `aerospace/aerospace.toml`, symlinked via the existing idempotent `install.sh`. Keymap source-of-truth lives in `docs/keymap.md`; the TOML is derived from it. Amethyst stays installed (login item disabled) as a fallback throughout the 2-week trial.

**Tech Stack:** AeroSpace (Homebrew cask `nikitabobko/tap/aerospace`), TOML config, existing dotfiles `install.sh` symlink pattern, git tags for trial-state snapshots.

**Spec:** `docs/superpowers/specs/2026-05-15-window-manager-design.md`

---

## Task 1: Pre-flight — verify environment and install AeroSpace

**Files:** none yet (install only)

- [ ] **Step 1: Confirm clean starting state**

Run:

```bash
brew --version
ls /Applications/Amethyst.app/Contents/Info.plist
brew list --cask | grep -E 'amethyst|aerospace' || echo "no aerospace cask yet"
```

Expected:
- Homebrew prints a version.
- Amethyst plist exists (confirms current WM).
- Cask grep shows `amethyst` only (no `aerospace`).

If `aerospace` already appears, stop and ask the user — this plan assumes a fresh install.

- [ ] **Step 2: Tap and install AeroSpace**

Run:

```bash
brew install --cask nikitabobko/tap/aerospace
```

Expected: cask downloads, installs to `/Applications/AeroSpace.app`. No prompt for SIP / accessibility yet (those come at first launch).

- [ ] **Step 3: Verify the binary is on PATH**

Run:

```bash
which aerospace
aerospace --version
```

Expected: `/opt/homebrew/bin/aerospace` (or wherever Homebrew prefix points), version prints cleanly.

**Do NOT launch AeroSpace yet** — we want the config in place first so the first launch reads it.

- [ ] **Step 4: Commit nothing — install is system state, not repo state**

No commit. Proceed to Task 2.

---

## Task 2: Write the keymap source-of-truth doc

**Files:**
- Create: `docs/keymap.md`

- [ ] **Step 1: Write the keymap doc**

Create `docs/keymap.md` with exactly this content:

````markdown
# Window manager keymap

Source-of-truth for the WM keymap. Both AeroSpace's TOML and (if we ever
migrate) skhd's `.skhdrc` are hand-derived from this table.

**Modifier convention:** `alt` for focus/layout, `alt+shift` for move and
destructive actions.

| Action | Binding | Notes |
|---|---|---|
| Focus window left/down/up/right | `alt + h/j/k/l` | vim directions |
| Move/swap window left/down/up/right | `alt + shift + h/j/k/l` | "stronger" = add shift |
| Focus workspace 1..9 | `alt + 1..9` | |
| Move focused window to workspace 1..9 | `alt + shift + 1..9` | |
| Focus previous workspace | `alt + grave` | (`` ` `` key) |
| Toggle fullscreen | `alt + f` | |
| Toggle split orientation | `alt + e` | i3 convention |
| Toggle floating | `alt + shift + space` | |
| Close focused window | `alt + shift + q` | |
| Enter resize mode | `alt + r` | `h/j/k/l` resize, `esc/enter` exit |
| Reload WM config | `alt + shift + c` | i3 convention |

## Conflicts deliberately avoided

- `cmd+*` — heavy macOS / app overlap
- `alt+tab` — macOS app switcher
- `alt+space` solo — common Spotlight rebind target
- `ctrl+arrows` — Mission Control / Spaces

## Forward-compat note

Every binding above is expressible identically in AeroSpace TOML and skhd
`.skhdrc`. A future migration to yabai+skhd is a config-grammar rewrite, not
a re-learn of muscle memory.
````

- [ ] **Step 2: Commit**

```bash
git add docs/keymap.md
git commit -m "docs: WM keymap source of truth"
```

---

## Task 3: Write `aerospace/aerospace.toml`

**Files:**
- Create: `aerospace/aerospace.toml`

The strategy: start from AeroSpace's own default config (whatever the installed version ships) so the TOML schema is guaranteed current, then apply our keymap on top. This prevents "I wrote this from memory and the schema changed" bugs.

- [ ] **Step 1: Locate the bundled default config**

Run:

```bash
find /opt/homebrew -name 'default-config.toml' 2>/dev/null | grep -i aerospace
# fallback if Homebrew prefix differs:
find /usr/local -name 'default-config.toml' 2>/dev/null | grep -i aerospace
```

Expected: one path printed. If nothing prints, fall back to AeroSpace's repo: `https://github.com/nikitabobko/AeroSpace/blob/main/docs/config-examples/default-config.toml`.

- [ ] **Step 2: Copy it as the starting point**

```bash
mkdir -p aerospace
cp "$(find /opt/homebrew -name 'default-config.toml' | grep -i aerospace | head -1)" aerospace/aerospace.toml
```

Confirm the file exists and is non-empty:

```bash
wc -l aerospace/aerospace.toml
head -5 aerospace/aerospace.toml
```

Expected: more than 50 lines, opens with comments and `start-at-login` or similar.

- [ ] **Step 3: Edit `aerospace/aerospace.toml` to match our keymap**

Replace (or add) these settings. **If a setting already exists with a different value in the default config, overwrite it.** If a setting doesn't exist, add it.

Top-level settings:

```toml
# Run at login (we'll rely on AeroSpace's own login-item, not duplicate-launch)
start-at-login = true

# Disable AeroSpace's automatic normalization tweaks (predictable behavior)
enable-normalization-flatten-containers = true
enable-normalization-opposite-orientation-for-nested-containers = true

# Default layout
default-root-container-layout = 'tiles'
default-root-container-orientation = 'auto'

# Don't manage notification windows etc.
on-focus-changed = []
```

Gaps (per spec — small to start):

```toml
[gaps]
inner.horizontal = 8
inner.vertical = 8
outer.left = 8
outer.bottom = 8
outer.top = 8
outer.right = 8
```

Keymap (replace any default `[mode.main.binding]` block entirely with this):

```toml
[mode.main.binding]

# Focus
alt-h = 'focus left'
alt-j = 'focus down'
alt-k = 'focus up'
alt-l = 'focus right'

# Move / swap window
alt-shift-h = 'move left'
alt-shift-j = 'move down'
alt-shift-k = 'move up'
alt-shift-l = 'move right'

# Workspaces
alt-1 = 'workspace 1'
alt-2 = 'workspace 2'
alt-3 = 'workspace 3'
alt-4 = 'workspace 4'
alt-5 = 'workspace 5'
alt-6 = 'workspace 6'
alt-7 = 'workspace 7'
alt-8 = 'workspace 8'
alt-9 = 'workspace 9'

# Move window to workspace
alt-shift-1 = 'move-node-to-workspace 1'
alt-shift-2 = 'move-node-to-workspace 2'
alt-shift-3 = 'move-node-to-workspace 3'
alt-shift-4 = 'move-node-to-workspace 4'
alt-shift-5 = 'move-node-to-workspace 5'
alt-shift-6 = 'move-node-to-workspace 6'
alt-shift-7 = 'move-node-to-workspace 7'
alt-shift-8 = 'move-node-to-workspace 8'
alt-shift-9 = 'move-node-to-workspace 9'

# Previous workspace
alt-backtick = 'workspace-back-and-forth'

# Layout
alt-f = 'fullscreen'
alt-e = 'layout tiles horizontal vertical'
alt-shift-space = 'layout floating tiling'

# Window
alt-shift-q = 'close'

# Config
alt-shift-c = 'reload-config'

# Resize mode entry
alt-r = 'mode resize'
```

Resize sub-mode (add as a separate block):

```toml
[mode.resize.binding]
h = 'resize width -50'
j = 'resize height +50'
k = 'resize height -50'
l = 'resize width +50'
enter = 'mode main'
esc = 'mode main'
```

- [ ] **Step 4: Validate the TOML**

Run:

```bash
aerospace --check-config --config-path aerospace/aerospace.toml || \
  aerospace config check --config-path aerospace/aerospace.toml
```

Expected: no errors. (The exact subcommand varies by AeroSpace version. If both fail because the subcommand changed, run `aerospace --help` and use whatever validation flag is documented. If no validation subcommand exists in this version, skip this step — Task 5's first launch will surface any errors.)

- [ ] **Step 5: Commit**

```bash
git add aerospace/aerospace.toml
git commit -m "feat: aerospace.toml — i3-style keymap, Catppuccin-friendly gaps"
```

---

## Task 4: Wire the symlink into `install.sh`

**Files:**
- Modify: `install.sh` (add one line after the sketchybar symlink)

- [ ] **Step 1: Add the symlink line**

Edit `install.sh`. Add this line immediately after the existing sketchybar symlink (line 28):

```bash
link "$DOTFILES/aerospace/aerospace.toml" "$HOME/.config/aerospace/aerospace.toml"
```

After the edit, the symlink block should read:

```bash
link "$DOTFILES/ghostty/config"             "$HOME/.config/ghostty/config"
link "$DOTFILES/zsh/.zshrc"                 "$HOME/.zshrc"
link "$DOTFILES/starship/starship.toml"     "$HOME/.config/starship.toml"
link "$DOTFILES/git/.gitconfig"             "$HOME/.gitconfig"
link "$DOTFILES/sketchybar"                 "$HOME/.config/sketchybar"
link "$DOTFILES/aerospace/aerospace.toml"   "$HOME/.config/aerospace/aerospace.toml"
```

- [ ] **Step 2: Run install.sh**

```bash
./install.sh
```

Expected output includes:

```
✓ linked: /Users/dillards/.config/aerospace/aerospace.toml → /Users/dillards/dotfiles/aerospace/aerospace.toml
```

If a non-symlink file already exists at the destination, the installer backs it up automatically (look for the `→ backed up:` line).

- [ ] **Step 3: Verify the symlink**

```bash
ls -la ~/.config/aerospace/aerospace.toml
readlink ~/.config/aerospace/aerospace.toml
```

Expected: symlink pointing to `/Users/dillards/dotfiles/aerospace/aerospace.toml`.

- [ ] **Step 4: Commit**

```bash
git add install.sh
git commit -m "feat: install.sh — link aerospace.toml"
```

---

## Task 5: Quit Amethyst, launch AeroSpace, grant Accessibility

**Files:** none (system state)

- [ ] **Step 1: Quit Amethyst (do not uninstall)**

Click Amethyst's menu bar icon → Quit. Or from terminal:

```bash
osascript -e 'tell application "Amethyst" to quit'
```

Verify it's no longer running:

```bash
pgrep -x Amethyst && echo "STILL RUNNING — quit manually" || echo "OK quit"
```

Expected: "OK quit".

- [ ] **Step 2: Launch AeroSpace**

```bash
open -a AeroSpace
```

On first launch, AeroSpace prompts for **Accessibility** permission (required to move/focus windows). When the system dialog appears:

1. Click "Open System Settings"
2. Toggle AeroSpace on under Privacy & Security → Accessibility
3. AeroSpace may auto-restart, or quit/relaunch it once after granting permission

Verify the AeroSpace icon appears in the menu bar.

- [ ] **Step 3: Confirm AeroSpace is reading our config**

Open a fresh terminal window and try:

- Press `alt+1` — focus should switch to workspace 1 (if you have multiple workspaces with windows; otherwise no visible change but no error)
- Press `alt+shift+c` — config reload triggered; no error notification means TOML parsed cleanly

If AeroSpace shows an error notification on launch (red icon, syntax error popup), open `aerospace/aerospace.toml`, fix the indicated line, and run `alt+shift+c` (or quit + relaunch).

- [ ] **Step 4: No commit yet — Task 6 verifies the keymap first**

---

## Task 6: Smoke-test the keymap

**Files:** none — pure verification

Run through this checklist. Open ~4 terminal/Finder windows first so there's something to tile.

- [ ] **Step 1: Focus bindings**

| Action | Press | Expected |
|---|---|---|
| Focus left | `alt+h` | focus moves to the window to the left |
| Focus down | `alt+j` | focus moves down (or no-op if no neighbor) |
| Focus up | `alt+k` | focus moves up |
| Focus right | `alt+l` | focus moves to the right |

- [ ] **Step 2: Move bindings**

| Action | Press | Expected |
|---|---|---|
| Move window left | `alt+shift+h` | focused window swaps with its left neighbor |
| Move window right | `alt+shift+l` | focused window swaps with its right neighbor |

- [ ] **Step 3: Workspace bindings**

| Action | Press | Expected |
|---|---|---|
| Switch to workspace 2 | `alt+2` | workspace switches; original windows hidden |
| Switch back to workspace 1 | `alt+1` | original windows visible again |
| Move window to workspace 3 | `alt+shift+3` | focused window disappears (it's now on workspace 3) |
| Go to workspace 3 | `alt+3` | the moved window appears here |
| Previous workspace | `alt+grave` | back to the previous workspace |

- [ ] **Step 4: Layout bindings**

| Action | Press | Expected |
|---|---|---|
| Fullscreen | `alt+f` | focused window fills the screen; press again to restore |
| Split orientation | `alt+e` | tiling orientation flips horizontal ↔ vertical |
| Toggle floating | `alt+shift+space` | focused window pops out of the tile, draggable freely |
| Close window | `alt+shift+q` | focused window closes (only test on an expendable window!) |

- [ ] **Step 5: Resize mode**

| Action | Press | Expected |
|---|---|---|
| Enter resize mode | `alt+r` | (no visible mode indicator yet — sketchybar integration is the next session) |
| Shrink width | `h` (in resize mode) | focused window narrower |
| Grow height | `j` | focused window taller |
| Shrink height | `k` | focused window shorter |
| Grow width | `l` | focused window wider |
| Exit resize mode | `esc` or `enter` | back to main mode |

- [ ] **Step 6: Reload config**

Edit `aerospace/aerospace.toml`, change `inner.horizontal = 8` to `inner.horizontal = 16`, save, press `alt+shift+c`. The gap should grow visibly. Revert to 8 (or whatever you prefer), reload again.

- [ ] **Step 7: If any binding fails**

Diagnose:
1. Is AeroSpace running? `pgrep -x AeroSpace` should return a PID.
2. Does the TOML have the binding? `grep -n 'alt-shift-q' aerospace/aerospace.toml`
3. Did AeroSpace reload after the last edit? Press `alt+shift+c`.
4. Is another app eating the keystroke? Check System Settings → Keyboard → Shortcuts; macOS or another app may own that chord. If so, decide whether to remap our keymap or disable the macOS shortcut.

Fix and re-test before moving on.

- [ ] **Step 8: No commit (no file changes) — proceed to Task 7**

---

## Task 7: Disable Amethyst's "Start at Login"

**Files:** none (system state)

- [ ] **Step 1: Open Login Items**

Open System Settings → General → Login Items & Extensions.

- [ ] **Step 2: Disable or remove Amethyst**

Find Amethyst under "Open at Login" (or "Allow in the Background"). Toggle it off and/or click the minus to remove it from the list.

- [ ] **Step 3: Confirm — do NOT uninstall Amethyst**

Amethyst stays installed for the 2-week trial as the fallback. The Login Item is the only thing being disabled here.

Verify by quitting AeroSpace and rebooting (skip if you don't want to reboot now — the verification is "nothing tiles automatically after login"). If Amethyst auto-launches anyway, return to Login Items and remove it more aggressively.

- [ ] **Step 4: No commit — proceed to Task 8**

---

## Task 8: Update BACKLOG.md and CHANGELOG.md, commit, tag

**Files:**
- Modify: `BACKLOG.md` (mark Stage 3 in-progress, note yabai is gated)
- Modify: `CHANGELOG.md` (new entry with today's date)

- [ ] **Step 1: Update BACKLOG.md Stage 3 entry**

Find the existing Stage 3 entry:

```markdown
### 3. Window manager — AeroSpace vs yabai-with-animations
- [ ] Replace Amethyst with a real tiling WM
      See: `docs/next-sessions/03-window-manager.md`
      Notes: yabai requires partial SIP disable for animations; AeroSpace
      avoids that but has no animations. Decision pending.
```

Replace it with:

```markdown
### 3. Window manager — AeroSpace installed, yabai gated on trial
- [x] Install AeroSpace as Amethyst replacement (tag: `look/aerospace-trial-start`)
- [ ] 2-week trial: do I miss animations enough to take the SIP step?
      Trial-start date: 2026-05-15. Review on or after 2026-05-29.
      Spec: `docs/superpowers/specs/2026-05-15-window-manager-design.md`
      Plan: `docs/superpowers/plans/2026-05-15-window-manager.md`
- [ ] If yes → open yabai-with-animations spec (separate session)
- [ ] If no → uninstall Amethyst, tag `look/aerospace-only`, close this thread
```

- [ ] **Step 2: Add a CHANGELOG.md entry**

Add this block immediately after the existing `## 2026-05-15 — Minimal sketchybar` entry:

```markdown
## 2026-05-15 — AeroSpace replaces Amethyst (trial start)  (tag: `look/aerospace-trial-start`)
- AeroSpace installed via Homebrew cask `nikitabobko/tap/aerospace`
- Config in `aerospace/aerospace.toml`, symlinked by `install.sh`
- Keymap source-of-truth: `docs/keymap.md` (alt-based, i3-style, forward-compat with yabai+skhd)
- Amethyst still installed but Login Item disabled — fallback for the 2-week trial
- No SIP changes
- 2-week trial gate: decide on yabai-with-animations migration on or after 2026-05-29
```

- [ ] **Step 3: Commit**

```bash
git add BACKLOG.md CHANGELOG.md
git commit -m "docs: AeroSpace trial-start — BACKLOG + CHANGELOG"
```

- [ ] **Step 4: Tag the trial-start state**

```bash
git tag look/aerospace-trial-start
git tag -l 'look/*'
```

Expected: the new tag appears alongside any prior `look/*` tags (e.g. `look/initial`).

- [ ] **Step 5: Verify final state**

```bash
git status
git log --oneline -6
```

Expected:
- `git status` clean
- Recent log shows: `docs: AeroSpace trial-start`, `feat: install.sh — link aerospace.toml`, `feat: aerospace.toml ...`, `docs: WM keymap source of truth`, `docs: window manager design spec ...`

---

## Task 9 (future-gated): 2-week trial decision — separate session

**Files:** none in this session

**When:** on or after 2026-05-29 (~2 weeks from trial start).

This task is documented here so the future session has a clear handoff. **Do not execute it now.**

- [ ] **Step 1: Honest self-check**

Open a fresh Claude session from `~/dotfiles`. Ask yourself in writing:

1. Have I missed animations *viscerally* during the trial, or only when I think about whether I should miss them?
2. Have I hit AeroSpace limitations (layouts I needed but couldn't get) more than once a week?
3. Has macOS update broken AeroSpace in a way I couldn't tolerate?

- [ ] **Step 2a: If all answers are "no" — close the thread**

```bash
brew uninstall --cask amethyst
rm -rf ~/.config/amethyst
```

Update BACKLOG Stage 3 to fully done. Add a CHANGELOG entry. Tag:

```bash
git tag look/aerospace-only
```

Done. yabai is no longer a pending decision.

- [ ] **Step 2b: If "yes" to animations — open yabai-fork research session**

Do NOT install anything yet. Open a fresh session and brainstorm a new spec (`docs/superpowers/specs/YYYY-MM-DD-yabai-fork-design.md`) that answers:
- Which fork (FelixKratz/yabai, nstickney/yabai, others) is currently maintained?
- What's the macOS version compatibility?
- What's the SIP recipe for this specific macOS version on this Mac?
- What's the migration order (yabai-fork install → SIP dance → swap config → uninstall AeroSpace)?

That spec leans on the keymap source-of-truth in `docs/keymap.md` — the migration is a config-grammar rewrite (TOML → `.skhdrc`), not a re-learn.

---

## Self-review notes

- **Spec coverage check.** Each section of the spec maps to a task:
  - Decision → Task 1 (install)
  - Keymap → Tasks 2, 3 (doc + TOML)
  - File layout → Tasks 3, 4 (aerospace dir + install.sh)
  - Amethyst migration order → Tasks 5, 7 (quit, disable login)
  - Trial gate → Task 9 (future-gated)
  - Rollback paths → covered inline (Amethyst kept installed, git tag, install.sh idempotent)
  - Open questions (gap values, workspace count, per-app rules) → defaults in Task 3 are honest starting points; user tunes during trial
- **No placeholders.** All TOML, all commands, all expected outputs are concrete.
- **Type/command consistency.** AeroSpace command names (`focus`, `move`, `workspace`, `move-node-to-workspace`, `mode`, `layout`, `resize`, `reload-config`) are used identically across Tasks 2, 3, and 6.
- **Honesty about uncertainty.** Step 4 of Task 3 acknowledges that AeroSpace's CLI validation subcommand has changed across versions and gives a graceful fallback.
