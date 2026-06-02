# Palette picker overlay — omarchy-style theme menu

Inspired by **omarchy** (DHH's Hyprland setup, as surfaced via `omarchy-mac`).
The *idea* ported here is omarchy's keybind-triggered theme overlay
(`omarchy-theme-menu` → Walker dmenu → `omarchy-theme-set`), reimplemented
natively on this macOS stack (AeroSpace + Ghostty + sketchybar). The Wayland
implementation is **not** ported — only the UX.

## Goal

Press `alt-t` → a small floating overlay lists the Catppuccin variants →
arrow through them and **Ghostty recolors live** → press **enter** to commit
the palette across the whole desktop (ghostty, sketchybar, starship, cava,
borders) instantly → press **esc** to cancel with no change.

This is the user-facing layer on top of the existing `swap-palette` logic,
with the logic extracted from a Claude-only skill into a standalone script so
a keybind can fire it with no AI in the loop.

## Non-goals

- **No WM window animations.** AeroSpace is a tiling WM that ships zero
  window-motion animation by design (it rides native macOS Spaces). The
  "animation" half of the omarchy inspiration is not feasible here and is
  explicitly dropped. (A sketchybar element flourish on theme-change is the
  only in-stack animation avenue; deferred, not in v1.)
- **No new palettes in this work.** Scope is the existing 4 Catppuccin
  variants. Adding Tokyo Night / Gruvbox / etc. stays the skill's authoring
  path (it writes a new `palettes/*.sh`).
- **No auto-commit.** The full swap leaves the working tree modified for the
  user to review; it does not `git commit`. (Respects the repo's "review
  diffs, one change at a time" rule.)
- **No full live preview.** Only Ghostty previews on highlight (cheap, no
  flicker). Bar/borders/cava swap only on enter — they need full restarts
  that would flicker on every keystroke.
- **No light/dark auto-switching or scheduling.**

## Decision: overlay mechanism

Driven by the chosen UX (live terminal preview, commit on enter):

| Option | Verdict |
|--------|---------|
| **`fzf` in a floating Ghostty window** (chosen) | The picker window *is* a Ghostty window, so the `SIGUSR2` recolor-on-highlight repaints the picker itself — **live preview is free**. Reuses `fzf` (already installed, user-favored). No new deps. |
| sketchybar popup menu | No keyboard browse-with-preview; can't recolor on highlight. Mouse-only. Rejected. |
| Native chooser (`choose-gui`) | New dependency, emits no per-highlight `focus` event, so no live preview. Rejected. |

Feasibility confirmed:
- **Ghostty 1.3.1** reloads config on `SIGUSR2` (supported since 1.2);
  `kill -USR2 <ghostty pids>` recolors **all** Ghostty windows at once, no
  window focus needed. ⚠️ Only `SIGUSR2` — any other signal crashes Ghostty,
  so the script must send exactly that signal, guarded.
- **fzf 0.70.0** supports the `focus:` bind event used for live preview.
- `alt-t` is currently free in `aerospace.toml` (mnemonic: *theme*).

## Components

**1. Palette data files — `palettes/catppuccin-<variant>.sh` (×4)**
- One per variant: `latte`, `frappe`, `macchiato`, `mocha`.
- Holds the canonical named colors as the 26 `export NAME=0xff…` lines
  (identical to the current `sketchybar/colors.sh` block — see the existing
  `references/catppuccin-*.md`), plus two scalars: the Ghostty theme name
  (`GHOSTTY_THEME="Catppuccin Macchiato"`) and the starship palette name
  (`STARSHIP_PALETTE="catppuccin_macchiato"`).
- The engine derives every per-tool format from these: starship/cava/borders
  hex = the sketchybar value with the `0xff` stripped to `#rrggbb`; the
  cava gradient and borders accent are selected by **named** color (e.g.
  `MAUVE`, `LAVENDER`) so they stay correct across variants.
- This is the single source of truth — migrated from the skill's
  `references/catppuccin-*.md` tables. To prevent two sources of truth from
  drifting (the entire point of this refactor), the raw **hex tables in the
  `references/*.md` files are deleted**; any unique prose worth keeping (the
  cava light-vs-dark gradient guidance) is folded into a comment block in the
  data files. The `palettes/*.sh` files are authoritative thereafter.

**2. The engine — `bin/swap-palette`**
- `swap-palette <variant>` — full swap. Sources
  `palettes/catppuccin-<variant>.sh`, then rewrites all six targets exactly
  as the skill does today:
  - `ghostty/config` line 1 → `theme = "$GHOSTTY_THEME"`
  - `sketchybar/colors.sh` → the 26 exports + `BAR_COLOR`
  - `sketchybar/sketchybarrc` → `# Catppuccin <Variant>` header comment
  - `starship/starship.toml` → `palette =` line, `[palettes.…]` block name,
    all hex values
  - `cava/config` → gradient (named-color driven; light vs dark aware) +
    comment
  - `borders/bordersrc` → `active_color=` accent + comment
  - then reloads (see Data flow). Prints a `tag-look` hint. **No commit.**
- `swap-palette --ghostty-only <variant>` — rewrite only the ghostty theme
  line + `kill -USR2` the Ghostty process(es). Fast; used for live preview.
- `swap-palette --list` — emit the variant names (one per line), pretty
  labels optional. Drives the picker and is the parity hook for tests.

**3. The overlay — `bin/palette-picker`**
- Capture the current variant first (read from `ghostty/config` line 1) for
  cancel-restore.
- `swap-palette --list | fzf --prompt 'palette ' --height 100% \
     --bind 'focus:execute-silent(swap-palette --ghostty-only {})'`
  (window dimensions tuned small; layout/colors are visual details for impl).
- On **enter** (fzf exit 0 with a selection) → `swap-palette <selection>`.
- On **esc** (fzf non-zero) → `swap-palette --ghostty-only <original>` to
  restore the live-previewed Ghostty back to where it started.
- Either way the launching Ghostty window then exits (the `ghostty -e`
  process ending closes it).

**4. PATH symlinks**
- `~/.local/bin/swap-palette` and `~/.local/bin/palette-picker` → the repo
  `bin/` scripts (matches the existing `~/.local/bin/bottom_bar` convention).
- Added to `install.sh` alongside the other symlinks.

**5. AeroSpace keybind + float rule — `aerospace.toml`**
- `alt-t = 'exec-and-forget ghostty --title=palette-picker -e palette-picker'`
  (exact Ghostty CLI flags confirmed at impl time; `--title`/class used so
  the float rule targets only this window).
- A window-detect/float rule so the picker window floats, centered, small —
  rather than tiling into the layout.

## Skill becomes a thin wrapper

`/.claude/skills/swap-palette/SKILL.md` is rewritten so the **swap procedure
delegates to `bin/swap-palette <variant>`** instead of hand-editing six
files. Script + `palettes/*.sh` become the single source of truth — the skill
and the actual behavior can no longer drift. The skill retains its
higher-value role: the **"add a new (non-Catppuccin) palette"** authoring
path, which now means "create a new `palettes/<name>.sh` data file" (and
confirm a matching `ghostty +list-themes` name).

## Repo layout

| File | Change |
|------|--------|
| `palettes/catppuccin-{latte,frappe,macchiato,mocha}.sh` | New. Per-variant named-color data + ghostty/starship name scalars. |
| `bin/swap-palette` | New. The engine (`<variant>` / `--ghostty-only` / `--list`). |
| `bin/palette-picker` | New. The fzf overlay launcher with live preview + cancel-restore. |
| `install.sh` | Symlink `bin/swap-palette`, `bin/palette-picker` → `~/.local/bin/`. |
| `aerospace/aerospace.toml` | `alt-t` binding + float rule for the picker window. |
| `.claude/skills/swap-palette/SKILL.md` | Rewrite to delegate to `bin/swap-palette`; keep new-palette authoring path. |
| `docs/keymap.md` | Document `alt-t` → palette picker. |
| `CHEATSHEET.md` | Add the `alt-t` shortcut. |

No new external dependencies (ghostty, fzf, aerospace, sketchybar all present).

## Data flow

```
alt-t ──► aerospace exec-and-forget ──► ghostty -e palette-picker  (floating)
                                              │
                              palette-picker reads `swap-palette --list`
                                              │
                                          fzf overlay
              ┌───────────────────────────────┼───────────────────────────────┐
        [arrow / focus]                     [enter]                          [esc]
   swap-palette --ghostty-only {hover}   swap-palette {choice}     swap-palette --ghostty-only {orig}
   → rewrite ghostty theme line          → rewrite all 6 configs   → restore ghostty theme line
   → kill -USR2 ghostty                  → reload each tool        → kill -USR2 ghostty
   → every ghostty window recolors          • sketchybar --reload  → window closes, desktop unchanged
     (incl. the picker itself)              • borders: pkill+relaunch
                                            • cava: kill+relaunch (skip if not running)
                                            • ghostty: kill -USR2
                                            • starship: none (next prompt)
                                          → print tag-look hint (no commit)
                                          → window closes
```

## Edge cases / safety

- **Signal safety:** send **only** `SIGUSR2`; resolve Ghostty PIDs defensively
  (`pgrep -x ghostty` or the `.app` binary path) and no-op if none found.
- **Cancel is non-destructive:** esc restores the pre-preview Ghostty palette;
  bar/borders/cava were never touched during preview.
- **Daemon not running:** cava/borders reload steps skip silently if the
  process isn't up (don't error the swap).
- **Working tree after enter:** all 6 files modified, uncommitted, ready for
  the user to diff. Script prints the `tag-look` suggestion.
- **starship** needs no reload (picked up next prompt) — don't try to signal it.

## Verification

1. `swap-palette --list` → exactly the 4 variants.
2. **Parity:** from a known Macchiato baseline, `swap-palette mocha` then
   `git diff` produces the *same 6-file change* the skill produces today
   (the recent `ff2b7ae style: switch palette … Macchiato` commit and the
   `references/*.md` tables are the oracle).
3. `swap-palette --ghostty-only latte` → `git diff` touches **only**
   `ghostty/config`; running Ghostty windows recolor.
4. Manual picker run (`alt-t`): arrow → Ghostty (incl. picker) recolors live;
   **esc** → restored to start; **enter** → full desktop swap, window closes,
   `tag-look` hint printed.
5. No regression: existing sketchybar items, borders, and AeroSpace bindings
   still work after a swap.

## Deferred enhancements (future sessions)

- sketchybar flourish animation on theme change (the one in-stack "animation").
- Click-to-open the picker from a sketchybar item (mouse route).
- Non-Catppuccin palettes via the skill's authoring path.
- Optional `--commit` flag if the user later wants one-keystroke commits.
- Wallpaper swap bundled into the palette change (omarchy themes set both).

## BACKLOG updates

On completion, note the picker under the desktop-polish backlog and
(optionally) `tag-look` the result.
