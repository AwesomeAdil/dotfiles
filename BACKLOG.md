# Backlog

Not in scope for the current state. Tackle in order; don't pull from here
without user approval.

> 📝 **Session-handoff prompts** for the next three items live at
> `docs/next-sessions/`. Open a fresh Claude session from `~/dotfiles`
> (`dots && claude`), then paste the relevant prompt block.

## Queued — next sessions

### 1. Pokémon colorscripts (fun, low-stakes warmup)
- [ ] Random Pokémon ASCII on shell startup
      See: `docs/next-sessions/01-pokemon-colorscripts.md`
      Source: https://gitlab.com/phoneybadger/pokemon-colorscripts

### 2. Status bar — Spaceman vs sketchybar
- [ ] Custom macOS menu bar (likely sketchybar)
      See: `docs/next-sessions/02-status-bar.md`
      Notes: prior sketchybar install on old Mac caused slowness due to heavy
      preset scripts. This time use minimal + event-driven config.

### 3. Window manager — AeroSpace vs yabai-with-animations
- [ ] Replace Amethyst with a real tiling WM
      See: `docs/next-sessions/03-window-manager.md`
      Notes: yabai requires partial SIP disable for animations; AeroSpace
      avoids that but has no animations. Decision pending.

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
