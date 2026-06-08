# dotfiles

Personal dotfiles for Adil's macOS setup. Sessions in this directory should
treat it as the source of truth for terminal personalization.

## Who you're working with
- Data analyst (dbt + Snowflake) at ATDS
- Neovim user (kickstart-based fork)
- Wants aesthetic + modern, with safety
- Preferences: Catppuccin Macchiato, JetBrains Mono Nerd Font, transparent terminal

## Layout
- `ghostty/config`           → symlinked to `~/.config/ghostty/config`
- `zsh/.zshrc`               → symlinked to `~/.zshrc`
- `zsh/*.zsh`                → sourced by `.zshrc` (env, path, plugins,
                               aliases, functions, prompt)
- `starship/starship.toml`   → symlinked to `~/.config/starship.toml`
- `git/.gitconfig`           → symlinked to `~/.gitconfig`
- `install.sh`               → idempotent symlink installer
- `bootstrap.sh`             → one-time machine setup (brew, fonts)

## External repos (NOT in here)
- neovim: `~/.config/nvim` — separate repo at `AwesomeAdil/kickstart.nvim`.
  Personalize there, not here.

## Hard rules
- NEVER commit secrets. Real credentials live in `~/.config/zsh/secrets.zsh`
  (gitignored). The repo has `zsh/secrets.zsh.example` with placeholders only.
- Before editing any config, check if a symlink is in place. Editing the
  symlink target in `~/` is equivalent to editing the repo — preferable.
- After config edits: reload (see Reloading below).

## Reloading
- zsh:      `source ~/.zshrc` (alias: `reload`)
- ghostty:  ⌘⇧, (reload-config keybind, or restart)
- starship: picked up next prompt render
- git:      no reload needed

## Showing me docs you write
**Default to this — I want to read in this format often, not just for big
specs.** Whenever you write something I'll read — a spec, an implementation
plan, an explainer, a design, even a substantial summary or findings writeup —
run `doc-overlay <file>` to pop it in the floating themed reader instead of
leaving it buried in the terminal. ⌥G reopens the last one.

**Title the doc after the working directory** (lead the H1 with the repo/dir
name, e.g. `# dotfiles — <topic>`). I run multiple Claude sessions at once, and
the overlay's title is how I tell which project a doc belongs to.

This is the canonical copy of the trigger note; the same instruction lives in my
global Claude instructions.

## Active backlog
See `BACKLOG.md`. Don't pull from backlog without user approval.

## Shortcuts the user is learning
See `CHEATSHEET.md`. When suggesting a workflow that has a shortcut listed
there, mention the shortcut so the user reinforces it.

## CLI comfort
- Confident with: `fzf`, basic shell, git basics
- Building confidence with: `grep` (and friends like `rg`, `find`, `sed`).
  When these come up in real work, show a worked example with the user's
  current input — don't lecture in isolation.
- Tends to neglect: launcher apps (Spotlight, Raycast, speedoflight).
  Not in scope for this repo, tracked in BACKLOG.

## Style
- Make changes one at a time when possible — easier to revert
- Always show a diff or describe the edit before applying
- Conservative with PATH changes (PATH bugs are painful to debug)
