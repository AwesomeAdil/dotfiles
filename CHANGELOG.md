# Changelog

Tag previous looks you liked with `git tag look/<name>`. Revert with
`git checkout look/<name> -- .` then `./install.sh`.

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
