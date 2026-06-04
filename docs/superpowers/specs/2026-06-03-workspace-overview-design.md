# Workspace overview — Mission-Control-style preview

Backlog **Stage 6 · C** ("Workspace overview / Mission-Control-style preview").
Press a key → a themed floating overlay shows all 9 AeroSpace workspaces at a
glance, each tile painted with the **real macOS app icons** of what's running
there → jump to one. It is the AeroSpace-aware replacement for native macOS
Mission Control, whose unorganized "all windows in one pile" view we disable
(AeroSpace doesn't ride macOS Spaces, so Mission Control never reflected the
workspaces anyway).

Reuses the established overlay pattern (bash wrapper + compiled SwiftUI binary,
themed from the live palette) proven by `bin/wallpaper-picker`.

## Goal

Press `alt-up` → a borderless floating panel shows a fixed **3×3 grid** of
workspaces 1–9 → each tile shows that workspace's app icons + its name → arrow
to a tile (or press `1`–`9`) → `enter`/click jumps there (`aerospace workspace
N`) → `esc` closes. The overlay reads the active palette so it matches the rest
of the desktop, exactly like the wallpaper picker.

`alt-up` mirrors the old `Ctrl-Up` Mission Control reflex ("up = show me
everything"), which we are simultaneously disabling.

## Non-goals

- ~~**No window thumbnails in v1.**~~ **Shipped — see "As-built" below.** Real
  screenshots need a macOS **Screen Recording** grant (every capture path —
  `screencapture`, ScreenCaptureKit, CGWindowList — is TCC-gated on macOS 26; a
  live capture attempt during design returned `could not create image from
  display`). The thumbnail **seam** (§3) plus a `capture-workspace` script wired
  into `exec-on-workspace-change` (granted to AeroSpace) now fills real previews;
  icons remain the fallback for unvisited workspaces.
- **No trackpad-swipe → overview.** Binding a 3-finger swipe to open this stays
  a separate future thread (backlog **Stage 6 · D**). v1 disables the native
  swipe; it does not re-bind it.
- **No daemon / no polling.** The overlay is spawned fresh per keypress and
  queries AeroSpace live at launch, so it is always current.
- **No multi-monitor-specific layout.** All 9 workspaces are shown regardless
  of which monitor they live on; jumping focuses the workspace on its own
  monitor (AeroSpace's default `workspace N` behavior).
- **No auto-commit.** New/edited files are left for the user to diff (repo's
  "review diffs, one change at a time" rule).

## Decision: overlay mechanism

Driven by the chosen UX (real colorful app icons, keyboard grid navigation,
palette-themed):

| Option | Verdict |
|--------|---------|
| **Compiled SwiftUI `NSPanel`** (chosen) | Same engine as `wallpaper-picker`. Only path that can render real `NSImage` app icons + a themed grid + a key monitor. Reuses the wrapper/compile/symlink plumbing already in `install.sh`. |
| sketchybar popup | No real app icons, no keyboard grid nav, mouse-only. Rejected. |
| `choose-gui` (alt-t picker) | A single-column text chooser; can't render an icon grid. Rejected. |

Feasibility confirmed:
- `aerospace list-windows --workspace N --format '%{app-bundle-id}'` yields the
  apps per workspace; bundle-ids resolve to icons via
  `NSWorkspace.shared.urlForApplication(withBundleIdentifier:)` +
  `.icon(forFile:)`.
- `aerospace list-workspaces --focused` gives the highlight target.
- `workspace_names` (already read by `sketchybar/plugins/spaces.sh`, already
  editable via `alt-shift-t`/`rename-workspace`) gives tile titles.
- `alt-up` is currently unbound in `aerospace.toml` (no existing binding uses
  the bare up-arrow; `alt-k` is "focus up", a different key).

## Components

**1. The overlay — `bin/workspace-overview.swift`**
- Borderless `.floating`, `.nonactivatingPanel` `NSPanel`, centered, themed
  from env colors — mirrors `wallpaper-picker.swift`'s app/panel scaffold.
- At launch, queries AeroSpace once:
  - `focused = aerospace list-workspaces --focused`
  - per `N` in 1…9: `aerospace list-windows --workspace N --format
    '%{app-bundle-id}'`, deduped in first-seen order.
- Renders a fixed 3×3 `LazyVGrid` of 9 tiles. Each tile:
  - workspace **number** badge (top-left),
  - a cluster of **real app icons** (`NSWorkspace` icon per bundle-id; capped
    at ~4 with a "+n" overflow so a busy workspace stays tidy),
  - the workspace **name** (from `workspace_names`, fallback `Workspace N`),
  - the **focused** workspace gets the accent ring; **empty** workspaces render
    as a dimmed numbered tile (kept in place — positions are stable so "jump to
    7" is always the same spot).
- Key monitor (same shape as the wallpaper picker's): arrows move selection;
  `1`–`9` select+commit that workspace; `enter` commits the selection; `esc`
  quits with no change; a tile click commits that workspace.
- **Commit** = `aerospace workspace <N>` then `NSApp.terminate`.

**2. The wrapper — `bin/workspace-overview`**
- Mirrors `bin/wallpaper-picker`: `export PATH=~/.local/bin:/opt/homebrew/bin:$PATH`,
  `slug=$(swap-palette --current)`, source `palettes/$slug.sh`, then export the
  panel colors stripped to 6-hex:
  - `WO_BG=${BASE#0xff}`, `WO_SEL=${SURFACE0#0xff}`,
    `WO_ACCENT=${MAUVE#0xff}`, `WO_FG=${TEXT#0xff}`,
    `WO_DIM=${OVERLAY0#0xff}` (empty-tile foreground).
- **Toggle guard:** if `workspace-overview-bin` is already running, `killall`
  it and exit (so a second `alt-up` closes the overlay instead of stacking a
  second panel).
- `exec workspace-overview-bin`.

**3. Thumbnail-ready seam (the "later" in *icons now, thumbnails later*)**
- Each tile's render first checks for a cached image at
  `~/.cache/workspace-overview/<N>.png`. If present → draw it as the tile
  background; else → draw the app-icon cluster. This branch + the path
  convention ship in v1 (it is option C's icon **fallback**, already exercised
  because no cache exists yet).
- **Deferred (not in v1):** the capture side — a tiny step added to
  `exec-on-workspace-change` in `aerospace.toml` that screenshots the
  now-focused workspace into `~/.cache/workspace-overview/<N>.png`, plus the
  one-time Screen Recording grant. Adding it later requires **no overlay
  change** — tiles light up with thumbnails as the cache fills.

**4. Killing the native pile — `bin/native-mission-control`**
- A reversible toggle. `--off` disables, `--on` restores:
  - **Keyboard:** disable the Mission Control and "Application windows"
    (App Exposé) entries in `com.apple.symbolichotkeys`. The exact
    `AppleSymbolicHotKeys` IDs are **verified against the live plist at build
    time** (`defaults read com.apple.symbolichotkeys`), not hard-coded from
    memory.
  - **Trackpad:** set `TrackpadThreeFingerVertSwipeGesture = 0` on both
    `com.apple.AppleMultitouchTrackpad` and
    `com.apple.driver.AppleBluetoothMultitouch.trackpad` (one switch kills
    3-finger-up Mission Control **and** 3-finger-down App Exposé).
  - `killall Dock` (and `activateSettings -u`) to apply.
- Idempotent; safe to re-run. `--on` writes the macOS defaults back so the
  change is fully reversible.

**5. install.sh wiring**
- `swiftc -O bin/workspace-overview.swift -o ~/.local/bin/workspace-overview-bin`
  (guarded by `command -v swiftc`, matching the wallpaper-picker block; warn,
  don't fail, if absent).
- `chmod +x bin/workspace-overview bin/native-mission-control`; symlink
  `bin/workspace-overview → ~/.local/bin/workspace-overview` and
  `bin/native-mission-control → ~/.local/bin/native-mission-control`.
- Run `native-mission-control --off` once (idempotent).

**6. AeroSpace keybind — `aerospace.toml`**
- `alt-up = 'exec-and-forget /Users/dillards/.local/bin/workspace-overview'`.
- No float rule needed — the panel paints its own borderless floating window
  (like the wallpaper picker), it is not an AeroSpace-managed window.

## Repo layout

| File | Change |
|------|--------|
| `bin/workspace-overview.swift` | New. SwiftUI overlay (3×3 icon grid, key nav). |
| `bin/workspace-overview` | New. Themed wrapper + toggle guard → exec the binary. |
| `bin/native-mission-control` | New. Reversible `--off`/`--on` toggle. |
| `install.sh` | Compile binary; symlink both wrappers; run `--off` once. |
| `aerospace/aerospace.toml` | `alt-up` binding. |
| `docs/keymap.md` | Add `alt-up` row; note native MC disabled. |
| `CHEATSHEET.md` | Add the `alt-up` shortcut. |
| `BACKLOG.md` | Mark Stage 6 · C in progress / done. |

No new external dependencies (aerospace, swiftc, the palette files all present).

## Data flow

```
alt-up ──► aerospace exec-and-forget ──► ~/.local/bin/workspace-overview (wrapper)
                                              │
                       already running? ──► killall workspace-overview-bin; exit (toggle off)
                                              │ no
                       source palettes/<slug>.sh → export WO_BG/WO_SEL/WO_ACCENT/WO_FG/WO_DIM
                                              │
                                       exec workspace-overview-bin
                                              │
                 query: list-workspaces --focused ; list-windows --workspace N (×9)
                 read:  workspace_names                resolve bundle-id → NSWorkspace icon
                                              │
                                      borderless 3×3 panel
              ┌───────────────────────────────┼───────────────────────────────┐
        [arrows]                       [1-9 / enter / click]                  [esc]
   move selection                  aerospace workspace <N>               quit, no change
                                    → NSApp.terminate
```

## Edge cases / safety

- **Empty workspaces** stay as dimmed numbered tiles (fixed positions), so the
  grid never reflows and `1`–`9` map to constant locations.
- **Unknown / unresolvable bundle-id** (e.g. a helper with no icon) → fall back
  to a generic app glyph; never crash a tile.
- **Busy workspace** (>4 apps) → cap icons at 4 + "+n" overflow.
- **swiftc absent** → install warns and skips; `alt-up` simply no-ops (wrapper
  exec fails quietly), nothing else breaks.
- **Palette file missing** → wrapper falls back to Macchiato hex defaults (same
  guard style as the wallpaper picker).
- **Reversibility:** `native-mission-control --on` fully restores macOS
  defaults. Per the repo's "reversible config" ethos, the disable is a toggle,
  not a one-way edit.
- **Toggle guard race:** the wrapper kills any running `-bin` before launching,
  so repeated `alt-up` never stacks panels.

## Verification

1. `aerospace list-windows --workspace 1 --format '%{app-bundle-id}'` returns
   bundle-ids → icon resolution path is valid.
2. Build: `install.sh` compiles `workspace-overview-bin`, symlinks both
   wrappers, and reports the native-MC disable.
3. Manual: open a few apps across workspaces 1/3/5 → press `alt-up` → grid shows
   the right app icons in the right tiles; focused tile is ringed; empties are
   dimmed; names match `workspace_names`.
4. Navigation: arrows move selection; `3` jumps to workspace 3 and closes;
   `esc` closes with no change; a tile click jumps. Second `alt-up` closes an
   open overlay (toggle).
5. Theming: `swap-palette nord` then `alt-up` → overlay colors follow the new
   palette.
6. Native MC gone: `Ctrl-Up` and a 3-finger-up swipe no longer summon the
   unorganized pile; `native-mission-control --on` brings it back.
7. No regression: existing AeroSpace bindings, sketchybar spaces, and the
   wallpaper/palette pickers still work.

## Deferred enhancements (future sessions)

- **Thumbnails** (backlog C, hard half): capture-focused-on-switch into
  `~/.cache/workspace-overview/<N>.png` + the Screen Recording grant. The
  overlay already renders them when present.
- **Trackpad swipe → overview** (backlog **D**): re-bind the 3-finger gesture
  (disabled here) to open this overlay via a swipe→aerospace bridge / BTT.
- Per-monitor sectioning of the grid for multi-display setups.
- A small open/close animation (sketchybar/SwiftUI flourish).

## BACKLOG updates

On completion, mark **Stage 6 · C** done (icon version), leave the thumbnail
and swipe halves pointing at threads C-hard and D, and optionally `tag-look`
the result.

## As-built (shipped 2026-06-03)

Delivered the full feature, not just the icon version:

- **Live previews shipped.** `bin/capture-workspace` screenshots the focused
  workspace into `~/.cache/workspace-overview/<N>.png`, wired into AeroSpace's
  `exec-on-workspace-change`. **Debounced** — after a switch it waits ~0.45s and
  bails unless the workspace is still focused, so rapid `alt-←/→` cycling
  captures only where you land (no burst of ~0.15s screen grabs). Requires a
  one-time **Screen Recording grant to AeroSpace** (the process that runs the
  capture). Icons remain the fallback for never-visited workspaces.
- **Overlay polish:** auto-dismiss on focus loss (app-deactivation + a global
  click watcher, since a borderless panel never holds key status); instant jump
  (hide panel, then switch off the main thread); larger tiles with an
  accent-ringed + glowing selection, number chips, and prominent names; opens
  instantly (no synchronous capture on open — that ~0.15s grab was cut).
- **Arrow rebind (bundled in this thread):** workspace cycling moved from
  `ctrl-←/→` to `alt-←/→`; `ctrl-←/→` freed for shell word-jump
  (`zsh/keybindings.zsh`); the native macOS "Move a space" shortcuts
  (symbolic-hotkey IDs 79/81) are disabled by `bin/native-mission-control`
  alongside Mission Control / App Exposé.
