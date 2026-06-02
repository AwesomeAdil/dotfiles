# App dock — bottom sketchybar instance + switcher mode

Thread B of the Alphonso-inspired desktop polish (BACKLOG Stage 6).
As-built design, 2026-06-02. Supersedes the 2026-06-01 top-bar-popup spec —
that approach was prototyped and rejected (see **History**).

## Goal

A bottom, macOS-Dock-like launcher for the 6 main apps that also behaves like
the macOS **App Switcher** (⌘Tab): summon with `⌥D`, `Tab` through highlighted
icons, `Enter` to launch. Apps (DRY in `bottom_bar/apps.sh`):
Firefox, Messages, Calendar, Music, Claude, Ghostty.

## Architecture

- **Second sketchybar instance "bottom_bar".** sketchybar derives its config
  dir from the binary name, so a renamed binary symlink
  (`~/.local/bin/bottom_bar` → `sketchybar`) makes it read
  `~/.config/bottom_bar/sketchybarrc` (→ repo `bottom_bar/`). The bar is
  `position=bottom`, transparent, with a centered rounded **bracket island**
  drawn behind 6 large `sketchybar-app-font` glyphs. Reuses the top bar's
  `colors.sh` + `icon_map.sh` (no duplication). Boots `hidden=on`.
- **Switcher = an AeroSpace `dock` mode + one engine script** (`switch.sh`).
  `⌥D` in main mode runs `switch.sh open` → show dock, highlight app 0,
  `aerospace mode dock`. In `dock` mode: `tab`/`shift-tab` → `switch.sh
  next`/`prev` (move highlight; index in `$TMPDIR/bottom_bar_switch_index`),
  `enter` → `switch.sh select` (`open -a`, hide, `aerospace mode main`),
  `esc`/`alt-d` → `switch.sh cancel`. A mouse-click on an icon also launches
  and exits the mode (`click_script` ends with `aerospace mode main`).
- **Why not true hold-release (exact ⌘Tab):** AeroSpace is press-only; real
  hold/release needs Hammerspoon/Karabiner (a new dependency). Rejected — you
  tap `Tab`/`Enter` instead.
- **Why a second instance, not the existing top bar:** sketchybar is one bar
  per instance; running a separate named instance is the supported multi-bar
  path (v2.15.1+). Confirmed working on v2.23.0.

## Highlight

Selected item gets `background.drawing=on background.color=$SURFACE2
background.border_color=$MAUVE background.border_width=2
background.corner_radius=14 background.height=44`; all others `drawing=off`.
(Note: in `--query` output this lives at `.geometry.background.drawing`.)

## Files

| File | Role |
|------|------|
| `bottom_bar/sketchybarrc` | dock bar + island + launcher items; boots hidden |
| `bottom_bar/apps.sh` | shared `DOCK_APPS` list/order (sourced by both below) |
| `bottom_bar/switch.sh` | switcher engine: `open\|next\|prev\|select\|cancel` |
| `bottom_bar/local.bottom_bar.plist` | LaunchAgent — autostart at login |
| `aerospace/aerospace.toml` | `alt-d` (main) + `[mode.dock.binding]` |
| `install.sh` | config symlink, renamed-binary symlink, plist link + `launchctl` load |
| `docs/keymap.md`, `CHEATSHEET.md` | `alt-d` switcher keys |

## Verification

1. `bottom_bar --reload`; `aerospace reload-config` (validates `[mode.dock.binding]`,
   incl. the `tab` key — confirmed accepted on v0.20.3-Beta).
2. `switch.sh open/next/prev/cancel` flips `bar.hidden` and moves
   `.geometry.background.drawing` across `dock.<app>` items.
3. `aerospace mode dock`/`main` return exit 0; `aerospace list-modes` shows
   `dock`, `main`, `resize`.
4. Interactive: `⌥D` → dock appears, first app highlighted; `Tab`/`⇧Tab` move
   the highlight; `Enter` launches + hides + returns to normal keys; `Esc`/`⌥D`
   cancel; mouse-click launches + exits. Top bar + existing binds unaffected.
5. Reboot: once the LaunchAgent is loaded, `bottom_bar` starts hidden at login.

## Known follow-ups

- LaunchAgent must be loaded once (`launchctl bootstrap` or `./install.sh`) to
  activate autostart on the current machine.
- Deferred (future sessions): running-app indicator dots; hover magnification
  (would need Hammerspoon); trackpad-swipe trigger (thread D) firing
  `switch.sh open`; sharing the app list with a wallpaper/theme picker (thread A).

## History

2026-06-01 first attempted a **top-bar popup** anchored to a small left-edge
button (spec `2026-06-01-app-dock-design.md`, plan `2026-06-01-app-dock.md`).
The user wanted a bottom, OS-like dock, so that approach was reverted in favor
of this second-instance bottom dock, then extended into the switcher.
