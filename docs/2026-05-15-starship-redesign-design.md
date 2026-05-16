# Starship Prompt Redesign — Design

**Date:** 2026-05-15
**Status:** Approved in conversation

## Goal

Slim the Starship prompt from the heavy Catppuccin Powerline preset to a tight,
3-segment cool-palette setup that fits the user's analyst workflow and reduces
visual noise.

## Decisions

- **Segments (3):** dir + git + python. Cut command duration, OS, username,
  time, conda, and 9 unused language modules (C, Rust, Go, Node, Bun, PHP,
  Java, Kotlin, Haskell).
- **Colors:** cool-only chain — sapphire (dir) → blue (git) → lavender (python).
- **Layout:** two-line — info on top, prompt character alone on the next line.
- **Prompt character:** `❯` green on success, red on the previous command's
  non-zero exit.
- **File:** edit `starship/starship.toml` in place. It's symlinked to
  `~/.config/starship.toml`, so the change is live on next prompt render.
- **Size:** ~290 lines → ~80 lines (drop unused module config blocks).

## Kept from current

- Powerline chevron transitions between segments.
- Catppuccin Mocha palette block (untouched at the bottom of the file).
- Directory icon substitutions (Documents, Downloads, Music, Pictures, Developer).
- Path truncation: last 3 directories when deeper.
- Git status indicators: `[!]` dirty, `[⇡N]` ahead, `[⇣N]` behind, `[≠]` diverged.

## Iteration plan

User will live with the new prompt for ~30 seconds of real use immediately
after the edit lands (cd around, run `git status`, activate a venv). If
something feels off, iterate in-file and reload. Commit only after the prompt
feels stable. Optionally tag `look/<name>` once it's truly dialed.

## Out of scope

- Adding info segments (battery, weather, hostname, time)
- Changing layout from two-line to one-line
- Changing palette away from Catppuccin Mocha
- Adding language modules back

## Success criteria

- Prompt renders without errors after `reload` (or new shell)
- All 3 expected segments visible when in `~/dotfiles` with python venv active
- In `~/`, only dir segment shows (no git, no python)
- Inside a project with venv, all 3 show
- Prompt char turns red after `false; ` and back to green after `true; `
