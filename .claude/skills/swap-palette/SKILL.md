---
name: swap-palette
description: Use when the user wants to swap the system-wide color palette across the dotfiles stack (ghostty, sketchybar, starship, cava, borders). Ships 8 palettes — Catppuccin (Latte, Frappé, Macchiato, Mocha), Tokyo Night, Gruvbox, Rosé Pine, Nord — and new ones are a drop-in.
---

# Swap palette

Swap the active palette across every themed tool in the dotfiles repo at
once (ghostty, sketchybar, starship, cava, borders). The logic lives in
`bin/swap-palette`, driven by `palettes/<slug>.sh` data files (slug =
filename, no prefix) — this skill is a thin wrapper plus the authoring path
for new palettes. The neovim repo is **not** in scope.

## Swapping to an existing palette

Eight palettes ship as data files. To swap:

    bin/swap-palette <slug>

Slugs: `latte frappe macchiato mocha tokyo-night gruvbox rose-pine nord`.

That rewrites all six configs and reloads each tool (ghostty via SIGUSR2,
sketchybar --reload, borders restart; starship/cava apply on next prompt/
launch). It does **not** commit — review with `git diff`, then suggest the
`tag-look` skill if the user is happy.

The user can also trigger this interactively with `⌥T` (the native
choose-gui overlay, `bin/palette-picker`).

If the user names a palette, just run the command. If not, ask which:
- **Catppuccin Latte** — light, daytime
- **Catppuccin Frappé** — muted dark
- **Catppuccin Macchiato** — current default, balanced dark
- **Catppuccin Mocha** — high-contrast dark
- **Tokyo Night** — blue-purple dark
- **Gruvbox** — warm retro earth tones
- **Rosé Pine** — muted rose/pine dark
- **Nord** — cool arctic blue-grey

## Adding a NEW palette (pure drop-in)

The engine discovers palettes by globbing `palettes/*.sh`, so adding one needs
**no engine edit** — just drop in a data file:

1. Create `palettes/<slug>.sh` mirroring an existing file (e.g. `cat
   palettes/mocha.sh`): the 26 named colors (`NAME=0xff…`) in canonical order,
   plus `GHOSTTY_THEME`, `STARSHIP_PALETTE`, `VARIANT_LABEL` (the full display
   name, e.g. "Tokyo Night"), `CAVA_GRADIENT` (6 named colors, low→high band),
   and `BORDER_ACCENT` (the role name for the focused-window border).
   The slug is the filename without `.sh` (used by `swap-palette <slug>`).
2. Map the source palette's colors onto the 26 Catppuccin roles: accents by
   hue, the TEXT→CRUST mono ramp by lightness (keep it strictly lightest→
   darkest). Use the project's official hex source.
3. Confirm the Ghostty theme name resolves exactly:
   `ghostty +list-themes | grep -i <name>` — use the string before
   `(resources)` as `GHOSTTY_THEME`. If there's no built-in theme, pick the
   closest or add a custom theme file first.
4. `STARSHIP_PALETTE` is an arbitrary name the engine writes into a
   `[palettes.<name>]` block in `starship.toml` — use the slug with `_` (e.g.
   `tokyo_night`). No external registration needed.
5. Test against a fixture before going live:
   `DOTFILES=/tmp/df PALETTE_RELOAD=0 bin/swap-palette <slug>` (copy the six
   configs into the fixture first), then inspect the rewritten files. Add a
   parity case to `test/swap-palette.bats`.
6. Update this skill's `description` to list the new palette.

For the full design + the existing 26-role mappings, see
`docs/superpowers/specs/2026-06-02-more-palettes-design.md`.
