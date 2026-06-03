# Sketchybar modernization — workspace titles, widgets, modern look

**Date:** 2026-06-02
**Owner:** adil
**Status:** Approved (brainstorm), ready for implementation plan
**Supersedes parts of:** `2026-05-15-status-bar-design.md` (relaxes its strict
"zero polling / no media / no wifi" non-goals — see Decisions below)

## Goal

Make the top sketchybar **remember what's in each workspace** and feel modern
and interactive — without abandoning the near-zero idle-CPU character of the
current bar. Core feature is a per-workspace **custom title** the user can
rename on the fly. Around it: a colorful, modular restyle and four widgets
(now-playing, cava visualizer, wifi, volume), plus a battery-lag fix.

## Decisions (resolved during brainstorming)

These were each chosen explicitly; the plan should not relitigate them.

| Topic | Decision |
|---|---|
| Title model | Persistent name per workspace, editable live |
| Rename trigger | Keybind → themed overlay (+ click title) |
| Layout | Title center, media right |
| Widget set | cava, now-playing, wifi, volume, battery fix |
| Sequencing | Phased: no-deps first, audio second |
| Architecture | Stay in bash; borrow FelixKratz look + modular structure |
| Palette source | `colors.sh` stays canonical; bash reads it |

### On the idle-CPU principle

The 2026-05-15 spec was militantly "no polling." This spec consciously
relaxes that to **cheap, slow polls only**: battery every 120 s, wifi every
30–60 s, volume every 3 s. The title and now-playing stay fully event-driven.
cava animates **only while audio plays**. Idle remains effectively flat; the
original acceptance test (idle CPU < 1%) still applies.

## Non-goals

- No SbarLua / Lua rewrite (considered, declined — stay in bash).
- No second-instance (`bottom_bar`) changes; it stays as-is.
- No SIP-dependent features.
- No per-app deep media controls beyond play/pause.
- Workspace count stays 9 (`persistent-workspaces = 1..9`). The stray "10"
  seen from `list-workspaces --all` is transient, not persistent — no 10th pill.

## Architecture

### Modular bash layout (the "modularized" idea, in bash)

Refactor the single inline `sketchybarrc` toward FelixKratz-style separation,
without changing the language:

- `settings.sh` — NEW. Shared dimensions, fonts, paddings, corner radii,
  animation curve. Sourced by `sketchybarrc` and plugins.
- `colors.sh` — stays the canonical palette (already is). Add semantic accent
  vars (`WIFI_COLOR`, `VOLUME_COLOR`, `MEDIA_COLOR`, `TITLE_COLOR`, …).
- `items/` — NEW dir. One file per item group (`spaces.sh`, `title.sh`,
  `media.sh`, `system.sh`) that `sketchybarrc` sources. `sketchybarrc` becomes
  a thin loader.
- `plugins/` — per-item event scripts (existing + new). Each stays focused.

This gives the modular feel the inspiration shows, while `swap-palette` and the
rest of the theme stack keep reading `colors.sh` unchanged.

### Event model

- Title: `aerospace_workspace_change` (already emitted with `FOCUSED_WORKSPACE`).
- Now-playing: media events (event-driven), no poll.
- Volume / wifi / battery: slow `update_freq` (see Decisions).
- cava: a gated daemon, running only during playback.

## Phase 1 — no external dependencies (ships this session)

### 1. Workspace title

- **Data:** `sketchybar/workspace_names`, one line `N|Name` (e.g.
  `3|dbt / snowflake`). Lives in the symlinked dir, **git-tracked** so names
  are versioned; can be `.gitignore`d if the user prefers ephemeral. Seeded
  with placeholders.
- **Render:** new center item `workspace_title`. `spaces.sh` already computes
  the focused space; it looks up the name and sets the center label. No name →
  `Workspace N` fallback.
- **Accent:** title in lavender (tunable), centered, the visual anchor of
  the bar.

### 2. Rename overlay (themed)

- **Keybind:** `alt-shift-t` (sibling to `alt-t` palette key) →
  `bin/rename-workspace` (installed to `~/.local/bin`, like `palette-picker`).
- **Click:** clicking `workspace_title` in the bar runs the same script.
- **Mechanism:** `choose` is a selector and can't capture new free text, so the
  themed path is **`gum input` in a small floating Ghostty window**, tinted
  Macchiato. Requires `brew install gum` (wire into `bootstrap.sh`) + one
  aerospace float rule for the input window.
- **Flow:** read focused workspace → prompt (pre-filled with current name) →
  write `N|Name` back to `workspace_names` → `sketchybar --trigger
  aerospace_workspace_change` to refresh. Empty / esc = no change.
- **Fallback (documented):** native `osascript display dialog` — instant,
  zero-dep, but generic chrome. Use if the floating window proves clunky.
- **Env note:** the keybind launches with a minimal env; the script must
  `export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"` like `palette-picker`.

### 3. Modern restyle (borrowed look)

- **Right island:** group `volume · wifi · clock · battery` under a bracket
  item with one rounded surface background — the signature grouped look.
- **Accent icons:** distinct Catppuccin accent per widget (see Color map).
  Unified island background + colorful icons (cleaner than many bg tints; can
  dial up per-item bg later if wanted).
- **Animated workspace switches:** `--animate sin 15` on the active pill
  (color/position ease instead of snap).
- **Animated media:** now-playing + cava slide in/out on play/stop.
- **Polish edges:** consistent corner radius + optional `background.border_color`
  accents from `settings.sh`.

### 4. Volume widget

- Right island. `update_freq=3`, reads `osascript -e 'output volume of (get
  volume settings)'` and muted state.
- **Interactive:** click → toggle mute; **scroll** (`mouse.scrolled`,
  `$SCROLL_DELTA`) → raise/lower volume. Icon reflects level/mute.

### 5. Wifi widget

- Connected/disconnected icon is reliable.
- SSID + signal on macOS 26 via `system_profiler SPAirPortDataType` (no sudo,
  still returns name + RSSI; ~1–2 s, so poll **slow**, 30–60 s, plus
  `system_woke`). Falls back to icon-only if the OS redacts the name.
- **Interactive (optional):** click → open Wi-Fi menu / network prefs.

### 6. Battery fix

- Add `update_freq=120` to the existing battery item, keep its events. Kills
  the stale-percentage lag; self-corrects every 2 min. One-line change.

## Phase 2 — gated audio widgets (after their prerequisites)

### 7. Now-playing

- **Install** `media-control` (FelixKratz).
- **Feasibility gate (first step):** test on macOS 26 — Apple has progressively
  locked down MediaRemote. If it returns nothing, **fall back** to AppleScript
  polling Music.app / Spotify (works for those apps; slow-poll only while they
  run).
- **Render:** rounded pill right-of-center, `♪ Title — Artist`, accent color,
  auto-hide when silent.
- **Interactive:** click → play/pause.

### 8. cava visualizer

- **Prerequisite (user GUI step):** create the BlackHole **Multi-Output
  Device** in Audio MIDI Setup (pending Stage-5 item) so cava sees system
  audio — otherwise the bars sit flat.
- **Render:** small daemon runs `cava` in **raw** mode using a **separate**
  config (`cava/config-raw`; the TUI `cava/config` is untouched), maps level
  bytes → `▁▂▃▄▅▆▇` block glyphs → `sketchybar --set cava label=…`.
- **Gating:** runs **only during playback** (tied to now-playing state); killed
  when silent → idle cost stays zero. Throttle to ~15–20 fps for a bar.

## File layout

```
sketchybar/
  sketchybarrc          # thin loader: source settings, colors, items/*
  settings.sh           # NEW shared dimensions/fonts/anim
  colors.sh             # palette + NEW accent semantic vars
  workspace_names       # NEW seed file (live-edited)
  items/                # NEW: item *definitions* (sourced by sketchybarrc)
    spaces.sh  title.sh  media.sh  system.sh
  plugins/              # item *event scripts* (run on triggers)
    spaces.sh           # + center-title update (title render folded in here,
                        #   one event pass; items/title.sh is just its def)
    volume.sh  wifi.sh  # NEW (Phase 1)
    media.sh  cava.sh   # NEW (Phase 2)
    battery.sh  clock.sh  front_app.sh  pomodoro.sh  # existing
bin/rename-workspace    # NEW → ~/.local/bin (themed gum input)
cava/config-raw         # NEW (Phase 2, separate from TUI config)
aerospace/aerospace.toml# + alt-shift-t binding + float rule for input window
bootstrap.sh            # + gum (Phase 1), media-control (Phase 2)
```

## Color / accent map (Macchiato)

| Element | Accent |
|---|---|
| Workspace title | Lavender |
| Active space pill | Mauve bg, Crust fg |
| Now-playing | Green |
| cava bars | Mauve→Sky gradient feel |
| Wifi | Teal |
| Volume | Sky |
| Battery | Semantic (green/peach/red/yellow) |
| Clock | Lavender |
| Pomodoro | Mauve / Red overrun |

## Interactivity map

| Item | Click | Scroll |
|---|---|---|
| Workspace title | Rename overlay | — |
| Space pill | Switch workspace | — |
| Volume | Toggle mute | Volume ± |
| Now-playing | Play / pause | — |
| Wifi | Network prefs (opt) | — |
| Pomodoro | Start / cancel | — |

## Verification & rollback

- **Idle CPU:** rerun the 2026-05-15 acceptance test (idle < 1% combined).
  Record measured idle CPU in `CHANGELOG.md` at the look-tag step.
- **Interaction pass:** click/scroll each interactive item; rename a workspace
  via keybind and via title-click; confirm media auto-hide when silent.
- **Rollback:** every widget is an independent sketchybar item — drop any one
  without touching the rest. `git` reverts the whole change.
- **Look tag:** `tag-look` once it feels right.

## Open risks

1. **Themed input window** — floating `gum` in Ghostty is the fiddliest Phase-1
   piece. Validate early; native dialog fallback documented.
2. **now-playing on macOS 26** — MediaRemote lockdown may force the Music/
   Spotify AppleScript fallback. Test before building the pill.
3. **cava** — blocked until the BlackHole Multi-Output GUI step is done.
4. **wifi SSID** — may be OS-redacted; degrade gracefully to icon-only.

## Backlog updates (on completion)

- Mark Stage-5 cava "in bar" progress; note the Multi-Output GUI step as the
  remaining gate.
- Add a line under Stage-6 polish for the workspace-title memory aid.
