---
name: swap-palette
description: Use when the user wants to swap the system-wide color palette across the dotfiles stack (ghostty, sketchybar, starship, cava, borders). Currently supports Catppuccin variants (Latte, Frappé, Macchiato, Mocha).
---

# Swap palette

Swap the active palette across every themed tool in the dotfiles repo at
once (ghostty, sketchybar, starship, cava, borders). The logic lives in
`bin/swap-palette`, driven by `palettes/catppuccin-<variant>.sh` data files
— this skill is a thin wrapper plus the authoring path for new palettes.
The neovim repo is **not** in scope.

## Swapping to an existing variant

The four Catppuccin variants ship as data files. To swap:

    bin/swap-palette <latte|frappe|macchiato|mocha>

That rewrites all six configs and reloads each tool (ghostty via SIGUSR2,
sketchybar --reload, borders restart; starship/cava apply on next prompt/
launch). It does **not** commit — review with `git diff`, then suggest the
`tag-look` skill if the user is happy.

The user can also trigger this interactively with `⌥T` (the native
choose-gui overlay, `bin/palette-picker`).

If the user names a variant, just run the command. If not, ask which:
- **Latte** — light, daytime
- **Frappé** — muted dark
- **Macchiato** — current default, balanced dark
- **Mocha** — high-contrast dark

## Adding a NEW (non-Catppuccin) palette

To add Tokyo Night / Gruvbox / Rose Pine / etc.:

1. Create `palettes/<name>.sh` mirroring an existing file: the 26 named
   colors (`NAME=0xff…`), plus `GHOSTTY_THEME`, `STARSHIP_PALETTE`,
   `VARIANT_LABEL`, `CAVA_GRADIENT` (6 named colors), `BORDER_ACCENT`.
2. Confirm the Ghostty theme name exists: `ghostty +list-themes | grep -i <name>`.
   If there's no matching built-in theme, the ghostty line won't resolve —
   pick the closest or add a custom theme file first.
3. If the variant slug isn't one of latte/frappe/macchiato/mocha, add it to
   the ordered lists in `bin/swap-palette` (`list_variants` and
   `current_variant`) so the picker and `--current` see it.
4. Test against a fixture before going live:
   `DOTFILES=/tmp/df PALETTE_RELOAD=0 bin/swap-palette <name>` then inspect
   the rewritten files. Add a parity case to `test/swap-palette.bats`.
5. Update this skill's `description` to list the new option.
