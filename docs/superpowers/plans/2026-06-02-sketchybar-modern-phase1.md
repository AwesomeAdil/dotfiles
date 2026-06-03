# Sketchybar Modernization — Phase 1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a per-workspace custom title (the memory aid) plus a colorful,
interactive restyle and three no-dependency widgets (volume, wifi, battery fix)
to the existing top sketchybar — all in bash.

**Architecture:** Additive, event-first. Keep the existing bar; add items and a
restyle. Title is driven by the `aerospace_workspace_change` event already
emitted. Renames write a plain `workspace_names` file via a native dialog (no
TTY needed) and re-trigger the event. New widgets use cheap slow polls. A
shared `settings.sh` plus per-plugin files give the modular feel in bash.

**Tech Stack:** sketchybar (bash config), AeroSpace, `osascript`,
`system_profiler`, JetBrainsMono Nerd Font glyphs. No new dependencies.

**Spec:** `docs/superpowers/specs/2026-06-02-sketchybar-modernization-design.md`

**Scope note:** Phase 1 only. Phase 2 (cava + now-playing) gets its own plan
after its prerequisites clear (BlackHole Multi-Output device + now-playing
macOS feasibility test).

**Testing note:** This repo has no test framework — sketchybar config is shell
that renders a macOS bar. "Tests" here means: `bash -n` syntax checks, targeted
logic assertions via `bash -c` where cheap, and manual reload-and-observe for
rendering/wiring. Apply step throughout: `sketchybar --reload`.

**Paths:** `$CONFIG_DIR` for sketchybar = `~/.config/sketchybar`, which is a
symlink to `~/dotfiles/sketchybar/`. Editing through either path is identical.

---

## Task 0: Feature branch

- [ ] **Step 1: Create the branch**

```bash
cd ~/dotfiles
git checkout -b feat/sketchybar-modern
git status
```
Expected: on `feat/sketchybar-modern`; the pre-existing modified files remain
(they are unrelated WIP and will not be staged by this plan's commits).

---

## Task 1: Shared settings + color accents (additive, parity)

**Files:**
- Create: `sketchybar/settings.sh`
- Modify: `sketchybar/colors.sh` (append accent vars)
- Modify: `sketchybar/sketchybarrc:7` (source settings.sh)

- [ ] **Step 1: Create `sketchybar/settings.sh`**

```bash
#!/usr/bin/env bash

# Shared sketchybar look constants. Sourced by sketchybarrc and item scripts so
# dimensions / fonts / animation live in one place (FelixKratz-style modularity).

export FONT="JetBrainsMono Nerd Font"

# Animation curve + duration for workspace switches and show/hide transitions.
export ANIM_CURVE="sin"
export ANIM_DURATION=15

# Island geometry (the grouped right-side widget cluster).
export ISLAND_RADIUS=12
export ISLAND_HEIGHT=24
```

- [ ] **Step 2: Append accent vars to `sketchybar/colors.sh`**

Append after the existing `ICON_COLOR=$TEXT` line:

```bash

# ---- widget accents (modern bar) ---------------------------------------------
export TITLE_COLOR=$LAVENDER
export WIFI_COLOR=$TEAL
export VOLUME_COLOR=$SKY
export MEDIA_COLOR=$GREEN
export ISLAND_BG=$SURFACE0
```

- [ ] **Step 3: Source settings.sh in sketchybarrc**

In `sketchybar/sketchybarrc`, immediately after `source "$CONFIG_DIR/colors.sh"`
(line 7), add:

```bash
source "$CONFIG_DIR/settings.sh"
```

Then DELETE the now-duplicated literal a few lines below:
`FONT="JetBrainsMono Nerd Font"` (settings.sh now exports it).

- [ ] **Step 4: Syntax check**

```bash
bash -n sketchybar/settings.sh && bash -n sketchybar/colors.sh && bash -n sketchybar/sketchybarrc && echo OK
```
Expected: `OK`

- [ ] **Step 5: Reload and verify the bar is unchanged**

```bash
sketchybar --reload
```
Expected: bar looks pixel-identical to before (this task is pure parity).

- [ ] **Step 6: Commit**

```bash
git add sketchybar/settings.sh sketchybar/colors.sh sketchybar/sketchybarrc
git commit -m "feat(sketchybar): add settings.sh + accent color vars"
```

---

## Task 2: Workspace title (the core feature)

**Files:**
- Create: `sketchybar/workspace_names`
- Modify: `sketchybar/sketchybarrc` (add center `workspace_title` item; add a
  load-time trigger)
- Modify: `sketchybar/plugins/spaces.sh` (render the title)

- [ ] **Step 1: Create the names file `sketchybar/workspace_names`**

```
# Workspace titles — one line per space: "N|Name".
# Edited live by alt-shift-t (bin/rename-workspace) or by hand.
# A missing/empty name makes the bar show "Workspace N".
```
(Seed it with comments only; names are added on demand.)

- [ ] **Step 2: Add the center title item to sketchybarrc**

In `sketchybar/sketchybarrc`, after the spaces loop / `spaces_dummy` block
(after line 77) and before the front_app block, add:

```bash
# ---- workspace title (center) ------------------------------------------------
# Label is painted by spaces.sh on each aerospace_workspace_change (one pass).
sketchybar --add item workspace_title center \
           --set workspace_title \
                 icon.drawing=off \
                 label.font="$FONT:Bold:14.0" \
                 label.color=$TITLE_COLOR \
                 label.padding_left=10 \
                 label.padding_right=10 \
                 label="Workspace 1"
```

- [ ] **Step 3: Add a load-time trigger so the title paints on startup**

In `sketchybar/sketchybarrc`, change the finalize block (line 127) from:

```bash
sketchybar --update
```
to:

```bash
sketchybar --update
# Paint spaces + title immediately on load (don't wait for the first switch).
sketchybar --trigger aerospace_workspace_change
```

- [ ] **Step 4: Render the title in spaces.sh**

Append to `sketchybar/plugins/spaces.sh` (after the `for` loop, end of file):

```bash

# --- center workspace title ---------------------------------------------------
NAMES_FILE="$CONFIG_DIR/workspace_names"
title=$(grep "^${focused}|" "$NAMES_FILE" 2>/dev/null | head -1)
title="${title#*|}"
[ -n "$title" ] || title="Workspace $focused"
sketchybar --set workspace_title label="$title"
```

- [ ] **Step 5: Logic assertion for the name lookup**

```bash
bash -c '
NAMES_FILE=$(mktemp); printf "3|dbt / snowflake\n" > "$NAMES_FILE"
focused=3
title=$(grep "^${focused}|" "$NAMES_FILE" | head -1); title="${title#*|}"
[ -n "$title" ] || title="Workspace $focused"
[ "$title" = "dbt / snowflake" ] && echo "MATCH ok"
focused=5
title=$(grep "^${focused}|" "$NAMES_FILE" | head -1); title="${title#*|}"
[ -n "$title" ] || title="Workspace $focused"
[ "$title" = "Workspace 5" ] && echo "FALLBACK ok"
rm -f "$NAMES_FILE"'
```
Expected: `MATCH ok` then `FALLBACK ok`

- [ ] **Step 6: Syntax check + reload + observe**

```bash
bash -n sketchybar/plugins/spaces.sh && bash -n sketchybar/sketchybarrc && echo OK
sketchybar --reload
```
Expected: `OK`; a centered `Workspace N` label appears (lavender). Switch
workspaces (alt-1..9) and watch it follow the focused workspace.

- [ ] **Step 7: Manually seed one name and confirm it shows**

```bash
printf '%s\n' "1|main" >> ~/.config/sketchybar/workspace_names
sketchybar --trigger aerospace_workspace_change
```
Expected: on workspace 1 the title reads `main`. (Remove the line afterward if
you want, or keep it.)

- [ ] **Step 8: Commit**

```bash
git add sketchybar/workspace_names sketchybar/sketchybarrc sketchybar/plugins/spaces.sh
git commit -m "feat(sketchybar): per-workspace center title with names file"
```

---

## Task 3: Rename pipeline (native dialog) + keybind + click + install

**Files:**
- Create: `bin/rename-workspace`
- Modify: `sketchybar/sketchybarrc` (add `click_script` to `workspace_title`)
- Modify: `aerospace/aerospace.toml` (add `alt-shift-t` binding near `alt-t`)
- Modify: `install.sh` (symlink + chmod the new script)

- [ ] **Step 1: Create `bin/rename-workspace`**

```bash
#!/usr/bin/env bash
set -eu   # NOT pipefail: `grep | head` for a not-yet-named workspace exits
          # non-zero and would otherwise abort before the dialog shows.

# Rename the focused AeroSpace workspace's sketchybar title.
# Launched by alt-shift-t (no TTY) and by clicking the center title item, so it
# uses a native osascript dialog (no terminal required). Writes workspace_names
# and re-triggers the sketchybar refresh.
#
# The keybind launch env is minimal — make the Homebrew tools resolve.
export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
NAMES_FILE="$CONFIG_DIR/workspace_names"

ws=$(aerospace list-workspaces --focused 2>/dev/null) || exit 0
[ -n "$ws" ] || exit 0

current=$(grep "^${ws}|" "$NAMES_FILE" 2>/dev/null | head -1)
current="${current#*|}"

# Native dialog; Cancel returns non-zero (error -128) → exit without changes.
new=$(osascript - "$ws" "$current" <<'OSA' 2>/dev/null
on run argv
  set wsNum to item 1 of argv
  set cur to item 2 of argv
  set r to display dialog "Name workspace " & wsNum & ":" default answer cur ¬
    buttons {"Cancel", "Save"} default button "Save" with title "Workspace name"
  return text returned of r
end run
OSA
) || exit 0

# Rewrite the file: drop any existing line for this ws, add the new one (if set),
# keep it sorted by workspace number for tidy diffs.
tmp=$(mktemp)
grep -v "^${ws}|" "$NAMES_FILE" 2>/dev/null > "$tmp" || true
if [ -n "$new" ]; then
  printf '%s|%s\n' "$ws" "$new" >> "$tmp"
fi
# Preserve the comment header (lines starting with #) at the top, sort the rest.
{ grep '^#' "$tmp" 2>/dev/null || true; grep -v '^#' "$tmp" | sort -n -t'|' -k1; } > "${tmp}.s"
mv "${tmp}.s" "$NAMES_FILE"
rm -f "$tmp"

sketchybar --trigger aerospace_workspace_change FOCUSED_WORKSPACE="$ws"
```

- [ ] **Step 2: Make it executable + syntax check**

```bash
chmod +x bin/rename-workspace
bash -n bin/rename-workspace && echo OK
```
Expected: `OK`

- [ ] **Step 3: Add click-to-rename on the title item**

In `sketchybar/sketchybarrc`, in the `workspace_title` `--set` block (from
Task 2), add this line:

```bash
                 click_script="$HOME/.local/bin/rename-workspace" \
```
(Place it before the final `label="Workspace 1"` line so the backslash
continuations stay valid.)

- [ ] **Step 4: Add the keybind to aerospace.toml**

In `aerospace/aerospace.toml`, directly after the `alt-t` binding (line 149),
add:

```toml
# Rename the focused workspace's sketchybar title (native dialog).
# See bin/rename-workspace.
alt-shift-t = 'exec-and-forget /Users/dillards/.local/bin/rename-workspace'
```

- [ ] **Step 5: Add the symlink to install.sh**

In `install.sh`, in the palette-picker block (lines 45-47), extend it to also
link the rename script:

```bash
chmod +x "$DOTFILES/bin/swap-palette" "$DOTFILES/bin/palette-picker" "$DOTFILES/bin/rename-workspace"
link "$DOTFILES/bin/swap-palette"      "$HOME/.local/bin/swap-palette"
link "$DOTFILES/bin/palette-picker"    "$HOME/.local/bin/palette-picker"
link "$DOTFILES/bin/rename-workspace"  "$HOME/.local/bin/rename-workspace"
```

- [ ] **Step 6: Apply symlink + reload both tools**

```bash
ln -sf "$HOME/dotfiles/bin/rename-workspace" "$HOME/.local/bin/rename-workspace"
sketchybar --reload
aerospace reload-config
bash -n install.sh && echo OK
```
Expected: `OK`; no errors from reloads.

- [ ] **Step 7: Manual verification**

1. Press `alt-shift-t` → a "Name workspace N" dialog appears, pre-filled with
   the current name. Type `dbt / snowflake`, click Save.
   Expected: the center title updates immediately.
2. Click the center title in the bar → the same dialog opens.
3. Open `~/.config/sketchybar/workspace_names` → it contains the `N|dbt /
   snowflake` line, comment header intact, lines sorted by number.
4. Press `alt-shift-t`, clear the text, Save → title falls back to
   `Workspace N` and the line is removed.

- [ ] **Step 8: Commit**

```bash
git add bin/rename-workspace sketchybar/sketchybarrc aerospace/aerospace.toml install.sh
git commit -m "feat(sketchybar): alt-shift-t / click renames the workspace title"
```

---

## Task 4: Volume widget

**Files:**
- Create: `sketchybar/plugins/volume.sh`
- Modify: `sketchybar/sketchybarrc` (add `volume` item)

- [ ] **Step 1: Create `sketchybar/plugins/volume.sh`**

```bash
#!/usr/bin/env bash
source "$CONFIG_DIR/colors.sh"

# Interactivity: click toggles mute, scroll adjusts volume by 5.
if [ "$SENDER" = "mouse.clicked" ]; then
  muted=$(osascript -e 'output muted of (get volume settings)')
  if [ "$muted" = "true" ]; then
    osascript -e 'set volume without output muted'
  else
    osascript -e 'set volume with output muted'
  fi
elif [ "$SENDER" = "mouse.scrolled" ]; then
  cur=$(osascript -e 'output volume of (get volume settings)')
  case "$SCROLL_DELTA" in
    -*) new=$((cur - 5)) ;;
    *)  new=$((cur + 5)) ;;
  esac
  ((new < 0)) && new=0
  ((new > 100)) && new=100
  osascript -e "set volume output volume $new"
fi

vol=$(osascript -e 'output volume of (get volume settings)')
muted=$(osascript -e 'output muted of (get volume settings)')

if [ "$muted" = "true" ] || [ "$vol" -eq 0 ]; then
  ICON="󰖁"   # muted
elif [ "$vol" -lt 34 ]; then
  ICON="󰕿"
elif [ "$vol" -lt 67 ]; then
  ICON="󰖀"
else
  ICON="󰕾"
fi

sketchybar --set "$NAME" icon="$ICON" icon.color="$VOLUME_COLOR" label="${vol}%"
```

- [ ] **Step 2: Add the volume item to sketchybarrc**

In `sketchybar/sketchybarrc`, after the battery block (after line 124), add:

```bash
# ---- volume (right) ----------------------------------------------------------
sketchybar --add item volume right \
           --set volume \
                 update_freq=3 \
                 script="$PLUGIN_DIR/volume.sh" \
                 icon.color=$VOLUME_COLOR \
                 icon.padding_left=8 \
                 label.padding_right=8 \
           --subscribe volume mouse.clicked mouse.scrolled
```

- [ ] **Step 3: Syntax check + reload**

```bash
bash -n sketchybar/plugins/volume.sh && bash -n sketchybar/sketchybarrc && echo OK
sketchybar --reload
```
Expected: `OK`; a speaker icon + percentage appears on the right.

- [ ] **Step 4: Manual verification**

1. Scroll up/down over the volume item → system volume changes, label updates.
2. Click it → mutes/unmutes; icon switches to the muted glyph and back.
3. Change volume with the keyboard keys → within ~3s the label catches up.

- [ ] **Step 5: Commit**

```bash
git add sketchybar/plugins/volume.sh sketchybar/sketchybarrc
git commit -m "feat(sketchybar): interactive volume widget (click-mute, scroll)"
```

---

## Task 5: Wifi widget

**Files:**
- Create: `sketchybar/plugins/wifi.sh`
- Modify: `sketchybar/sketchybarrc` (add `wifi` item)

- [ ] **Step 1: Create `sketchybar/plugins/wifi.sh`**

```bash
#!/usr/bin/env bash
source "$CONFIG_DIR/colors.sh"

# Wi-Fi connection state. The SSID *name* is privacy-gated on this macOS — it
# returns "<redacted>" without Location permission (verified 2026-06-02) — so we
# show connected/off, not the network name. Connection is detected by the
# interface having a DHCP IP. Both commands are fast (no slow system_profiler).
power=$(networksetup -getairportpower en0 2>/dev/null | grep -o 'On\|Off' | head -1)
ip=$(ipconfig getifaddr en0 2>/dev/null || true)

if [ "$power" = "Off" ]; then
  ICON="󰖪"; LABEL="off"; COLOR=$OVERLAY1            # radio off
elif [ -n "$ip" ]; then
  ICON="󰖩"; LABEL=""; COLOR=$WIFI_COLOR             # connected → teal icon only
else
  ICON="󰤭"; LABEL="—"; COLOR=$OVERLAY1              # on but not associated
fi

sketchybar --set "$NAME" icon="$ICON" icon.color="$COLOR" label="$LABEL"
```

> If you later want the real SSID, it needs a signed CoreLocation helper granted
> Location permission — a mini-project, not Phase 1. Tracked as a known limit.

- [ ] **Step 2: Add the wifi item to sketchybarrc**

In `sketchybar/sketchybarrc`, after the volume block (from Task 4), add:

```bash
# ---- wifi (right) ------------------------------------------------------------
sketchybar --add item wifi right \
           --set wifi \
                 update_freq=15 \
                 script="$PLUGIN_DIR/wifi.sh" \
                 icon.color=$WIFI_COLOR \
                 icon.padding_left=8 \
                 label.padding_right=8 \
           --subscribe wifi system_woke
```

- [ ] **Step 3: Confirm the connection check against your machine**

```bash
networksetup -getairportpower en0 2>/dev/null | grep -o 'On\|Off' | head -1
ipconfig getifaddr en0 2>/dev/null || echo "(no IP)"
```
Expected: `On` and a `192.168.x.x`-style IP while connected. (SSID is redacted
on this machine — confirmed 2026-06-02 — so the widget shows a teal connected
icon, not a name. That's the intended behavior, not a bug.)

- [ ] **Step 4: Syntax check + reload + observe**

```bash
bash -n sketchybar/plugins/wifi.sh && bash -n sketchybar/sketchybarrc && echo OK
sketchybar --reload
```
Expected: `OK`; a wifi glyph (teal) + network name (or `—`) on the right.
Toggle Wi-Fi off/on from the menu bar and confirm it updates within ~30s.

- [ ] **Step 5: Commit**

```bash
git add sketchybar/plugins/wifi.sh sketchybar/sketchybarrc
git commit -m "feat(sketchybar): wifi connection-state widget (SSID redacted on macOS)"
```

---

## Task 6: Battery delay fix

**Files:**
- Modify: `sketchybar/sketchybarrc` (battery block, lines 119-124)

- [ ] **Step 1: Add a slow periodic refresh to the battery item**

In `sketchybar/sketchybarrc`, in the battery `--set` block, add an
`update_freq=120` line (keep the existing event subscriptions):

```bash
sketchybar --add item battery right \
           --set battery \
                 update_freq=120 \
                 script="$PLUGIN_DIR/battery.sh" \
                 icon.padding_left=8 \
                 label.padding_right=8 \
           --subscribe battery power_source_change system_woke
```

- [ ] **Step 2: Syntax check + reload**

```bash
bash -n sketchybar/sketchybarrc && echo OK
sketchybar --reload
```
Expected: `OK`; battery still renders. (It now also self-refreshes every 2 min,
killing the stale-percentage lag — no longer waits for a plug/wake event.)

- [ ] **Step 3: Commit**

```bash
git add sketchybar/sketchybarrc
git commit -m "fix(sketchybar): battery self-refreshes every 2m (kills stale %)"
```

---

## Task 7: Modern restyle — grouped island, accents, animations

**Files:**
- Modify: `sketchybar/sketchybarrc` (add a right-side `bracket`)
- Modify: `sketchybar/plugins/spaces.sh` (animate the active-pill repaint)

- [ ] **Step 1: Group the system widgets into one rounded island**

In `sketchybar/sketchybarrc`, just before the finalize block (before
`sketchybar --update` at line 127), add a bracket over the system widgets. The
member items already draw no background of their own (the `--default` sets
`background.drawing=off`), so only the bracket's surface shows:

```bash
# ---- right-side island -------------------------------------------------------
# One rounded surface under the system widgets (the grouped, modern look).
sketchybar --add bracket right_island volume wifi clock battery \
           --set right_island \
                 background.color=$ISLAND_BG \
                 background.corner_radius=$ISLAND_RADIUS \
                 background.height=$ISLAND_HEIGHT \
                 background.drawing=on
```

- [ ] **Step 2: Animate workspace switches in spaces.sh**

In `sketchybar/plugins/spaces.sh`, add `--animate "$ANIM_CURVE" $ANIM_DURATION`
to the two `sketchybar --set` calls that repaint a pill (the focused branch and
the inactive-with-apps branch). For example the focused branch becomes:

```bash
  if [ "$sid" = "$focused" ]; then
    sketchybar --animate "$ANIM_CURVE" $ANIM_DURATION --set "space.$sid" \
                     drawing=on \
                     label="$icon_strip" \
                     background.color=$ACTIVE_SPACE_BG \
                     icon.color=$ACTIVE_SPACE_FG \
                     label.color=$ACTIVE_SPACE_FG
```

Apply the same `--animate "$ANIM_CURVE" $ANIM_DURATION` prefix to the `elif`
(inactive-with-apps) `--set`. Leave the `else` (drawing=off) branch unchanged.

`spaces.sh` must see the curve vars — add near its top, after the existing
`source` lines:

```bash
source "$CONFIG_DIR/settings.sh"
```

- [ ] **Step 3: Syntax check + reload**

```bash
bash -n sketchybar/plugins/spaces.sh && bash -n sketchybar/sketchybarrc && echo OK
sketchybar --reload
```
Expected: `OK`; the volume·wifi·clock·battery cluster now sits inside one
rounded surface; switching workspaces eases the active pill instead of snapping.

- [ ] **Step 4: Tune order/spacing live (visual)**

Look at the right group. If the left-to-right order of the island members feels
off, reorder by moving their `--add` lines in `sketchybarrc` (sketchybar places
`right` items in add-order, anchored from the right edge) and `--reload`. This
is a visual nicety — adjust until it reads well; no code logic depends on it.

- [ ] **Step 5: Commit**

```bash
git add sketchybar/sketchybarrc sketchybar/plugins/spaces.sh
git commit -m "feat(sketchybar): grouped right island + animated workspace switch"
```

---

## Task 8: Verification, CHANGELOG, look tag

**Files:**
- Modify: `CHANGELOG.md`

- [ ] **Step 1: Idle-CPU acceptance test (the spec's bar character)**

1. Leave the laptop idle ~60s.
2. Activity Monitor → CPU, sort by %CPU.
3. Find `sketchybar` and the spawned plugin processes.
4. Pass: each < 0.5% idle, combined < 1%. (The slow polls — volume 3s, wifi
   30s, battery 120s — should keep this flat.)

Record the measured combined idle CPU; you'll write it into CHANGELOG below.

- [ ] **Step 2: Interaction checklist**

- [ ] `alt-shift-t` renames the focused workspace (dialog → title updates).
- [ ] Clicking the center title opens the rename dialog.
- [ ] Renaming to empty falls back to `Workspace N` and removes the line.
- [ ] Switching workspaces (alt-1..9) moves the title + animates the pill.
- [ ] Volume: scroll changes volume, click mutes/unmutes.
- [ ] Wifi shows the network (or `—` if your OS redacts the SSID).
- [ ] Battery percentage is current (no longer stale).

- [ ] **Step 3: Write the CHANGELOG entry**

Prepend a dated entry to `CHANGELOG.md` (match the existing entry style;
fill in the measured idle CPU from Step 1):

```markdown
## sketchybar modernization — Phase 1 (2026-06-02)

Workspace memory aid + interactive restyle, all in bash (no new deps).

- **Workspace title** — a centered, per-workspace custom title (lavender),
  renamed on the fly with `alt-shift-t` or by clicking it. Names persist in
  `sketchybar/workspace_names` (git-tracked); empty → `Workspace N`.
- **Volume** widget — click to mute, scroll to adjust.
- **Wifi** widget — connection-state indicator (teal icon when connected). The
  SSID name is privacy-gated on macOS (`<redacted>`), so no network name.
- **Battery fix** — now self-refreshes every 2 min (was stale until plug/wake).
- **Look** — system widgets grouped into one rounded island; workspace switches
  animate.
- Idle CPU measured: <FILL_IN>% combined (acceptance: <1%).

Spec: docs/superpowers/specs/2026-06-02-sketchybar-modernization-design.md
Plan: docs/superpowers/plans/2026-06-02-sketchybar-modern-phase1.md
```

- [ ] **Step 4: Commit**

```bash
git add CHANGELOG.md
git commit -m "docs(changelog): sketchybar modernization Phase 1"
```

- [ ] **Step 5: (Optional) tag the look**

If it feels right, use the `tag-look` skill to snapshot it as a named look.

---

## Deferred / optional enhancements (not blocking Phase 1)

These honor spec choices but are intentionally sequenced after the working core.
Pick them up explicitly if wanted.

### Enhancement A — Themed `gum` rename overlay

The spec's preferred "themed overlay." Native dialog (Task 3) ships the feature;
this swaps in a Catppuccin-tinted input. **Requires a spike** because an
aerospace keybind has no TTY, so `gum` needs a spawned floating terminal:
- `brew install gum` (add to `bootstrap.sh`).
- A floating Ghostty window running `gum input`, writing the result to a temp
  file the parent reads; plus an aerospace float rule for that window.
- Validate the Ghostty launch-and-capture mechanics first; if clunky, the native
  dialog already works — no loss.

### Enhancement B — Full `items/` module split

`settings.sh` already gives shared-constants modularity. For the fuller
FelixKratz `items/` structure: create `sketchybar/items/{spaces,center,left,
right}.sh`, move the existing `--add/--set` blocks verbatim into them, and make
`sketchybarrc` a thin loader that `source`s each. Do it as a **parity refactor**
(bar must look identical), its own commit, easy to revert. Low risk but pure
churn — opt in only if you want the structure.

---

## Self-review notes (author)

- **Spec coverage:** title ✓ (T2), rename keybind+click ✓ (T3), volume ✓ (T4),
  wifi ✓ (T5), battery fix ✓ (T6), modular settings ✓ (T1), grouped-island look
  + animations ✓ (T7), verification/idle-CPU/CHANGELOG ✓ (T8). Themed-gum and
  full items/ split → consciously deferred (A/B) with rationale. cava +
  now-playing → Phase 2 plan (out of scope here, per spec phasing).
- **Names file path** is consistent everywhere: `$CONFIG_DIR/workspace_names`
  (sketchybar) / `~/.config/sketchybar/workspace_names` (rename script) — same
  symlinked file.
- **Event name** `aerospace_workspace_change` matches the existing emitter in
  `aerospace.toml:34-37` and the `spaces_dummy` subscription.
