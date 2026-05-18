# Cheatsheet

A single-page reference. New here? Skim once and use the table-of-contents
mentally. Pin this file in your editor.

## Window manager (AeroSpace)
Modifier convention: `alt` = focus/layout, `alt+shift` = move/destructive.
Source-of-truth (canonical): `docs/keymap.md` — or run `wmkeys` in the shell.

| Action | Shortcut |
|---|---|
| Focus window left/down/up/right | ⌥H / ⌥J / ⌥K / ⌥L |
| Move/swap window | ⌥⇧ + H/J/K/L |
| Focus workspace N | ⌥1 … ⌥9 |
| Move window to workspace N | ⌥⇧1 … ⌥⇧9 |
| Previous workspace | ⌥` (backtick) |
| Focus monitor prev/next | ⌃⌥← / ⌃⌥→ |
| Throw window to monitor prev/next | ⌃⌥⇧← / ⌃⌥⇧→ |
| Fullscreen | ⌥F |
| Toggle split orientation | ⌥E |
| Tiles ↔ accordion | ⌥A |
| Toggle floating | ⌥⇧Space |
| Close window | ⌥⇧Q |
| Balance window sizes | ⌥0 |
| Flatten workspace tree | ⌥⇧R |
| Resize mode (enter) | ⌥R → H/J/K/L → ⏎ to exit |
| Join with neighbor | ⌥⌃ + H/J/K/L |
| Reload AeroSpace config | ⌥⇧C |

**Building nested layouts** (Amethyst's "Tall" equivalent): open 3 windows
side-by-side, focus the rightmost, ⌥⌃H to join the middle+right into a
stacked sub-container. ⌥⇧R if it ever goes weird.

**First-run system tweak (once per Mac):** AeroSpace binds `ctrl-←` / `ctrl-→`
to cycle workspaces, but macOS Mission Control claims those keys by default
and intercepts them before AeroSpace sees them. Disable in:
`System Settings → Keyboard → Keyboard Shortcuts → Mission Control →
uncheck "Move left a space" and "Move right a space"`.

## When Claude Code's TUI looks corrupted (after a window resize)
Caused by SIGWINCH (terminal size change) mid-render. Try in order:

| Try | What it does |
|---|---|
| Type one char + ⌫ | tickles the TUI into re-rendering its current state |
| ⌃L | clears screen; TUI redraws from scratch |
| ⌘K (Ghostty) | clears scrollback; TUI redraws |
| Drag the window edge one pixel | sends a fresh SIGWINCH; usually fixes stuck redraws |
| `reset` (in a fresh prompt) | nuclear option — full terminal reset, may need to relaunch claude |

(AeroSpace makes this rarer in practice: you stop free-dragging windows.
Workspace switches send one clean resize event that TUIs handle fine.)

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
| Tweak random Pokémon banner | edit `zsh/welcome.zsh` |
| Visualize Apple Music | `cava` (needs Multi-Output → BlackHole as system output) |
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
