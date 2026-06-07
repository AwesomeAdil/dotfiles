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
| Cycle workspace prev/next | ⌥← / ⌥→ (wraps 1↔9) |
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
| App-dock switcher | ⌥D → Tab/⇧Tab cycle · ⏎ launch · Esc cancel |
| Palette picker | ⌥T → type/↑↓ pick (8 palettes) · ⏎ swap all · Esc cancel |
| Wallpaper picker | ⌥W → ←↑↓→ browse (live preview) · ⏎ keep · Esc restore |
| Workspace overview | ⌥↑ → ←↑↓→ move · 1–9/⏎/click jump · Esc close (⌥↑ again toggles) |
| Doc reader (last Claude doc) | ⌥G → scroll · t sections · ⌘+/− size · Esc close |
| Notes (Obsidian) | ⌥N → filter/↑↓ · ⏎ open · +New note → ⌘⏎ folder · ⌘S edit |
| Terminal transparency | ⌥[ more opaque · ⌥] more transparent (live) |

**Building nested layouts** (Amethyst's "Tall" equivalent): open 3 windows
side-by-side, focus the rightmost, ⌥⌃H to join the middle+right into a
stacked sub-container. ⌥⇧R if it ever goes weird.

**Spaces & Mission Control:** AeroSpace cycles workspaces on `⌥←` / `⌥→`, and
the `⌥↑` overview replaces Mission Control. The native macOS bits that never
reflected AeroSpace — Mission Control (`⌃↑`), App Exposé, "Move a space"
(`⌃←/→`), and the 3-finger vertical swipe — are auto-disabled by `install.sh`
(`native-mission-control --off`), which frees `⌃←/→` for shell word-jump.
Reverse anytime with `native-mission-control --on`.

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
| Jump word left / right | ⌃← / ⌃→ |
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
| Swap colour palette | ⌥T overlay, or the `swap-palette` skill |
| Change wallpaper | ⌥W overlay, or the `set-wallpaper` skill |
| Read a Claude spec/plan | ⌥G (last doc), or `doc-overlay <file>` |
| Jot/edit an Obsidian note | ⌥N overlay (capture, find, edit in place) |
| Nudge terminal transparency | ⌥[ / ⌥] (live), or `set-opacity` |
| Tweak random Pokémon banner | edit `zsh/welcome.zsh` |
| Visualize Apple Music | `cava` (needs Multi-Output → BlackHole as system output) |
| Revert to a tagged look | `git checkout look/<name> -- . && ./install.sh` |

## Break-time toys
Terminal fidget / fun. Install on demand; not part of `bootstrap.sh`. Add new
finds here as you go — this is the curiosity shelf.

### Eye candy / system info
| Command | What | Install |
|---|---|---|
| `fastfetch` | modern neofetch replacement (neofetch is unmaintained) | `brew install fastfetch` |
| `onefetch` | fastfetch but for the current git repo | `brew install onefetch` |
| `btop` | process/CPU/mem dashboard | `brew install btop` |
| `gping <host>` | ping with live ASCII chart | `brew install gping` |

### Weather / world
| Command | What |
|---|---|
| `curl wttr.in` | full forecast for your IP location |
| `curl wttr.in/Toronto?0` | current conditions only |
| `curl wttr.in/?format=3` | one-line summary (sketchybar-friendly) |
| `curl rate.sx/btc` | crypto price chart in ASCII |
| `curl parrot.live` | dancing parrot, pure fidget (Ctrl-C to escape) |

### Motion / ambient
| Command | What | Install |
|---|---|---|
| `cava` | audio visualizer (already configured ✓) | already installed |
| `pipes.sh` | animated pipes screensaver | `brew install pipes-sh` |
| `cmatrix` | the Matrix digital rain | `brew install cmatrix` |
| `asciiquarium` | ASCII fish tank, genuinely soothing | `brew install asciiquarium` |

### Silly / joke
| Command | What | Install |
|---|---|---|
| `sl` | steam locomotive when you typo `ls` | `brew install sl` |
| `fortune \| cowsay \| lolcat` | classic rainbow nonsense | `brew install fortune cowsay lolcat` |
| `figlet "hello"` | big ASCII banners | `brew install figlet` |
| `toilet -f mono12 -F gay "hi"` | figlet with color filters | `brew install toilet` |

### SSH / telnet destinations (the "go to a server" thing)
No install needed — just connect.

| Command | What |
|---|---|
| `telnet towel.blinkenlights.nl` | Star Wars Episode IV in ASCII (the classic) |
| `ssh sshtron.zachlatta.com` | multiplayer Tron light cycles vs strangers |
| `ssh terminal.shop` | buy coffee from your terminal (real, amusing) |
| `nc mapscii.me` | scrollable ASCII world map, pan/zoom with mouse |

### Tiny games (offline fidget)
| Command | What | Install |
|---|---|---|
| `nudoku` | sudoku TUI | `brew install nudoku` |
| `bastet` | evil tetris | `brew install bastet` |
| `moon-buggy` | drive a buggy over craters | `brew install moon-buggy` |

### Real time-sinks (roguelikes — hours, not minutes)
| Command | What | Install |
|---|---|---|
| `crawl` | Dungeon Crawl Stone Soup. Streamlined, fair, winnable in 5–20h. **Start here.** | `brew install crawl` |
| `nethack` | NetHack (1987). Baroque, encyclopedic, you-vs-the-wiki at nethackwiki.com | `brew install nethack` |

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
