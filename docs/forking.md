# Forking this repo for your own rice

This repo is one person's macOS setup, published so you can fork it and make
it yours. This guide covers what to change first, what's machine-specific,
and how to keep pulling improvements from upstream.

## What you're getting

| Piece | What it does |
|---|---|
| Ghostty | terminal (transparent, themed) |
| zsh + starship | modular shell config + prompt |
| AeroSpace | tiling window manager (all the `⌥`-key bindings) |
| sketchybar ×2 | top status bar + bottom app-switcher dock |
| borders | colored window borders |
| cava | audio visualizer (needs BlackHole loopback) |
| `bin/` overlays | palette picker (⌥T), wallpaper picker (⌥W), workspace overview (⌥↑), doc reader (⌥G), notes (⌥N) — SwiftUI, compiled by `install.sh` |
| `palettes/` | 9 system-wide color palettes, swapped with `swap-palette` |

Full keybind list: `docs/keymap.md`. Shortcut cheatsheet: `CHEATSHEET.md`.

## Install order (fresh machine)

```bash
git clone https://github.com/<you>/dotfiles ~/dotfiles   # must live at ~/dotfiles
cd ~/dotfiles
./bootstrap.sh    # brew, fonts, ghostty, starship, cava, etc.
./install.sh      # symlinks everything, compiles the Swift overlays
cp zsh/secrets.zsh.example ~/.config/zsh/secrets.zsh     # then fill in your own
```

`install.sh` is idempotent and backs up anything it would overwrite to
`~/.dotfiles-backup-<timestamp>/`. The Swift overlays need Xcode command line
tools (`xcode-select --install`) for `swiftc`.

## First edits after forking

1. **Git identity** — `git/.gitconfig` has my name/email. Put yours in before
   `install.sh` symlinks it to `~/.gitconfig`.
2. **`CLAUDE.md`** — the "Who you're working with" section describes *me* so
   Claude Code sessions have context. Rewrite it for yourself (or delete it if
   you don't use Claude Code).
3. **Palette** — everything is themed as one system. Swap it with:
   ```bash
   swap-palette tokyo-night    # or: latte frappe macchiato mocha gruvbox rose-pine nord tomorrow-night
   ```
   (also bound to ⌥T once AeroSpace is running). Adding your own palette is a
   drop-in `palettes/<name>.sh` — copy an existing one and change the hex values.
4. **Wallpapers** — drop images into `~/Pictures/Wallpapers/<palette>/`
   (folders are created by `install.sh`), then ⌥W.

## Machine-specific gotchas (hardcoded paths)

Two files hardcode my home directory because their tools can't expand `~` or
`$HOME` reliably. **Search-and-replace `/Users/dillards` with your own home
path** in:

- `aerospace/aerospace.toml` — every `exec-and-forget` keybinding points at
  `/Users/dillards/.local/bin/...` or `/Users/dillards/dotfiles/...`
- `bottom_bar/local.bottom_bar.plist` — the LaunchAgent that starts the
  bottom dock at login

```bash
# from the repo root, after checking what it'll touch with plain grep:
grep -rl "/Users/dillards" aerospace/ bottom_bar/ | xargs sed -i '' "s|/Users/dillards|$HOME|g"
```

Everything else (`install.sh`, `bin/` scripts, zsh) already uses `$HOME`.
The `docs/` folder also mentions old paths in places — those are historical
design docs, harmless to leave alone.

## Staying in sync with upstream

```bash
git remote add upstream https://github.com/AwesomeAdil/dotfiles
git fetch upstream
git merge upstream/main     # or cherry-pick the commits you want
```

Your palette/identity edits will occasionally conflict with upstream changes
to the same files — that's normal; keep your side for identity files, take
upstream for engine scripts.

## House rules worth keeping

- **Never commit secrets.** Real credentials go in `~/.config/zsh/secrets.zsh`
  (gitignored); the repo only carries `zsh/secrets.zsh.example` placeholders.
- `install.sh` symlinks configs into `~`, so editing the file in `~/.config/`
  *is* editing the repo — commit from `~/dotfiles` when you like a change.
- Tag looks you like (`git tag look/<name>`) so you can always get back:
  `git checkout look/<name> -- . && ./install.sh`.
