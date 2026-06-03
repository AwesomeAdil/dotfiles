---
name: set-wallpaper
description: Use when the user wants to change the desktop wallpaper, organize wallpapers by palette, or adjust terminal transparency. Wraps the set-wallpaper / set-opacity engines and the ⌥W picker overlay.
---

# Wallpaper + transparency

Wallpapers live OUTSIDE the repo under `~/Pictures/Wallpapers/<palette>/`
(one folder per palette slug: `latte frappe macchiato mocha tokyo-night
gruvbox rose-pine nord`). The repo owns the tooling, not the images.

## Change the wallpaper

- Interactive: press `⌥W` for the themed thumbnail overlay (live preview;
  enter keeps, esc restores). See `bin/wallpaper-picker`.
- Scripted:
  - `set-wallpaper <path>` — set a specific image
  - `set-wallpaper --random <palette>` — random from one palette
  - `set-wallpaper --list [palette]` — list available wallpapers
  - `set-wallpaper --restore` — revert to the previous wallpaper

## Add wallpapers to a palette

Drop image files (`.jpg/.jpeg/.png/.heic`) into the matching palette folder,
e.g. snowy/arctic shots → `~/Pictures/Wallpapers/nord/`. They appear in the
`⌥W` overlay immediately — no rebuild needed.

## Terminal transparency

- `⌥[` more opaque, `⌥]` more transparent (live, floors at 0.30).
- Scripted: `set-opacity 0.80`, `set-opacity --up`, `set-opacity --down`,
  `set-opacity --current`. Edits `ghostty/config` and reloads via SIGUSR2.

## Coupling (opt-in, default OFF)

`swap-palette` does not change the wallpaper by default. To also set a
palette's wallpaper on swap, the opt-in hook is `PALETTE_SET_WALLPAPER=1`
(documented in the wallpaper spec) — left off so the user picks by feel.

If the user is happy with a wallpaper + opacity combo, suggest the
`tag-look` skill to snapshot it.
