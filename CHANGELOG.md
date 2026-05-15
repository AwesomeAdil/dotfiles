# Changelog

Tag previous looks you liked with `git tag look/<name>`. Revert with
`git checkout look/<name> -- .` then `./install.sh`.

## 2026-05-15 — Initial setup  (tag: `look/initial`)
- Ghostty + Catppuccin Mocha + JetBrains Mono Nerd Font 14pt
- Background opacity 0.75, blur 30, macOS titlebar-style tabs
- Starship prompt (Catppuccin Mocha preset + analyst tweaks)
- Zsh modularized into env/path/plugins/aliases/functions/prompt
- Secrets moved out to `~/.config/zsh/secrets.zsh` (gitignored)
- Three starter Claude skills: `add-secret`, `swap-theme`, `tag-look`
