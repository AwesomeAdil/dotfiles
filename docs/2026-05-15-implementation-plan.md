# Terminal Personalization Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace iTerm2 + accreted `.zshrc` with Ghostty + a clean modular zsh setup, owned by a `~/dotfiles` git repo that carries Claude session context for future work.

**Architecture:** Symlink-based dotfiles repo. `~/dotfiles/` is the source of truth; `install.sh` symlinks individual files into their expected `~/` locations. Live secrets stay out of the repo (gitignored, sourced from `~/.config/zsh/secrets.zsh`). A `CLAUDE.md` at the repo root auto-loads context for any Claude Code session there.

**Tech Stack:** Ghostty terminal, zsh + oh-my-zsh, Starship prompt, JetBrainsMono Nerd Font, Homebrew, Git.

**Spec:** `~/docs/superpowers/specs/2026-05-15-terminal-personalization-design.md`

**Diagnostic findings (informs path.zsh):**
- Conda/miniconda absent on this machine → no `conda.zsh` module
- ghcup absent → drop broken `/Users/adilbhatti/.ghcup/bin` line
- `~/.antigravity` exists → keep antigravity PATH
- `~/.local/bin/env` (uv) exists → keep uv init
- Brew is at `/opt/homebrew/` (Apple Silicon) → `brew shellenv` is the canonical PATH primer

---

## Task 1: Initialize the dotfiles repo

**Files:**
- Create: `~/dotfiles/` (directory)
- Create: `~/dotfiles/.gitignore`

- [ ] **Step 1: Create the directory and init git**

```bash
mkdir -p ~/dotfiles
cd ~/dotfiles
git init
```

Expected: `Initialized empty Git repository in /Users/dillards/dotfiles/.git/`

- [ ] **Step 2: Create `.gitignore`**

Create `~/dotfiles/.gitignore` with this exact content:

```
# Secrets — never commit
**/secrets.zsh
*.env
.env.local

# macOS
.DS_Store
._*

# Backups created by install.sh
.dotfiles-backup-*

# Editor swap files
*.swp
*.swo
*~
```

- [ ] **Step 3: First commit**

```bash
cd ~/dotfiles
git add .gitignore
git commit -m "chore: initialize dotfiles repo"
```

Expected: `[main (root-commit) <hash>] chore: initialize dotfiles repo`

---

## Task 2: Bootstrap system dependencies

**Files:**
- Create: `~/dotfiles/bootstrap.sh`

- [ ] **Step 1: Write `bootstrap.sh`**

Create `~/dotfiles/bootstrap.sh` with this exact content:

```bash
#!/usr/bin/env bash
set -euo pipefail

# Homebrew (install if missing)
if ! command -v brew >/dev/null; then
  /bin/bash -c \
    "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

# Make sure the current shell can see brew (Apple Silicon path)
eval "$(/opt/homebrew/bin/brew shellenv)"

# Tap fonts cask (needed for Nerd Fonts)
brew tap homebrew/cask-fonts 2>/dev/null || true

# Core packages
brew install --cask ghostty
brew install --cask font-jetbrains-mono-nerd-font
brew install starship

echo ""
echo "✓ bootstrap done"
echo "  Next: edit dotfiles, then run ./install.sh"
```

- [ ] **Step 2: Make executable**

```bash
chmod +x ~/dotfiles/bootstrap.sh
```

- [ ] **Step 3: Run it**

```bash
~/dotfiles/bootstrap.sh
```

Expected: each of ghostty, JetBrainsMono Nerd Font, and starship either install or are reported "already installed". No errors. (If you get a tap error about `cask-fonts`, ignore — newer Homebrew has fonts in core.)

- [ ] **Step 4: Verify installs**

```bash
ls /Applications/Ghostty.app >/dev/null && echo "✓ Ghostty"
command -v starship && echo "✓ starship"
fc-list 2>/dev/null | grep -i "JetBrainsMono Nerd" | head -1 || \
  ls ~/Library/Fonts /Library/Fonts 2>/dev/null | grep -i "JetBrainsMono" | head -3
```

Expected: confirmation of Ghostty.app present, starship in PATH, and at least one JetBrainsMono Nerd Font file visible.

- [ ] **Step 5: Commit**

```bash
cd ~/dotfiles
git add bootstrap.sh
git commit -m "feat: add bootstrap.sh to install ghostty, nerd font, starship"
```

---

## Task 3: Ghostty config

**Files:**
- Create: `~/dotfiles/ghostty/config`

- [ ] **Step 1: Write the Ghostty config**

Create `~/dotfiles/ghostty/config` with this exact content:

```
theme = "Catppuccin Mocha"

font-family = "JetBrainsMono Nerd Font"
font-size = 14

background-opacity = 0.75
background-blur-radius = 30

macos-titlebar-style = tabs
window-padding-x = 12
window-padding-y = 12
window-padding-balance = true

cursor-style = block
cursor-style-blink = false

shell-integration = zsh
shell-integration-features = cursor,sudo,title,no-cursor

macos-option-as-alt = true
window-inherit-working-directory = true
```

- [ ] **Step 2: Validate the config (no symlink yet)**

Copy the config temporarily to where Ghostty expects it, validate, then remove (install.sh will symlink later):

```bash
mkdir -p ~/.config/ghostty
cp ~/dotfiles/ghostty/config ~/.config/ghostty/config.tmp-validate
/Applications/Ghostty.app/Contents/MacOS/ghostty +validate-config --config-file=~/.config/ghostty/config.tmp-validate 2>&1 | tail -20
rm ~/.config/ghostty/config.tmp-validate
```

Expected: no errors. Warnings about unknown theme are OK only if they don't say "fatal".

If validation isn't available in this Ghostty version, skip — we'll catch issues at first launch.

- [ ] **Step 3: Commit**

```bash
cd ~/dotfiles
git add ghostty/config
git commit -m "feat: ghostty config with catppuccin mocha + jetbrains mono"
```

---

## Task 4: Starship config from preset

**Files:**
- Create: `~/dotfiles/starship/starship.toml`

- [ ] **Step 1: Generate from official Catppuccin preset**

```bash
mkdir -p ~/dotfiles/starship
starship preset catppuccin-powerline -o ~/dotfiles/starship/starship.toml
```

Expected: file created, ~3-5 KB.

- [ ] **Step 2: Tune for analyst workflow**

The `catppuccin-powerline` preset already contains `[cmd_duration]`, `[python]`, and `[username]` sections — appending would create duplicate TOML keys and cause a parse error. **Merge** into the existing sections instead:

In `~/dotfiles/starship/starship.toml`:
- In existing `[cmd_duration]`: set `min_time = 2_000` and `format = "took [$duration]($style) "`
- In existing `[python]`: set `format = '[$symbol($version )(\($virtualenv\) )]($style)'`
- In existing `[username]`: add `disabled = true`
- Append a new `[hostname]` section with `disabled = true` (the preset does not include one)

- [ ] **Step 3: Sanity check it parses**

```bash
starship config | head -20
# Then briefly:
STARSHIP_CONFIG=~/dotfiles/starship/starship.toml starship prompt --status=0 2>&1 | head -5
```

Expected: no parse errors, some prompt-shaped output.

- [ ] **Step 4: Commit**

```bash
cd ~/dotfiles
git add starship/starship.toml
git commit -m "feat: starship prompt with catppuccin mocha + analyst tweaks"
```

---

## Task 5: Build zsh modules

This task creates the modular zsh files. Each step creates one file, then the final step builds the `.zshrc` entry point.

**Files:**
- Create: `~/dotfiles/zsh/env.zsh`
- Create: `~/dotfiles/zsh/path.zsh`
- Create: `~/dotfiles/zsh/plugins.zsh`
- Create: `~/dotfiles/zsh/aliases.zsh`
- Create: `~/dotfiles/zsh/functions.zsh`
- Create: `~/dotfiles/zsh/prompt.zsh`
- Create: `~/dotfiles/zsh/.zshrc`

- [ ] **Step 1: Create `zsh/env.zsh`**

```bash
mkdir -p ~/dotfiles/zsh
```

Then create `~/dotfiles/zsh/env.zsh` with this exact content:

```bash
# Locale + editor
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8
export EDITOR=nvim
export VISUAL=nvim

# Suppress oh-my-zsh's insecure-completion-fix warnings
ZSH_DISABLE_COMPFIX=true

# Completion cache (fixed: $HOME expands; tilde in single quotes did not)
export ZSH_COMPDUMP="$HOME/.cache/zsh/zcompdump"

# Force a 256-color terminal so older programs render colors
export TERM=xterm-256color

# FZF defaults — preserved from prior config
export FZF_DEFAULT_OPTS="--multi --height=50% --margin=5%,2%,2%,5% --layout=reverse-list --border=double --info=inline --prompt='$>' --pointer='→' --marker='♡' --header='CTRL-c or ESC to quit' --color='dark,fg:magenta'"

# Source secrets if present (NOT in repo; lives at ~/.config/zsh/secrets.zsh)
[ -f "$HOME/.config/zsh/secrets.zsh" ] && source "$HOME/.config/zsh/secrets.zsh"
```

- [ ] **Step 2: Create `zsh/path.zsh`**

Create `~/dotfiles/zsh/path.zsh` with this exact content:

```bash
# Homebrew shellenv — sets up PATH for /opt/homebrew/{bin,sbin}, MANPATH, etc.
eval "$(/opt/homebrew/bin/brew shellenv)"

# Python 3.11 from brew
export PATH="/opt/homebrew/opt/python@3.11/bin:$PATH"

# User local bin
export PATH="$HOME/.local/bin:$PATH"

# Antigravity (only if installed)
[ -d "$HOME/.antigravity/antigravity/bin" ] && \
  export PATH="$HOME/.antigravity/antigravity/bin:$PATH"

# uv environment shim (only if installed)
[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"
```

- [ ] **Step 3: Create `zsh/plugins.zsh`**

Create `~/dotfiles/zsh/plugins.zsh` with this exact content:

```bash
export ZSH="$HOME/.oh-my-zsh"

# Plugin list — preserved from prior config
plugins=(
  git
  zsh-autosuggestions
  emoji-clock
  sudo
  emoji
  zsh-syntax-highlighting
  colored-man-pages
  python
  fzf
  web-search
  z
)

# Load oh-my-zsh (note: ZSH_THEME is intentionally unset — Starship handles the prompt)
source "$ZSH/oh-my-zsh.sh"

# FZF zsh integration (Ctrl-R history search, Ctrl-T file finder, Alt-C cd)
command -v fzf >/dev/null && eval "$(fzf --zsh)"
```

- [ ] **Step 4: Create `zsh/aliases.zsh`**

Create `~/dotfiles/zsh/aliases.zsh` with this exact content:

```bash
# Listing (uses lsd — already installed)
alias ls='lsd'
alias l='ls -l'
alias la='ls -a'
alias ll='ls -lah'
alias lla='ls -la'
alias lt='ls --tree'

# Git
alias gs='git status'
alias gd='git diff'
alias gco='git checkout'

# Navigation
alias ..='cd ..'
alias ...='cd ../..'

# Convenience
alias reload='source ~/.zshrc'
alias dots='cd ~/dotfiles'

# Kitten icat (kitty image viewer — still useful even off kitty)
alias icat='kitten icat'

# Display rotation — for the user's external monitor
alias rot9='displayplacer "id:88F2C0FE-E8C4-4CB5-800A-C2C520BEC6F5 degree:90 res:1080x1920 scaling:on"'
alias rot0='displayplacer "id:88F2C0FE-E8C4-4CB5-800A-C2C520BEC6F5 degree:0 res:1920x1080 scaling:on"'

# Processing language runner
alias pjava='processing-java --sketch=$PWD --run'
```

- [ ] **Step 5: Create `zsh/functions.zsh`**

Create `~/dotfiles/zsh/functions.zsh` with this exact content:

```bash
# Make a directory and cd into it
mkcd() { mkdir -p "$1" && cd "$1"; }

# Claude Code profile switcher
# personal = default config dir, work = ATDS/opentug config dir
claude() { CLAUDE_CONFIG_DIR="$HOME/.claude-personal" command claude "$@"; }
claude-work() { CLAUDE_CONFIG_DIR="$HOME/.claude-work" command claude "$@"; }

# Enable named colors ($fg[red], etc.) for any scripts that need them
autoload -U colors && colors
```

- [ ] **Step 6: Create `zsh/prompt.zsh`**

Create `~/dotfiles/zsh/prompt.zsh` with this exact content:

```bash
# Starship prompt — replaces ZSH_THEME from oh-my-zsh.
# Initialized last so it overrides oh-my-zsh's default prompt rendering.
command -v starship >/dev/null && eval "$(starship init zsh)"
```

- [ ] **Step 7: Create the new `zsh/.zshrc` entry point**

Create `~/dotfiles/zsh/.zshrc` with this exact content:

```bash
# ~/.zshrc — thin entry point. Real configuration lives in ~/dotfiles/zsh/.
# Run `dots` to jump to the repo and edit the relevant <area>.zsh file.

source "$HOME/dotfiles/zsh/env.zsh"
source "$HOME/dotfiles/zsh/path.zsh"
source "$HOME/dotfiles/zsh/plugins.zsh"
source "$HOME/dotfiles/zsh/aliases.zsh"
source "$HOME/dotfiles/zsh/functions.zsh"
source "$HOME/dotfiles/zsh/prompt.zsh"
```

- [ ] **Step 8: Verify the modules can be sourced cleanly (in a sandbox)**

Test the entry point in a subshell so it doesn't affect the current shell:

```bash
zsh -i -c 'echo "✓ shell loaded"; type reload; type dots; type mkcd; alias gs' 2>&1 | tail -20
```

Expected output should include lines like:
- `✓ shell loaded`
- `reload is an alias for source ~/.zshrc`
- `dots is an alias for cd ~/dotfiles`
- `mkcd is a shell function`
- `gs='git status'`

If any error mentions a missing oh-my-zsh plugin, that plugin needs to be installed (see Task 5 follow-up below). Most likely candidates: `zsh-autosuggestions` and `zsh-syntax-highlighting`.

- [ ] **Step 9: Install missing oh-my-zsh plugins (only if Step 8 reported them missing)**

If `zsh-autosuggestions` is missing:

```bash
git clone https://github.com/zsh-users/zsh-autosuggestions \
  ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-autosuggestions
```

If `zsh-syntax-highlighting` is missing:

```bash
git clone https://github.com/zsh-users/zsh-syntax-highlighting \
  ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting
```

Re-run Step 8 until clean.

- [ ] **Step 10: Commit**

```bash
cd ~/dotfiles
git add zsh/
git commit -m "feat: modular zsh setup (env/path/plugins/aliases/functions/prompt)"
```

---

## Task 6: Secrets template

**Files:**
- Create: `~/dotfiles/zsh/secrets.zsh.example`

- [ ] **Step 1: Write `secrets.zsh.example`**

Create `~/dotfiles/zsh/secrets.zsh.example` with this exact content:

```bash
# Real secrets live in ~/.config/zsh/secrets.zsh (gitignored, never committed).
# Copy this file there and fill in real values, then `chmod 600` it.

# Sigma Computing API (analyst work)
export SIGMA_BASE_URL="https://aws-api.sigmacomputing.com"
export SIGMA_CLIENT_ID=""       # from Sigma admin → API
export SIGMA_CLIENT_SECRET=""   # from Sigma admin → API

# Palantir Foundry (clinic project)
export FOUNDRY_TOKEN=""         # from Foundry → user settings → tokens

# OpenAI (optional, uncomment when needed)
# export OPENAI_API_KEY=""

# Project-specific .env loader (clinic). Uncomment to enable.
# set -a; [ -f "$HOME/Documents/dev/clinic/.env" ] && source "$HOME/Documents/dev/clinic/.env"; set +a
```

- [ ] **Step 2: Commit**

```bash
cd ~/dotfiles
git add zsh/secrets.zsh.example
git commit -m "feat: add secrets.zsh.example template"
```

---

## Task 7: Move `.gitconfig` into the repo

**Files:**
- Create: `~/dotfiles/git/.gitconfig` (copy of existing `~/.gitconfig`)

- [ ] **Step 1: Copy current `.gitconfig` into the repo**

```bash
mkdir -p ~/dotfiles/git
cp ~/.gitconfig ~/dotfiles/git/.gitconfig
```

The original at `~/.gitconfig` stays untouched until `install.sh` replaces it with a symlink (Task 9).

- [ ] **Step 2: Verify**

```bash
diff ~/.gitconfig ~/dotfiles/git/.gitconfig && echo "✓ identical"
```

Expected: `✓ identical` (no diff output).

- [ ] **Step 3: Commit**

```bash
cd ~/dotfiles
git add git/.gitconfig
git commit -m "feat: move .gitconfig into dotfiles"
```

---

## Task 8: Write `install.sh`

**Files:**
- Create: `~/dotfiles/install.sh`

- [ ] **Step 1: Write `install.sh`**

Create `~/dotfiles/install.sh` with this exact content:

```bash
#!/usr/bin/env bash
set -euo pipefail

DOTFILES="$HOME/dotfiles"
BACKUP="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"

link() {
  local src="$1" dst="$2"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    echo "✓ already linked: $dst"
    return
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    mkdir -p "$BACKUP"
    mv "$dst" "$BACKUP/"
    echo "→ backed up: $dst → $BACKUP/"
  fi
  mkdir -p "$(dirname "$dst")"
  ln -s "$src" "$dst"
  echo "✓ linked: $dst → $src"
}

# Symlinks
link "$DOTFILES/ghostty/config"         "$HOME/.config/ghostty/config"
link "$DOTFILES/zsh/.zshrc"             "$HOME/.zshrc"
link "$DOTFILES/starship/starship.toml" "$HOME/.config/starship.toml"
link "$DOTFILES/git/.gitconfig"         "$HOME/.gitconfig"

# Bootstrap empty secrets file if missing
SECRETS="$HOME/.config/zsh/secrets.zsh"
if [ ! -f "$SECRETS" ]; then
  mkdir -p "$(dirname "$SECRETS")"
  cp "$DOTFILES/zsh/secrets.zsh.example" "$SECRETS"
  chmod 600 "$SECRETS"
  echo "→ created empty $SECRETS (edit it with real values)"
fi

echo ""
echo "✓ done. Open Ghostty to see the new setup."
[ -d "$BACKUP" ] && echo "  Backups: $BACKUP"
```

- [ ] **Step 2: Make executable**

```bash
chmod +x ~/dotfiles/install.sh
```

- [ ] **Step 3: Commit**

```bash
cd ~/dotfiles
git add install.sh
git commit -m "feat: idempotent install.sh with backup-on-conflict"
```

---

## Task 9: Pre-migration backup + populate secrets

This is a **user-driven task** — the human runs these commands manually in a regular terminal (NOT through Claude) so real credentials never pass through the AI conversation.

- [ ] **Step 1: Belt-and-suspenders backup of current `.zshrc`**

```bash
cp ~/.zshrc ~/.zshrc.pre-dotfiles
echo "✓ backed up to ~/.zshrc.pre-dotfiles"
```

`install.sh` will also back it up automatically when it symlinks, but this extra copy is for peace of mind.

- [ ] **Step 2: Create the secrets file with real values**

USER MANUALLY runs this in their terminal (do not have Claude do it). Open the secrets file in an editor:

```bash
mkdir -p ~/.config/zsh
cp ~/dotfiles/zsh/secrets.zsh.example ~/.config/zsh/secrets.zsh
chmod 600 ~/.config/zsh/secrets.zsh
nvim ~/.config/zsh/secrets.zsh   # or your editor of choice
```

Then manually paste in the real values for:
- `SIGMA_CLIENT_ID`
- `SIGMA_CLIENT_SECRET`
- `FOUNDRY_TOKEN`

These values are currently visible in `~/.zshrc.pre-dotfiles` (the backup from Step 1). Copy them across.

- [ ] **Step 3: Verify secrets file**

```bash
ls -la ~/.config/zsh/secrets.zsh
# Expected: -rw------- (mode 600), owned by current user
grep -c "^export " ~/.config/zsh/secrets.zsh
# Expected: at least 3 (Sigma id, Sigma secret, Foundry)
```

- [ ] **Step 4: Strongly recommended — rotate the credentials**

Since these credentials have been sitting in a plaintext `.zshrc` (potentially backed up to Time Machine, iCloud, etc.), this is a good time to:
- Sigma admin → revoke + reissue the API client secret
- Foundry → revoke + reissue your personal token
- Update the new values in `~/.config/zsh/secrets.zsh`

This step is optional but recommended. No commit needed — secrets are gitignored.

---

## Task 10: Run install.sh and verify

- [ ] **Step 1: Run install.sh**

```bash
cd ~/dotfiles
./install.sh
```

Expected output: four `✓ linked:` lines (ghostty, zshrc, starship, gitconfig). One `→ backed up:` line per file that already existed (most likely `.zshrc` and `.gitconfig`). Final `✓ done.` line, and a `Backups:` path.

- [ ] **Step 2: Verify the symlinks**

```bash
ls -la ~/.zshrc ~/.gitconfig ~/.config/ghostty/config ~/.config/starship.toml 2>&1 | grep -E "^l" | head
```

Expected: four lines beginning with `l` (symlinks), each pointing into `~/dotfiles/...`.

- [ ] **Step 3: Sanity-check the secrets file is loadable**

```bash
zsh -i -c 'echo "SIGMA_CLIENT_ID is set: ${SIGMA_CLIENT_ID:+yes}"; echo "FOUNDRY_TOKEN is set: ${FOUNDRY_TOKEN:+yes}"' 2>&1 | tail -5
```

Expected: both report `yes`. (We're checking the variables are set without printing the values.)

---

## Task 11: Open Ghostty + visual verification

- [ ] **Step 1: Launch Ghostty**

```bash
open -a Ghostty
```

- [ ] **Step 2: Manually verify in the Ghostty window**

Check each of these by looking:

- [ ] Background is dark plum (Catppuccin Mocha base, ~#1e1e2e) — visibly translucent over the desktop
- [ ] Font is JetBrainsMono Nerd Font, ~14pt — text is generously spaced
- [ ] Background has macOS blur behind it (desktop is blurred, not crisp)
- [ ] Prompt is Starship-style (path + git branch + python version if in a venv)

- [ ] **Step 3: Try the keybinds**

In the Ghostty window:
- `⌘T` → new tab opens
- `⌘D` → split right
- `⌘[` / `⌘]` → move between splits
- `⌘=` → font grows
- `⌘0` → font resets
- `⌘W` → close split/tab

- [ ] **Step 4: Try the aliases and functions**

In a Ghostty pane:

```bash
reload          # should re-source .zshrc, no errors
dots            # should `cd` to ~/dotfiles
pwd             # confirms ~/dotfiles
mkcd /tmp/zzz   # should create and cd
cd -            # back
rmdir /tmp/zzz
```

All should work without errors.

---

## Task 12: Write `CLAUDE.md`

**Files:**
- Create: `~/dotfiles/CLAUDE.md`

- [ ] **Step 1: Write the file**

Create `~/dotfiles/CLAUDE.md` with this exact content:

```markdown
# dotfiles

Personal dotfiles for Adil's macOS setup. Sessions in this directory should
treat it as the source of truth for terminal personalization.

## Who you're working with
- Data analyst (dbt + Snowflake) at ATDS
- Neovim user (kickstart-based fork)
- Wants aesthetic + modern, with safety
- Preferences: Catppuccin Mocha, JetBrains Mono Nerd Font, transparent terminal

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
```

- [ ] **Step 2: Commit**

```bash
cd ~/dotfiles
git add CLAUDE.md
git commit -m "docs: add CLAUDE.md session context"
```

---

## Task 13: Write `CHEATSHEET.md`

**Files:**
- Create: `~/dotfiles/CHEATSHEET.md`

- [ ] **Step 1: Write the file**

Create `~/dotfiles/CHEATSHEET.md` with this exact content:

```markdown
# Cheatsheet

A single-page reference. New here? Skim once and use the table-of-contents
mentally. Pin this file in your editor.

## Ghostty (window/tabs/splits)
| Action | Shortcut |
|---|---|
| New tab | ⌘T |
| Close tab/split | ⌘W |
| Jump to tab N | ⌘1 … ⌘9 |
| Next / prev tab | ⌘⇧] / ⌘⇧[ |
| New window | ⌘N |
| Split right | ⌘D |
| Split down | ⌘⇧D |
| Move between splits | ⌘[ / ⌘] |
| Font size + / − / reset | ⌘= / ⌘- / ⌘0 |
| Reload config (after editing) | ⌘⇧, |
| Clear screen | ⌘K |
| Find in buffer | ⌘F |
| Toggle fullscreen | ⌃⌘F |

## Command-line editing (zsh, with macos-option-as-alt = true)
| Action | Shortcut |
|---|---|
| Jump word left / right | ⌥← / ⌥→ |
| Delete word backward | ⌥⌫ |
| Jump to start / end of line | ⌃A / ⌃E |
| Delete to end of line | ⌃K |
| Clear entire line | ⌃U |
| Clear screen | ⌃L |
| Cancel current command | ⌃C |
| Suspend (resume with `fg`) | ⌃Z |

## History + completion
| Action | Shortcut |
|---|---|
| Fuzzy history search (fzf) | ⌃R |
| Fuzzy file finder | ⌃T |
| Fuzzy cd into subdir | ⌥C |
| Last command | `!!` |
| Last argument of last command | `!$` or `⌥.` |
| Accept zsh-autosuggestion (full) | → or ⌃F |
| Accept zsh-autosuggestion (one word) | ⌥→ |

## Tools (already in your plugins)
| Action | Command |
|---|---|
| Jump to dir by name (most used) | `z <partial-name>` |
| Pretty `ls` | `ls` (aliased to lsd), `lt` for tree |
| Show git status / diff | `gs` / `gd` |
| Git checkout | `gco <branch>` |

## This repo
| Action | Command |
|---|---|
| Jump to dotfiles | `dots` |
| Reload shell | `reload` (= `source ~/.zshrc`) |
| Create + cd into dir | `mkcd <name>` |
| Switch Claude profile | `claude` (personal) / `claude-work` |
| Tag current look | (use the `tag-look` skill in Claude) |
| Revert to a tagged look | `git checkout look/<name> -- . && ./install.sh` |

## Learning corner
Commands the user is building confidence with. Real examples added as they
come up in work. Add entries with date — don't delete old ones, they're the
study log.

### grep / ripgrep
- Search a string across files in a directory:
  `rg "pattern" path/`  (use `rg` not `grep -r` — faster, ignores .gitignore)
- Show 2 lines of context:
  `rg -C 2 "pattern"`
- Only count matches:
  `rg -c "pattern"`
- Case-insensitive:
  `rg -i "pattern"`
- File-glob limit:
  `rg "pattern" -g "*.sql"`

### find
- Files modified in last 24h:
  `find . -mtime -1 -type f`
- Files larger than 100MB:
  `find . -size +100M -type f`
```

- [ ] **Step 2: Commit**

```bash
cd ~/dotfiles
git add CHEATSHEET.md
git commit -m "docs: add CHEATSHEET.md with shortcuts + learning corner"
```

---

## Task 14: Write `README.md`

**Files:**
- Create: `~/dotfiles/README.md`

- [ ] **Step 1: Write the file**

Create `~/dotfiles/README.md` with this exact content:

````markdown
# dotfiles

My macOS terminal setup, version-controlled.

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

## More docs

- `CLAUDE.md` — context auto-loaded by Claude Code sessions in this repo
- `CHEATSHEET.md` — keyboard shortcuts + learning corner
- `BACKLOG.md` — deferred work, future stages
- `CHANGELOG.md` — what changed and when
````

- [ ] **Step 2: Commit**

```bash
cd ~/dotfiles
git add README.md
git commit -m "docs: README.md"
```

---

## Task 15: Write `BACKLOG.md` and `CHANGELOG.md`

**Files:**
- Create: `~/dotfiles/BACKLOG.md`
- Create: `~/dotfiles/CHANGELOG.md`

- [ ] **Step 1: Write `BACKLOG.md`**

Create `~/dotfiles/BACKLOG.md` with this exact content:

```markdown
# Backlog

Not in scope for the current state. Tackle in order; don't pull from here
without user approval.

## Stage 2 — System aesthetic
- [ ] Sketchybar (minimal config first — clock, battery, wifi, active app)
      Notes: prior install on old Mac caused slowness due to heavy preset
      scripts. Use minimal config + verify CPU usage post-install.

## Stage 3 — Window management
- [ ] AeroSpace (tiling WM, modern, no SIP changes)
      Notes: replaces Amethyst. Keybindings via TOML. Pairs with sketchybar.

## Stage 4 — Desktop / launcher
- [ ] Pick a launcher app and stick with it (Raycast or speedoflight)
      User has tried before and not stuck with one. Pair with a "make it
      load on login" reminder so it stays in habit.

## Future skills
- [ ] `add-alias` skill — drop a new alias into aliases.zsh and reload
- [ ] `add-zsh-plugin` skill — add a plugin to plugins.zsh safely
- [ ] `audit-path` skill — find dead/duplicate PATH entries
- [ ] `rotate-secret` skill — guide for rotating a leaked credential

## Ideas / maybe-someday
- [ ] btop theming to match Catppuccin
- [ ] iTerm2 uninstall (once Ghostty is proven reliable)
- [ ] Python tooling consolidation (currently nothing installed; pick one
      next time you need Python heavy)
- [ ] tmux or zellij (only if workflow shifts toward many parallel sessions)
- [ ] Publish dotfiles to GitHub (requires secrets-scrub audit pass first)
- [ ] Cleanup other `~/.config/*` (mozilla, vercel-plugin, etc. — most are
      app-managed; review whether any are worth absorbing)
```

- [ ] **Step 2: Write `CHANGELOG.md`**

Create `~/dotfiles/CHANGELOG.md` with this exact content:

```markdown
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
```

- [ ] **Step 3: Commit**

```bash
cd ~/dotfiles
git add BACKLOG.md CHANGELOG.md
git commit -m "docs: BACKLOG and CHANGELOG seed entries"
```

---

## Task 16: Starter skills under `.claude/skills/`

**Files:**
- Create: `~/dotfiles/.claude/skills/add-secret/SKILL.md`
- Create: `~/dotfiles/.claude/skills/swap-theme/SKILL.md`
- Create: `~/dotfiles/.claude/skills/tag-look/SKILL.md`

- [ ] **Step 1: Create `add-secret` skill**

```bash
mkdir -p ~/dotfiles/.claude/skills/add-secret
```

Create `~/dotfiles/.claude/skills/add-secret/SKILL.md` with this exact content:

```markdown
---
name: add-secret
description: Use when the user needs to add a new API key, token, or other credential to their shell environment. Routes secrets to the gitignored secrets.zsh, updates the .example, never commits the real value.
---

# Adding a secret safely

When the user wants to add a credential (API key, token, OAuth secret):

1. Confirm the variable name with the user (e.g. `FOO_API_KEY`).
2. Tell the user to add the real value to `~/.config/zsh/secrets.zsh`
   themselves, in their own terminal — do NOT have them paste the value into
   the Claude conversation. Suggested edit format:
   `export FOO_API_KEY="<actual-value>"`
3. Add a placeholder line to `<repo>/zsh/secrets.zsh.example`:
   `export FOO_API_KEY=""  # <one-line description, where to obtain it>`
4. Commit the example update.
5. Verify `~/.config/zsh/secrets.zsh` is matched by the repo's `.gitignore`
   (pattern: `**/secrets.zsh`).
6. Tell the user to run `reload` (= `source ~/.zshrc`).
7. Remind: if the secret was previously exposed (chat, screenshot, public
   repo, plaintext `.zshrc`), rotate it via the issuing service.

NEVER:
- Paste a real credential into the repo, README, or commit message
- Echo a real credential into a log or terminal screenshot
- Suggest committing `secrets.zsh` "just this once"
```

- [ ] **Step 2: Create `swap-theme` skill**

```bash
mkdir -p ~/dotfiles/.claude/skills/swap-theme
```

Create `~/dotfiles/.claude/skills/swap-theme/SKILL.md` with this exact content:

```markdown
---
name: swap-theme
description: Use when the user wants to try or change the Ghostty terminal theme. Previews available themes and applies the chosen one to the repo's ghostty/config.
---

# Swapping the Ghostty theme

1. Show available themes:
   `ghostty +list-themes | less`
   (Ghostty ships with hundreds; the user can also point Ghostty Settings →
   Appearance → Theme and preview live.)
2. Once decided, edit `<repo>/ghostty/config`: change the `theme = X` line.
3. Tell the user to reload Ghostty: `⌘⇧,` (or quit/reopen).
4. If keeping multiple themes around for swapping, store them in
   `<repo>/ghostty/themes/` and reference by path (`theme = /path/to/theme`).
5. If the swap implies a deeper preference shift (dark → light, or warm →
   cool), suggest updating `CLAUDE.md` so future sessions know.
6. Commit the change with a clear message: `style(ghostty): swap to <theme>`.
7. If the user is happy with the result, suggest tagging the new look with
   the `tag-look` skill.
```

- [ ] **Step 3: Create `tag-look` skill**

```bash
mkdir -p ~/dotfiles/.claude/skills/tag-look
```

Create `~/dotfiles/.claude/skills/tag-look/SKILL.md` with this exact content:

```markdown
---
name: tag-look
description: Use when the user is happy with current state and wants to snapshot it as a named look they can return to. Writes a CHANGELOG entry, commits any pending changes, and creates a git tag.
---

# Tagging a look

When the user wants to snapshot their current dotfiles state:

1. Ask the user for a short look name (kebab-case, e.g. `cozy-warm`).
2. Ask for a one-line description of what makes this look distinct.
3. Check for uncommitted changes: `git status`. If any, commit them first
   with a meaningful message before tagging — tags should sit on a clean
   tree.
4. Append an entry to `CHANGELOG.md` under today's date with:
   - the tag name (`look/<name>`)
   - the one-line description
   - bullet list of notable settings (theme, font, opacity, prompt style)
5. Commit the CHANGELOG update with message:
   `docs: changelog entry for look/<name>`
6. Create the tag: `git tag look/<name>`
7. Tell the user how to revert here later:
   `git checkout look/<name> -- . && ./install.sh`
```

- [ ] **Step 4: Commit**

```bash
cd ~/dotfiles
git add .claude/
git commit -m "feat: starter Claude skills (add-secret, swap-theme, tag-look)"
```

---

## Task 17: Move the spec into the repo

**Files:**
- Move: `~/docs/superpowers/specs/2026-05-15-terminal-personalization-design.md`
- Move: `~/docs/superpowers/plans/2026-05-15-terminal-personalization.md`

- [ ] **Step 1: Move the spec + plan into the repo**

```bash
mkdir -p ~/dotfiles/docs
mv ~/docs/superpowers/specs/2026-05-15-terminal-personalization-design.md \
   ~/dotfiles/docs/2026-05-15-design.md
mv ~/docs/superpowers/plans/2026-05-15-terminal-personalization.md \
   ~/dotfiles/docs/2026-05-15-implementation-plan.md
```

- [ ] **Step 2: Verify the move**

```bash
ls ~/dotfiles/docs/
```

Expected: both files visible.

- [ ] **Step 3: Commit**

```bash
cd ~/dotfiles
git add docs/
git commit -m "docs: add design spec and implementation plan to repo"
```

---

## Task 18: Tag `look/initial`

- [ ] **Step 1: Verify clean tree**

```bash
cd ~/dotfiles
git status
```

Expected: `nothing to commit, working tree clean`.

- [ ] **Step 2: Create the tag**

```bash
git tag look/initial
```

- [ ] **Step 3: Verify**

```bash
git tag -l 'look/*'
git log --oneline -1
```

Expected: `look/initial` listed, recent commit on `main`/`master`.

---

## Task 19: Final end-to-end verification

- [ ] **Step 1: Open a fresh Ghostty window (not a leftover from earlier)**

Quit all Ghostty windows, then `open -a Ghostty`.

- [ ] **Step 2: Run the smoke-test checklist in that window**

In the new pane:

```bash
echo "tests starting"
echo "--- 1. shell loaded clean ---"
echo "no errors above this line is the test"
echo "--- 2. starship prompt visible ---"
echo "(check the prompt looks like the description, with branch/python info)"
echo "--- 3. aliases work ---"
type reload && type dots && type mkcd
echo "--- 4. plugins active ---"
echo "type something then press → to test zsh-autosuggestions"
echo "--- 5. secrets loaded ---"
echo "SIGMA_CLIENT_ID set: ${SIGMA_CLIENT_ID:+yes}"
echo "FOUNDRY_TOKEN set: ${FOUNDRY_TOKEN:+yes}"
echo "--- 6. ghostty reload-config works ---"
echo "press ⌘⇧, — should see a brief toast about reloading"
echo "--- 7. ghostty splits work ---"
echo "press ⌘D — should split right"
echo "--- 8. font size grows ---"
echo "press ⌘= a couple times — text should grow"
echo "tests complete"
```

Each `echo "---"` is a checkpoint — the user verifies the corresponding feature.

- [ ] **Step 3: Spot-check the repo state**

```bash
cd ~/dotfiles
git status                  # → clean
git tag -l 'look/*'         # → look/initial
git log --oneline | head    # → all expected commits
ls -la                       # → all expected files
```

- [ ] **Step 4: Tell the user how to use it from here**

Verbatim message to the user:

> Setup complete. You're on a clean look/initial tag.
>
> From now on, when you want to tweak something, just `dots` to jump here,
> edit the relevant file, then `reload` (zsh) or ⌘⇧, (Ghostty). When you
> hit a state you love, ask Claude to use the `tag-look` skill — it snapshots
> the current state as a named look you can return to later.
>
> When new credentials come up, use the `add-secret` skill so we route them
> safely instead of hardcoding.
>
> iTerm2 is still installed; uninstall it whenever you're ready. The original
> .zshrc is backed up to `~/.zshrc.pre-dotfiles` and the install.sh backup
> directory if you ever want to look back.

---

## Done

The repo at `~/dotfiles/` is now the source of truth for terminal personalization. Future sessions in that directory will pick up the `CLAUDE.md` context automatically. Backlog work (Sketchybar, AeroSpace, launcher app, additional skills) lives in `BACKLOG.md` and gets pulled in via separate, smaller specs + plans.

---

## Self-review notes

**Spec coverage:**
- ✓ Ghostty config — Task 3
- ✓ Zsh modules (env/path/plugins/aliases/functions/prompt + entry) — Task 5
- ✓ Conda block — intentionally **dropped** based on diagnostic findings (conda/miniconda not installed); documented in plan header
- ✓ Starship preset + analyst tweaks — Task 4
- ✓ Secrets relocation + example template — Tasks 6 + 9
- ✓ bootstrap.sh — Task 2
- ✓ install.sh — Tasks 8 + 10
- ✓ CLAUDE.md — Task 12
- ✓ CHEATSHEET.md — Task 13
- ✓ README.md — Task 14
- ✓ BACKLOG.md, CHANGELOG.md — Task 15
- ✓ Three starter skills — Task 16
- ✓ Spec + plan moved into repo — Task 17
- ✓ Git tag `look/initial` — Task 18
- ✓ Final verification — Task 19

**Risks the plan mitigates:**
- Broken shell post-migration: `install.sh` backs up conflicts; Task 9 Step 1 adds an extra `.zshrc.pre-dotfiles` backup.
- Secrets in conversation: Task 9 explicitly tells the user to populate secrets in their own terminal, not via Claude.
- Wrong conda paths: diagnosed up front; conda module dropped.
- ghcup dead path: diagnosed up front; dropped from path.zsh.

**Out of scope (deferred to BACKLOG.md):**
- Sketchybar, AeroSpace, launcher app, btop, iTerm2 uninstall, Python tooling consolidation, public-repo publish, additional skills.
