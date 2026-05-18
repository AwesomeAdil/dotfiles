# Backlog

Not in scope for the current state. Tackle in order; don't pull from here
without user approval.

> 📝 **Session-handoff prompts** for the next three items live at
> `docs/next-sessions/`. Open a fresh Claude session from `~/dotfiles`
> (`dots && claude`), then paste the relevant prompt block.

## Queued — next sessions

### 1. Pokémon colorscripts (fun, low-stakes warmup) ✓ done 2026-05-15
- [x] Random Pokémon ASCII on shell startup
      Shipped — see `zsh/welcome.zsh` and CHANGELOG.
      Spec: `docs/superpowers/specs/2026-05-15-pokemon-colorscripts-design.md`
      Plan: `docs/superpowers/plans/2026-05-15-pokemon-colorscripts.md`
      Source: https://gitlab.com/phoneybadger/pokemon-colorscripts

### 2. Window manager — AeroSpace installed, yabai gated on trial
- [x] Install AeroSpace as Amethyst replacement
      (tag: `look/aerospace-trial-start`)
- [x] JankyBorders for focus indicator (Catppuccin Mocha mauve)
- [ ] 2-week trial: do I miss animations enough to take the SIP step?
      Trial-start date: 2026-05-15. Review on or after 2026-05-29.
      Day-0 signal: positive — "much less buggy than amethyst, i don't
      think i will need yabai." Still complete the trial; revisit on date.
      Spec: `docs/superpowers/specs/2026-05-15-window-manager-design.md`
      Plan: `docs/superpowers/plans/2026-05-15-window-manager.md`
- [ ] If yes → open yabai-with-animations spec (separate session)
- [ ] If no → uninstall Amethyst (drag `/Applications/Amethyst.app` to
      Trash — it was installed manually, not via Homebrew cask),
      tag `look/aerospace-only`, close this thread

## Stage 4 — Desktop / launcher
- [ ] Pick a launcher app and stick with it (Raycast or speedoflight)
      User has tried before and not stuck with one. Pair with a "make it
      load on login" reminder so it stays in habit.

## Stage 5 — Audio visualizer ✓ done 2026-05-17
- [x] cava + BlackHole 2ch installed via `bootstrap.sh`
- [x] `cava/config` (Macchiato purple-heavy palette) symlinked by `install.sh`
- [ ] One-time GUI: create Multi-Output Device in Audio MIDI Setup, set as
      system output. Walkthrough in CHANGELOG "cava + BlackHole" entry.
- [ ] (Optional) tag `look/cava` once the visualizer is dialed in

## Future skills
- [ ] `add-alias` skill — drop a new alias into aliases.zsh and reload
- [ ] `add-zsh-plugin` skill — add a plugin to plugins.zsh safely
- [ ] `audit-path` skill — find dead/duplicate PATH entries
- [ ] `rotate-secret` skill — guide for rotating a leaked credential

## Ideas / maybe-someday
- [ ] Spaceman as a fallback if sketchybar ever feels heavy
      (https://github.com/ruittenb/Spaceman — space indicator only)
- [ ] btop theming to match Catppuccin
- [ ] iTerm2 uninstall (once Ghostty is proven reliable)
- [ ] Python tooling consolidation (currently nothing installed; pick one
      next time you need Python heavy)
- [ ] tmux or zellij (only if workflow shifts toward many parallel sessions)
- [ ] Publish dotfiles to GitHub (requires secrets-scrub audit pass first)
- [ ] Cleanup other `~/.config/*` (mozilla, vercel-plugin, etc. — most are
      app-managed; review whether any are worth absorbing)
