# More palettes — Tokyo Night, Gruvbox, Rosé Pine, Nord

Extends the shipped `alt-t` palette picker (spec: `2026-06-02-palette-picker-overlay-design.md`)
from 4 Catppuccin variants to 8 palettes, and makes the engine **data-driven**
so future palettes are a pure drop-in. Deeper enhancements (per-theme wallpaper,
per-variant customization, light variants of the new palettes) stay deferred —
see BACKLOG Stage 6-A.

## Goal

Add **Tokyo Night**, **Gruvbox**, **Rosé Pine**, **Nord** (dark variants) to the
picker. `alt-t` then lists 8; enter swaps the whole stack as today. Adding a 9th
palette later = drop one `palettes/<slug>.sh` file, nothing else.

## Non-goals

- No per-theme wallpaper (deferred).
- No light variants of the new palettes (Rosé Pine Dawn, Gruvbox Light, …).
- No deeper per-variant customization UI.
- No new picker UX — same choose-gui overlay, same commit-on-enter.
- No changes to the swap *mechanism* (apply/reload stays identical).

## Architecture: make the engine data-driven

Today `bin/swap-palette` hardcodes the 4 Catppuccin slugs, a `catppuccin-`
filename prefix, and the literal string `Catppuccin` in several places. Four
contained changes generalize it (the swap/reload logic is untouched):

1. **Filename = slug (drop the prefix).** Rename
   `palettes/catppuccin-{latte,frappe,macchiato,mocha}.sh` →
   `palettes/{latte,frappe,macchiato,mocha}.sh` (via `git mv`, preserves history).
   `swap-palette mocha` still works — no UX change.
2. **Discover by glob.** `list_variants` / `current_variant` iterate
   `"$DOTFILES"/palettes/*.sh` (shell-sorted, alphabetical) instead of a
   hardcoded list. `load_variant` reads `palettes/$slug.sh`. `usage` lists
   variants dynamically.
3. **Generalize the starship block boundary.** `apply_starship`'s awk currently
   matches `^\[palettes\.catppuccin_` to find where to truncate. Change to
   `^\[palettes\.` (any palette name) so a `[palettes.tokyo_night]` block is
   found and replaced cleanly (otherwise the old block duplicates).
4. **Generalize comment relabeling.** The 5 `sed "s|Catppuccin [A-Z][a-zé]*|…|"`
   lines only match a single-word Catppuccin variant — they'd strand
   `# Catppuccin Macchiato` comments when swapping to "Tokyo Night". Replace
   with an **old-label → new-label** substitution: `full_swap` captures the
   *current* palette's `VARIANT_LABEL` (read **before** `apply_ghostty` mutates
   the ghostty theme line) and each `apply_*` does
   `sed "s|$OLD_LABEL|$VARIANT_LABEL|g"`. Palette display names contain no
   sed-special characters, so this is safe. If the current variant can't be
   determined, the relabel is skipped (colors still apply; comment is cosmetic).

### Labels become full names
`VARIANT_LABEL` changes from `Macchiato` → `Catppuccin Macchiato` (and the new
palettes are `Tokyo Night`, `Gruvbox`, `Rosé Pine`, `Nord`). This makes the
picker readable once palettes from different families are mixed, and it's the
string the old→new relabel matches on. The existing live configs already say
`Catppuccin Macchiato`, so the first post-change swap relabels correctly.

## Color data — 26-role mappings (verified)

Each palette fills Catppuccin's 26 roles: **14 accents by hue**, **12 mono ramp
by lightness** (verified strictly monotonic lightest→darkest). Values come from
each project's official source (folke/tokyonight.nvim Night, morhetz/gruvbox
dark, rose-pine/palette main, nordtheme.com). Accents that a palette lacks reuse
the nearest hue (noted). Ghostty theme names verified to resolve exactly:
`TokyoNight Night`, `Gruvbox Dark`, `Rose Pine`, `Nord`.

### Tokyo Night (`tokyo-night.sh`) — `GHOSTTY_THEME="TokyoNight Night"`, `STARSHIP_PALETTE="tokyo_night"`
ROSEWATER #ff9e64 · FLAMINGO #ff9e64 · PINK #ff007c · MAUVE #bb9af7 · RED #f7768e ·
MAROON #db4b4b · PEACH #ff9e64 · YELLOW #e0af68 · GREEN #9ece6a · TEAL #1abc9c ·
SKY #7dcfff · SAPPHIRE #2ac3de · BLUE #7aa2f7 · LAVENDER #9d7cd8 · TEXT #c0caf5 ·
SUBTEXT1 #b4bee6 · SUBTEXT0 #a9b1d6 · OVERLAY2 #8e96bc · OVERLAY1 #737aa2 ·
OVERLAY0 #565f89 · SURFACE2 #414868 · SURFACE1 #3b4261 · SURFACE0 #292e42 ·
BASE #1a1b26 · MANTLE #16161e · CRUST #0c0e14
`BORDER_ACCENT=MAUVE` · `CAVA_GRADIENT=(BLUE SAPPHIRE LAVENDER MAUVE PINK MAUVE)`
(no warm split → orange reused for rosewater/flamingo/peach; red1 → maroon; SUBTEXT1/OVERLAY2 interpolated.)

### Gruvbox (`gruvbox.sh`) — `GHOSTTY_THEME="Gruvbox Dark"`, `STARSHIP_PALETTE="gruvbox"`
ROSEWATER #d3869b · FLAMINGO #fb4934 · PINK #d3869b · MAUVE #d3869b · RED #fb4934 ·
MAROON #cc241d · PEACH #fe8019 · YELLOW #fabd2f · GREEN #b8bb26 · TEAL #8ec07c ·
SKY #83a598 · SAPPHIRE #83a598 · BLUE #83a598 · LAVENDER #83a598 · TEXT #fbf1c7 ·
SUBTEXT1 #ebdbb2 · SUBTEXT0 #d5c4a1 · OVERLAY2 #bdae93 · OVERLAY1 #a89984 ·
OVERLAY0 #928374 · SURFACE2 #7c6f64 · SURFACE1 #504945 · SURFACE0 #3c3836 ·
BASE #282828 · MANTLE #222424 · CRUST #1d2021
`BORDER_ACCENT=PEACH` · `CAVA_GRADIENT=(YELLOW PEACH RED MAROON PEACH YELLOW)`
(bright accents for on-dark legibility; bright_purple covers mauve/pink/rosewater; bright_blue covers all of blue/sapphire/sky/lavender; orange = signature → border. MANTLE interpolated.)

### Rosé Pine (`rose-pine.sh`) — `GHOSTTY_THEME="Rose Pine"`, `STARSHIP_PALETTE="rose_pine"`
ROSEWATER #ebbcba · FLAMINGO #ebbcba · PINK #eb6f92 · MAUVE #c4a7e7 · RED #eb6f92 ·
MAROON #eb6f92 · PEACH #f6c177 · YELLOW #f6c177 · GREEN #9ccfd8 · TEAL #9ccfd8 ·
SKY #9ccfd8 · SAPPHIRE #31748f · BLUE #31748f · LAVENDER #c4a7e7 · TEXT #e0def4 ·
SUBTEXT1 #c6c3dc · SUBTEXT0 #aba8c3 · OVERLAY2 #908caa · OVERLAY1 #7f7b98 ·
OVERLAY0 #6e6a86 · SURFACE2 #524f67 · SURFACE1 #403d52 · SURFACE0 #26233a ·
BASE #191724 · MANTLE #14131e · CRUST #100e16
`BORDER_ACCENT=MAUVE` · `CAVA_GRADIENT=(SAPPHIRE TEAL MAUVE PINK ROSEWATER MAUVE)`
(near 1:1 — iris hue 267° == Catppuccin mauve → mauve+lavender; love → red/maroon/pink; rose → rosewater/flamingo; gold → peach/yellow; foam → green/teal/sky; pine → sapphire/blue. SUBTEXT/OVERLAY1 interpolated; MANTLE/CRUST darkened below base.)

### Nord (`nord.sh`) — `GHOSTTY_THEME="Nord"`, `STARSHIP_PALETTE="nord"`
ROSEWATER #d08770 · FLAMINGO #d08770 · PINK #b48ead · MAUVE #b48ead · RED #bf616a ·
MAROON #bf616a · PEACH #d08770 · YELLOW #ebcb8b · GREEN #a3be8c · TEAL #8fbcbb ·
SKY #88c0d0 · SAPPHIRE #81a1c1 · BLUE #5e81ac · LAVENDER #81a1c1 · TEXT #eceff4 ·
SUBTEXT1 #e5e9f0 · SUBTEXT0 #d8dee9 · OVERLAY2 #aeb5c3 · OVERLAY1 #8b93a3 ·
OVERLAY0 #687183 · SURFACE2 #4c566a · SURFACE1 #434c5e · SURFACE0 #3b4252 ·
BASE #2e3440 · MANTLE #252a33 · CRUST #1c1f26
`BORDER_ACCENT=SAPPHIRE` · `CAVA_GRADIENT=(BLUE SAPPHIRE TEAL SKY MAUVE BLUE)`
(Frost → cyan-blue band: nord7 teal, nord8 sky, nord9 sapphire/lavender, nord10 blue; Aurora → warm: nord15 mauve/pink, nord11 red/maroon, nord12 peach/rosewater/flamingo. Frost-blue = signature → border. OVERLAY2/1/0 + MANTLE/CRUST interpolated across Nord's grey gaps.)

## Files touched

| File | Change |
|---|---|
| `palettes/{latte,frappe,macchiato,mocha}.sh` | `git mv` (drop `catppuccin-` prefix); `VARIANT_LABEL` → full `Catppuccin <X>` |
| `palettes/{tokyo-night,gruvbox,rose-pine,nord}.sh` | new data files (tables above) |
| `bin/swap-palette` | glob discovery, `$slug.sh` load path, dynamic `usage`, awk `^\[palettes\.`, old→new comment relabel |
| `bin/palette-picker` | unchanged logic; fallback slug stays `macchiato` (still exists) |
| `test/swap-palette.bats` | fixture paths → `$slug.sh`; `--list` now 8; add a foreign-palette parity test (tokyo-night: mauve/base/ghostty-theme/border accent correct, no stranded `Catppuccin` comment) |
| `.claude/skills/swap-palette/SKILL.md` | list 8 palettes; note drop-in authoring (`palettes/<slug>.sh`, no prefix) |
| `docs/keymap.md`, `CHEATSHEET.md` | note "8 palettes" |

No new dependencies. Built on `main` with scoped per-task commits, TDD + subagent review (same flow as the picker).

## Edge cases / risk

- **Imperfect 26-role mapping** for foreign palettes: roles like rosewater/flamingo/maroon
  have no exact Gruvbox/Nord equivalent (reused nearest hue). The configs mostly *use*
  mauve/blue/text/surface*/base, which are mapped accurately; verify each swap renders
  coherently during build.
- **Borders comment residue:** old→new relabel leaves the literal accent word
  (e.g. `# Tokyo Night Mauve — focused window`) which may not match a palette whose
  `BORDER_ACCENT` ≠ MAUVE (Gruvbox/Nord). Cosmetic only; accepted (templating the
  accent word is YAGNI).
- **starship `[palettes.*]` assumed last block** — unchanged assumption from the
  original engine, already verified true.
- **First swap after rename** relabels from the live `Catppuccin Macchiato` comments,
  which match macchiato.sh's new `VARIANT_LABEL`. Confirmed consistent.

## Verification

1. `swap-palette --list` → 8 slugs.
2. Parity on a clean `git archive` copy (`PALETTE_RELOAD=0`, `DOTFILES`=tmp): swap to
   each new palette → ghostty theme line correct, 26 colors + bar bg correct, starship
   has exactly 1 `[palettes.*]` block with the new name + 26 lines, cava gradient = the
   6 mapped hexes, borders accent = the palette's `BORDER_ACCENT`, and **no stranded
   `Catppuccin` text** in any comment.
3. `bats test/swap-palette.bats` green.
4. Live `alt-t`: picker shows 8, pick each new one, desktop re-themes coherently.
