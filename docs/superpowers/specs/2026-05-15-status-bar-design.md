# Status bar — minimal sketchybar

**Date:** 2026-05-15
**Owner:** adil
**Status:** Approved, ready for implementation

## Goal

Replace the macOS native menu bar with a minimal, event-driven sketchybar
configuration styled to match the rest of the Catppuccin Mocha terminal setup.
Idle CPU usage must be near 0% — no polling scripts of any kind.

## Non-goals

- Full feature parity with the FelixKratz/community presets
- Multi-display support (single bar on the primary display only)
- Per-space app icons (numbers only)
- Hot-reload during editing (`brew services restart sketchybar` is fine)
- Volume / mic / brew-outdated / CPU / weather / github-notifications widgets

## Decision: sketchybar vs Spaceman

sketchybar wins because the chosen item set has 4 entries (Spaces + Active
app + Battery + Clock). Spaceman is space-only and stays on `BACKLOG.md` as
the documented fallback if sketchybar ever feels heavy.

## Items (4)

| Position | Item | Trigger | Cost |
|---|---|---|---|
| Left | Spaces 1–4 | `space_change`, `display_change` | Event-driven, fires only on space switch |
| Left | Active app | `front_app_switched` | Event-driven, uses `$INFO` env var |
| Right | Battery | `power_source_change` + `system_woke` | Event-driven, one `pmset -g batt` per event |
| Right | Clock | `update_freq=60` | sketchybar's internal scheduler (not a polling shell loop) |

Explicitly excluded (no polling): cpu, wifi, brew outdated, media/now-playing,
weather, github notifications.

## Repo layout

```
~/dotfiles/
└── sketchybar/
    ├── sketchybarrc          # main config, top-level bar + defaults
    ├── colors.sh             # Catppuccin Mocha palette
    └── plugins/
        ├── space.sh
        ├── front_app.sh
        ├── battery.sh
        └── clock.sh
```

`install.sh` adds one new symlink: `~/.config/sketchybar` → `~/dotfiles/sketchybar/`.

## Pre-install cleanup

`~/.config/sketchybar/` currently contains the FelixKratz preset from
2026-03-17 (~16 items + a C helper binary + polling scripts). **Action:**
`rm -rf ~/.config/sketchybar` before the new symlink is created. No archive
requested — the user has never run this config.

## Install dependencies

```sh
brew tap FelixKratz/formulae
brew install sketchybar
```

Service start: `brew services start sketchybar`.

Font: JetBrains Mono Nerd Font (already on the machine for Ghostty).

## Visual style (Catppuccin Mocha)

```
┌─────────────────────────────────────────────────────────────────────────┐
│  ● 1  2  3  4        Ghostty                          🔋 85%   14:32   │
└─────────────────────────────────────────────────────────────────────────┘
```

- Position: `top`, height `30`, padding `4`
- Bar background: `base` (`#1e1e2e`) at ~90% opacity → `0xe61e1e2e`
- Active space pill: `mauve` (`#cba6f7`) bg, `crust` (`#11111b`) text
- Inactive spaces: `surface0` (`#313244`) bg, `subtext1` (`#bac2de`) text
- Front app + clock labels: `text` (`#cdd6f4`)
- Battery: `green` ≥50%, `peach` 20–49%, `red` <20%, `yellow` while charging
- Font: `JetBrainsMono Nerd Font:Bold:13.0`

## Verification

Acceptance test, run after `brew services start sketchybar`:

1. Leave the laptop idle for 60 seconds.
2. Open Activity Monitor → CPU tab, sort by %CPU.
3. Locate `sketchybar` (and any helper script processes spawned by the
   four items above).
4. Pass criteria: each process <0.5% idle CPU, combined <1%.
5. Record measured idle CPU in the `CHANGELOG.md` entry created during the
   look-tag step.

If the test fails, the design has regressed to "heavy preset" territory.
Rollback path: `brew services stop sketchybar && rm ~/.config/sketchybar`.

## BACKLOG updates

- Move Stage-2 "Status bar — Spaceman vs sketchybar" out of "Queued — next
  sessions" and replace it with a single line under "Ideas / maybe-someday":
  `Spaceman as fallback if sketchybar ever feels heavy`.
- Delete `docs/next-sessions/02-status-bar.md` — the spec it pointed to is
  now this document.

## Post-install

Tag a `look/<name>` via the `tag-look` skill once the verification step
passes and the bar feels right. CHANGELOG entry should record idle CPU%.
