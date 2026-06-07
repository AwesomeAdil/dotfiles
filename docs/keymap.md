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
| Cycle workspace prev/next | `alt + ←/→` | wraps 1↔9. Moved off ctrl-arrows (now shell word-jump); native "Move a space" disabled via `bin/native-mission-control` |
| Swap workspace windows with next/prev | `alt + s` / `alt + shift + s` | swaps focused workspace's windows with adjacent (wraps 1↔9) |
| Focus monitor prev/next | `ctrl + alt + ←/→` | wraps around |
| Move focused window to monitor prev/next | `ctrl + alt + shift + ←/→` | "stronger" = add shift |
| Toggle fullscreen | `alt + f` | |
| Toggle split orientation | `alt + e` | i3 convention |
| Toggle tiles ↔ accordion | `alt + a` | accordion = stacked, one visible (cmd-tab style) |
| Join focused window with neighbor (l/d/u/r) | `alt + ctrl + h/j/k/l` | builds nested layouts (big-left + stacked-right) |
| Balance window sizes | `alt + 0` | reset all siblings to equal size |
| Flatten workspace tree | `alt + shift + r` | unnest containers if layout goes weird |
| Toggle floating | `alt + shift + space` | |
| Close focused window | `alt + shift + q` | |
| Enter resize mode | `alt + r` | `h/j/k/l` resize, `esc/enter` exit |
| Reload WM config | `alt + shift + c` | i3 convention |
| Open app-dock switcher | `alt + d` | shows the bottom dock; then `tab`/`shift-tab` cycle, `enter` launch, `esc`/`alt-d` cancel |
| Open palette picker | `alt + t` | native floating chooser (choose-gui); type/arrow to a palette (8: Catppuccin ×4, Tokyo Night, Gruvbox, Rosé Pine, Nord), `enter` swaps the whole desktop, `esc` cancels |
| Open wallpaper picker | `alt + w` | themed SwiftUI thumbnail grid; arrows browse with live desktop preview, `enter` keeps, `esc` restores. Images live in `~/Pictures/Wallpapers/<palette>/` |
| Open workspace overview | `alt + up` | themed 3×3 grid of all 9 workspaces, each tile painted with its real app icons; arrows move, `1`–`9`/`enter`/click jump, `esc` closes, second `alt-up` dismisses. Replaces native Mission Control |
| Open last doc (Claude reader) | `alt + g` | reopens the most recent spec/plan/explainer Claude wrote in the floating themed reader (`bin/doc-overlay`); `t` jumps sections, `⌘+/⌘-` resize, `esc` closes |
| Notes overlay (Obsidian) | `alt + n` | themed notes surface (`bin/note-overlay`): home list of recent vault notes, `+ New note` to capture into a folder, or open a note to edit in place; `↑↓` move, `⏎` open/save, `esc` back/close |
| Nudge terminal transparency | `alt + [` / `alt + ]` | Ghostty opacity −/+ 0.05, live (floors at 0.30) |

## Conflicts deliberately avoided

- `cmd+*` — heavy macOS / app overlap
- `alt+tab` — macOS app switcher
- `alt+space` solo — common Spotlight rebind target
- `ctrl+←/→` — reserved for shell word-jump (AeroSpace cycles spaces on `alt+←/→` instead)

**Native Mission Control / App Exposé / "Move a space" are disabled** (keyboard
shortcuts + 3-finger vertical swipe) via `bin/native-mission-control`, since they
never reflected AeroSpace workspaces. The `alt + up` overview replaces Mission
Control; freeing `ctrl + ←/→` lets the shell use them for word-jump (see
`zsh/keybindings.zsh`). Reverse with `native-mission-control --on`.

## Forward-compat note

Every binding above is expressible identically in AeroSpace TOML and skhd
`.skhdrc`. A future migration to yabai+skhd is a config-grammar rewrite, not
a re-learn of muscle memory.
