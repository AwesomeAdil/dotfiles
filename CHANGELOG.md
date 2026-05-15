# Changelog

Tag previous looks you liked with `git tag look/<name>`. Revert with
`git checkout look/<name> -- .` then `./install.sh`.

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
