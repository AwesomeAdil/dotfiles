# dotfiles

My macOS terminal setup, version-controlled.

**Want to build your own rice off this?** Fork it and read
[`docs/forking.md`](docs/forking.md) — what to change first, machine-specific
gotchas, and how to pull my improvements later.

## What's in here
- **Ghostty** terminal — Catppuccin Mocha, JetBrains Mono Nerd Font, transparent
- **Zsh** modularized — env, PATH, plugins, aliases, functions, prompt in separate files
- **Starship** prompt — Catppuccin Mocha preset, tuned for analyst workflow
- **Git** config

External (separate repos, not absorbed here):
- **Neovim** at `~/.config/nvim` — fork of [kickstart.nvim](https://github.com/AwesomeAdil/kickstart.nvim)

## On a fresh machine

```bash
git clone <repo-url> ~/dotfiles
cd ~/dotfiles
./bootstrap.sh    # installs Ghostty, fonts, starship via brew
./install.sh      # creates symlinks (backs up any conflicts)
```

Then manually create `~/.config/zsh/secrets.zsh` from the example and fill in
real credentials.

## Layout

| Path | Symlinked to |
|---|---|
| `ghostty/config` | `~/.config/ghostty/config` |
| `zsh/.zshrc` | `~/.zshrc` |
| `starship/starship.toml` | `~/.config/starship.toml` |
| `git/.gitconfig` | `~/.gitconfig` |

The `zsh/*.zsh` files are sourced by `.zshrc` directly (no individual symlinks needed).

## Secrets

- Real credentials live in `~/.config/zsh/secrets.zsh`
- That file is **gitignored** — never committed
- A placeholder template lives at `zsh/secrets.zsh.example`

## Reverting to a past "look"

Each tagged checkpoint can be restored:

```bash
git checkout look/initial -- .
./install.sh
```

Available tags: see `git tag -l 'look/*'`. Changelog of each tag is in `CHANGELOG.md`.

## Wallpapers & transparency

- `⌥W` opens a themed thumbnail picker with live desktop preview; images live
  in `~/Pictures/Wallpapers/<palette>/` (outside the repo).
- `⌥[` / `⌥]` nudge Ghostty's transparency live.
- Engines: `set-wallpaper`, `set-opacity` (see the `set-wallpaper` skill).

## More docs

- `CLAUDE.md` — context auto-loaded by Claude Code sessions in this repo
- `CHEATSHEET.md` — keyboard shortcuts + learning corner
- `BACKLOG.md` — deferred work, future stages
- `CHANGELOG.md` — what changed and when
