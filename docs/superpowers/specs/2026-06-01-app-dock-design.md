# App dock — sketchybar popup launcher

> ⚠️ **Superseded by `docs/superpowers/specs/2026-06-02-app-dock-switcher-design.md`.**
> This top-bar popup approach was prototyped and rejected; the dock shipped as a
> bottom second-instance sketchybar dock with an app-switcher mode. Kept for history.

Thread B of the Alphonso-inspired desktop polish (BACKLOG Stage 6).
Inspired by `Harman1307/Alphonso` (Linux/MangoWM rice); the *idea* of a
fast visual app launcher is ported, not the Wayland implementation.

## Goal

A toggle-on-demand dock of the user's main apps, reachable without leaning
on the auto-hidden macOS Dock. Press `alt-d` (or click a small launcher
button on the bar) → a horizontal row of app icons drops from the top bar
→ click an app to launch/focus it → dock closes.

Default apps (the current macOS Dock set, "core 6"):
**Firefox, Messages, Calendar, Music, Claude, Ghostty.**

## Non-goals

- Not a true bottom-edge dock. The bar is `position=top`, so the popup
  hangs *down* from it. Functionally a drop-down app palette.
- Not a launcher with search — that's Raycast's job (BACKLOG Stage 4).
- No running-app indicator dots in v1 (deferred enhancement).
- No trackpad-swipe trigger in v1 — that is thread D, which will reuse the
  same `popup.drawing=toggle` call once a gesture bridge is chosen.
- No second sketchybar instance. Multi-instance support is undocumented
  and brittle; rejected in favor of the popup.

## Decision: popup vs second bar vs third-party

| Option | Verdict |
|--------|---------|
| **sketchybar popup** (chosen) | In-stack, themed by `colors.sh`, reuses `icon_map.sh` glyphs, zero permanent screen cost, no new deps. Only cost: drops from the top, not the bottom. |
| Second sketchybar instance at bottom | Would be a "real" bottom dock, but multi-instance is undocumented/fragile. Rejected. |
| Third-party dock (uBar / cDock) or Raycast favorites | Out-of-stack, can't be cleanly themed to Catppuccin, against repo ethos. Rejected. |

Popup API confirmed against the sketchybar docs: `popup.drawing` (on/off,
accepts `toggle`), `popup.horizontal=on` (row layout), `popup.align=center`,
child items added via `position="popup.<anchor>"`.

## Components

**1. Anchor item `dock` (left edge of top bar)**
- A small apps/grid glyph at the far left of the `left` region, before the
  workspace numbers — the conventional "start button" spot.
- Holds the popup config: `popup.horizontal=on`, `popup.align=center`,
  `popup.background.corner_radius=12`, `popup.background.color=$SURFACE0`,
  `popup.background.border_color=$MAUVE` (accent, matches active space + borders).
- `click_script="sketchybar --set dock popup.drawing=toggle"` so the button
  itself toggles the dock (keyboard route is `alt-d`, below).
- The dock section must be added to `sketchybarrc` **before** the spaces
  loop so the launcher sits at the far left of the `left` region (sketchybar
  orders items left-to-right by add order).

**2. Launcher children `dock.<app>` (popup contents)**
- One per core-6 app, added with `position=popup.dock`.
- Icon = the app's `sketchybar-app-font` glyph via `__icon_map "<app>"`
  (sourced from `icon_map.sh`, same path `front_app.sh`/`spaces.sh` use).
- `click_script="open -a '<app>'; sketchybar --set dock popup.drawing=off"`
  — `open -a` launches or focuses; the dock then closes.

**3. Toggle keybind (aerospace)**
- `alt-d = 'exec-and-forget /opt/homebrew/bin/sketchybar --set dock popup.drawing=toggle'`
- `alt-d` is currently free in `aerospace.toml` (mnemonic: *dock*).
- Fallback: if the installed sketchybar build does not honor
  `popup.drawing=toggle`, replace with a 2-line helper that reads the
  current state (`sketchybar --query dock | jq -r '.popup.drawing'`) and
  sets the opposite. Confirm `toggle` works during verification step 5.

## Repo layout

| File | Change |
|------|--------|
| `sketchybar/sketchybarrc` | New `# ---- dock ----` section: source `icon_map.sh`, add the `dock` anchor item, loop over the core-6 adding `dock.<app>` popup children. Mirrors the existing `for sid in 1..9` spaces loop. |
| `aerospace/aerospace.toml` | Add the `alt-d` binding under `[mode.main.binding]`. |
| `docs/keymap.md` | Document `alt-d` → toggle app dock. |
| `CHEATSHEET.md` | Add the `alt-d` shortcut so the user reinforces it. |

No new colors, fonts, scripts, or external dependencies. The app list lives
inline in `sketchybarrc` as a bash array, edited by hand to add/remove/reorder.

## Data flow

```
alt-d  ──► aerospace exec-and-forget ──► sketchybar --set dock popup.drawing=toggle
click launcher button (dock anchor) ──► same toggle
                                          │
                                          ▼
                         popup shows horizontal row of 6 glyphs
                                          │
              click dock.<app> ──► open -a "<app>"  +  popup.drawing=off
```

Glyphs resolve at config-load time: `sketchybarrc` sources `icon_map.sh`
and calls `__icon_map` per app to set each child's `icon`. All 6 apps are
already present in `icon_map.sh` (verified).

## Visual style (Catppuccin Macchiato)

- Popup background: `$SURFACE0` with `corner_radius=12` and a `$MAUVE`
  accent border. (`$MANTLE` is a darker alternative if `$SURFACE0` blends
  too much with `$ITEM_BG_COLOR`, which equals `$SURFACE0`.)
- Launcher glyphs: `sketchybar-app-font` at ~18pt, `icon.color=$ICON_COLOR`.
- Anchor button: a Nerd Font apps/grid glyph (e.g. `󰀻`) at ~15pt,
  `icon.color=$ICON_COLOR`, matching the bar's existing item styling.
- Reuse existing `colors.sh` exports only (`$SURFACE0`, `$SURFACE1`,
  `$MAUVE`, `$ICON_COLOR`, etc.); no new palette entries.

## Verification

1. Reload: `sketchybar --reload` and `aerospace reload-config` (`alt-shift-c`).
2. Press `alt-d` → a centered popup of 6 app glyphs drops from the bar.
3. Click each glyph → the correct app launches/focuses **and** the dock closes.
4. Click the left-edge launcher button → toggles the same popup.
5. Press `alt-d` again with the popup open → it closes.
6. Confirm no regression to existing top-bar items (spaces, front_app,
   pomodoro, clock, battery).

## Deferred enhancements (future sessions)

- Running-app indicator (dot/underline) on apps with open windows, driven by
  `aerospace list-windows --all` app names on `front_app_switched`.
- Auto-close the popup on focus-loss.
- Trackpad-swipe trigger (thread D) firing the same toggle.
- Data-drive the app list from a small config file shared with a future
  wallpaper/theme picker (thread A).

## BACKLOG updates

On completion, tick thread B in BACKLOG Stage 6 and (optionally) tag the
look via the `tag-look` skill.
