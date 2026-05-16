# Pokémon colorscripts on shell startup — design

**Date:** 2026-05-15
**Status:** approved (amended mid-implementation, see Amendment below)
**Source request:** `docs/next-sessions/01-pokemon-colorscripts.md` (BACKLOG item #1)

## Amendment — 2026-05-15

The originally-approved install method was `brew tap acxz/pokemon-colorscripts`. At
implementation time the tap returned 404 — the upstream repo had been deleted. No
working brew formula (in homebrew-core or elsewhere) for pokemon-colorscripts was
found at the time of implementation. Switched to a user-local git clone of the
upstream `phoneybadger/pokemon-colorscripts` GitLab repo, with a symlink into
`~/.local/bin/` (which is already on `$PATH` via `zsh/path.zsh` line 8).

Tradeoffs: upgrades are now manual (`git -C ~/.local/share/pokemon-colorscripts pull`)
instead of `brew upgrade`. No sudo required either way. The feature itself is
identical — same binary, same Pokémon set, same flags. `bootstrap.sh` gains a small
clone+symlink+chmod block instead of two `brew` lines.

The decisions table and "Files touched" entry below have been updated in place.

## Goal

A random Pokémon ASCII sprite prints when a new interactive terminal opens.
Pure delight; must not make shell startup feel laggy.

## Decisions

| Dimension | Choice | Notes |
|---|---|---|
| Install | Git clone `https://gitlab.com/phoneybadger/pokemon-colorscripts.git` to `~/.local/share/pokemon-colorscripts`, then symlink `pokemon-colorscripts` into `~/.local/bin/` | No sudo. `~/.local/bin` is already on PATH via `zsh/path.zsh:8`. Amended from the original brew-tap plan after the tap 404'd at install time. |
| Wiring | New `zsh/welcome.zsh` module, sourced from `.zshrc` between `functions.zsh` and `prompt.zsh` | Clean separation from prompt config. Room to grow if other welcome-banner ideas land later. |
| Frequency | Every interactive shell | Maximum delight; budget-permitting. |
| Sprite size | Small (`--no-title`, no `--big`) | Fits comfortably in tmux/splits; faster to render. |
| Generation pool | All gens (no `--generations` flag) | Maximum variety. User opted out of the gen-1 nostalgia option. |
| Shiny rate | ~1 in 64 (`(( RANDOM < 512 ))` → `--shiny`) | RANDOM range is 0–32767. 32768/64 ≈ 512. Roughly weekly cadence given normal shell usage. |
| Performance budget | ≤ 100ms p50 / ≤ 150ms p95 added to startup | If exceeded, fall back to 1-in-5 frequency gate. |

## Files touched

### New
- `zsh/welcome.zsh` — the colorscripts call + guards. Full contents in §Implementation below.
- `docs/superpowers/specs/2026-05-15-pokemon-colorscripts-design.md` — this file.

### Modified
- `zsh/.zshrc` — add one `source` line for `welcome.zsh` (after `functions.zsh`, before `prompt.zsh`).
- `bootstrap.sh` — add an idempotent git clone + symlink block after the brew section. Clones to `~/.local/share/pokemon-colorscripts` and symlinks into `~/.local/bin/`. Re-running runs `git pull` if the clone exists, no-op if the symlink is already in place.
- `CHANGELOG.md` — new dated entry recording the brew tap, the module, and the knob values.
- `CHEATSHEET.md` — one row under the "This repo" table pointing at `zsh/welcome.zsh`.
- `BACKLOG.md` — check off item #1 ("Pokémon colorscripts").

### Deleted
- `docs/next-sessions/01-pokemon-colorscripts.md` — the handoff session is done.

## Implementation

### `zsh/welcome.zsh`

```zsh
# Random Pokémon ASCII on shell startup. Tweak knobs below.
# Disable: comment the source line in ~/.zshrc.
[[ -o interactive && -t 1 ]] || return                # only interactive TTYs
command -v pokemon-colorscripts >/dev/null || return  # silent if uninstalled

# Knobs
local _shiny=()
(( RANDOM < 512 )) && _shiny=(--shiny)                # ~1 in 64

pokemon-colorscripts --random --no-title "${_shiny[@]}" 2>/dev/null
```

Guard rationale:
- `[[ -o interactive && -t 1 ]]` — skip scripts, non-tty subshells, vim shell-outs.
- `command -v` — silent no-op if the brew package is ever uninstalled. No error spam, no broken shells.
- `2>/dev/null` — swallows the rare broken-pipe message if the user ⌃C's during render.
- `local _shiny=()` — keeps the helper var out of the user's environment after sourcing.

### `.zshrc` diff

```diff
 source "$HOME/dotfiles/zsh/functions.zsh"
+source "$HOME/dotfiles/zsh/welcome.zsh"
 source "$HOME/dotfiles/zsh/prompt.zsh"
```

### `bootstrap.sh` additions

A new block after the brew section. Idempotent — re-running runs `git pull` if the
clone exists, no-op if the symlink is already in place:

```bash
# Fun: random Pokémon ASCII on shell startup (used by zsh/welcome.zsh)
POKE_DIR="$HOME/.local/share/pokemon-colorscripts"
POKE_BIN="$HOME/.local/bin/pokemon-colorscripts"
if [ -d "$POKE_DIR/.git" ]; then
  git -C "$POKE_DIR" pull --quiet
else
  mkdir -p "$(dirname "$POKE_DIR")"
  git clone --depth 1 https://gitlab.com/phoneybadger/pokemon-colorscripts.git "$POKE_DIR"
fi
mkdir -p "$HOME/.local/bin"
ln -sfn "$POKE_DIR/pokemon-colorscripts.py" "$POKE_BIN"
```

## Verification plan

1. **Pre-install baseline** — capture mean shell startup, 10 runs:
   ```
   for i in {1..10}; do /usr/bin/time -p zsh -i -c exit; done 2>&1 | rg real
   ```
2. **Install** brew tap + package.
3. **Add `welcome.zsh`** and source line.
4. **Post-install measurement** — same 10-run loop. Compute mean delta.
5. **Manual smoke test** — open 3–4 new Ghostty tabs, confirm:
   - Different Pokémon appear each time.
   - Sprite renders without overflowing a standard ~30-row window.
   - No errors / no broken-pipe noise.
6. **Budget check** — if mean delta exceeds 100ms (p50) or any single run exceeds 150ms, fall back to the 1-in-5 frequency gate and re-measure.
7. **Negative-path checks** — confirm no print in: `zsh -c 'echo hi'` (non-interactive), `vim` `:!ls` (subshell), `echo | zsh -i` (non-tty stdin).

## Documentation

### CHANGELOG.md (drafted now, not tagged yet)

Append a new section above the existing 2026-05-15 entry:

```
## 2026-05-15 — Pokémon colorscripts on shell startup
- New `zsh/welcome.zsh` module — random Pokémon ASCII on every interactive shell
- Installed via `acxz/pokemon-colorscripts` brew tap (added to `bootstrap.sh`)
- Knobs: small sprite (`--no-title`), all generations, ~1-in-64 shiny rate
- Skipped for non-interactive shells, non-tty subshells, and when the binary is missing
- Tweak in `zsh/welcome.zsh`; disable by commenting the source line in `~/.zshrc`
```

### CHEATSHEET.md (one row added to "This repo" table)

```
| Tweak random Pokémon banner | edit `zsh/welcome.zsh` |
```

### Tag handling

User will run the `tag-look` skill manually after living with it for a while.
Open clarification at design time: writing a CHANGELOG entry now would conflict
with `tag-look` appending another one. **Resolution: keep the entry above
untagged for now; when `tag-look` runs later, tag the existing entry rather
than letting the skill add a duplicate.** Note this to the user when invoking
`tag-look`.

## Out of scope (explicit)

- **No `poke` alias** for manual re-roll. Add later if requested — one line in `aliases.zsh`.
- **No caching / daily-marker logic** — frequency is "every shell".
- **No theming integration** — colorscripts ships its own ANSI palette, which
  is visually compatible with the existing Catppuccin Mocha terminal theme.
- **No generation filter** — all gens chosen.
- **No fancy fallback hierarchy** in the brew install (e.g. "try tap, else
  git clone"). If the tap install fails, the bootstrap fails loudly and we
  fix it manually. Avoids tangled install logic for a fun feature.

## Risks & mitigations

| Risk | Mitigation |
|---|---|
| Startup latency exceeds budget | Pre/post measurement, fall back to 1-in-5 gate. |
| Upstream GitLab repo disappears | Already-cloned copy keeps working indefinitely; `command -v` guard prevents a missing binary from breaking shells. Re-evaluate if upstream goes silent for a long stretch. |
| Sprite output corrupts prompts in unusual terminals | Module is a single file; comment one line in `.zshrc` to disable instantly. |
| Shiny logic surprises the user (e.g. too rare / too common) | Single tunable: `RANDOM < N`. Change `N` and reload. |
