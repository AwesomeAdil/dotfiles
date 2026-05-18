# Changelog

Tag previous looks you liked with `git tag look/<name>`. Revert with
`git checkout look/<name> -- .` then `./install.sh`.

## 2026-05-18 — AeroSpace multi-monitor keybinds
- `ctrl-alt-←/→` → `focus-monitor --wrap-around prev/next`
- `ctrl-alt-shift-←/→` → `move-node-to-monitor --wrap-around prev/next`
- Convention: extends the existing `alt = focus / alt+shift = move` rule, scoped
  to monitors via the `ctrl-alt-` namespace (matches the `ctrl-left/right`
  workspace cycle, just one modifier away)
- docs/keymap.md + CHEATSHEET updated. Reload with `⌥⇧C`.

## 2026-05-15 — Pokémon colorscripts on shell startup
- New `zsh/welcome.zsh` module — random Pokémon ASCII on every interactive shell
- Installed via user-local git clone of `phoneybadger/pokemon-colorscripts` (GitLab); symlinked into `~/.local/bin/`. `bootstrap.sh` automates the clone+symlink. (No brew tap was available at implementation time.)
- Knobs: small sprite (`--no-title`), all generations, ~1-in-64 shiny rate
- Skipped for non-interactive shells, non-tty subshells, and when the binary is missing
- Startup cost: marginal cost of `pokemon-colorscripts` is mean 33ms / max 70ms (10 runs). Well inside the 100ms p50 / 150ms p95 budget.
- Tweak in `zsh/welcome.zsh`; disable by commenting the source line in `~/.zshrc`; upgrade with `git -C ~/.local/share/pokemon-colorscripts pull`
- Spec: `docs/superpowers/specs/2026-05-15-pokemon-colorscripts-design.md` · Plan: `docs/superpowers/plans/2026-05-15-pokemon-colorscripts.md`

## 2026-05-15 — Sketchybar + AeroSpace integration  (tag: `look/sketchybar-aerospace`)
Minimal sketchybar driven by AeroSpace workspace events, with per-space app-icon strips.
- 9 numbered workspaces, focused workspace highlighted in Catppuccin Mocha mauve
- Per-workspace app-icon strips via `sketchybar-app-font` (kvndrsslr v2.0.40)
- Front-app pill renders the active app's glyph via `icon_map.sh`
- Bar styling: top, height 30, `blur_radius=30`, base @ 80% opacity, 10px corner-radius pills
- Event-driven: `aerospace_workspace_change` (from AeroSpace `exec-on-workspace-change`)
  + `front_app_switched` (built-in) + `power_source_change` + 60s clock scheduler. Zero polling.
- `ctrl-left`/`ctrl-right` cycle workspaces (replaces native Mission Control shortcut)
- `show_in_fullscreen=on` so the bar stays visible in fullscreen apps
- AeroSpace `outer.top=38` reserves vertical space for sketchybar
- Ghostty `macos-titlebar-style = hidden` for chrome-free terminal windows
- Requires: System Settings → Control Center → Menu Bar Only → Auto-hide = **Always**
  (macOS Tahoe 26.3 broke the `_HIHideMenuBar` defaults key — only the GUI toggle works)

## 2026-05-15 — AeroSpace replaces Amethyst (trial start)  (tag: `look/aerospace-trial-start`)
- AeroSpace 0.20.3-Beta installed via Homebrew cask `nikitabobko/tap/aerospace`
- Config: `aerospace/aerospace.toml`, symlinked by `install.sh`
- Keymap source-of-truth: `docs/keymap.md` (alt-based, i3-style,
  forward-compat with yabai+skhd)
- 9 numbered workspaces (letter-workspaces dropped on purpose)
- 8px gaps; 38px top gap to clear sketchybar
- `exec-on-workspace-change` hooked into sketchybar's
  `aerospace_workspace_change` trigger
- Layout extensions added during smoke-test (not in original spec):
  alt+a (tiles↔accordion), alt+0 (balance), alt+shift+r (flatten),
  alt+ctrl+h/j/k/l (join-with)
- **JankyBorders** (FelixKratz/formulae/borders) installed for the
  focus indicator AeroSpace deliberately lacks — Catppuccin Mocha
  mauve, 4px round, transparent inactive
- Amethyst stays installed but Login Item disabled — safety fallback
  for the 2-week trial
- No SIP changes
- 2-week trial gate: decide on yabai-with-animations migration on or
  after 2026-05-29

## 2026-05-15 — Minimal sketchybar
- Custom macOS status bar replacing the native menu bar
- 4 items, all event-driven (no polling): Spaces · Active app · Battery · Clock
- Catppuccin Mocha palette, JetBrains Mono Nerd Font, top position, ~90% opacity
- Idle CPU: **0.0%** over a 60s sample, 11MB RSS (acceptance: <0.5% per proc, <1% total)
- Plugin scripts are not resident at idle — they fire only on sketchybar events
- Old FelixKratz config archived to `~/.dotfiles-backup-20260515-183646/` by install.sh
- Spaceman tracked on BACKLOG as fallback if this ever feels heavy

## 2026-05-15 — Initial setup  (tag: `look/initial`)
- Ghostty + Catppuccin Mocha + JetBrains Mono Nerd Font 14pt
- Background opacity 0.75, blur 30, macOS titlebar-style tabs
- Starship prompt (Catppuccin Mocha preset + analyst tweaks)
- Zsh modularized into env/path/plugins/aliases/functions/prompt
- Secrets moved out to `~/.config/zsh/secrets.zsh` (gitignored)
- Three starter Claude skills: `add-secret`, `swap-theme`, `tag-look`
