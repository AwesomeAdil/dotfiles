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
