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
