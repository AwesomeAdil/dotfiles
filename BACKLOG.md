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
- [ ] NEW direction (chosen 2026-06-02): a themed choose-gui app-launcher,
      companion to Raycast (NOT a full replacement — choose can't do search/
      calc/clipboard/extensions). Scope: app launch + a few custom actions,
      headline action = display sleep (`pmset displaysleepnow`). Reuses the
      same choose mechanism + Catppuccin tint as the alt-t palette picker.
      Its own spec → plan → build when picked up.

## Stage 5 — Audio visualizer ✓ done 2026-05-17
- [x] cava + BlackHole 2ch installed via `bootstrap.sh`
- [x] `cava/config` (Macchiato purple-heavy palette) symlinked by `install.sh`
- [ ] One-time GUI: create Multi-Output Device in Audio MIDI Setup, set as
      system output. Walkthrough in CHANGELOG "cava + BlackHole" entry.
- [ ] (Optional) tag `look/cava` once the visualizer is dialed in

## Stage 6 — Alphonso-inspired desktop polish (captured 2026-06-01)

Inspired by `Harman1307/Alphonso` (a Linux/MangoWM rice on r/unixporn).
Alphonso itself is Wayland-only — we adapt the *ideas*, not port it. Four
independent threads, each its own spec → plan → build. Feasibility is an
honest macOS read. Don't pull without approval.

### B. Custom app dock  ✓ built 2026-06-02 (autostart load pending)
- [x] Bottom dock = a SECOND sketchybar instance ("bottom_bar", position
      bottom): a centered translucent island of the 6 main apps (Firefox,
      Messages, Calendar, Music, Claude, Ghostty), reusing the stack's
      `sketchybar-app-font` glyphs + Catppuccin colors. Files in `bottom_bar/`.
- [x] App-switcher mode: `alt-d` opens it (shows dock, highlights first app,
      enters aerospace `dock` mode); `tab`/`shift-tab` cycle, `enter` launches,
      `esc`/`alt-d` cancel; a mouse-click also launches + exits. Engine:
      `bottom_bar/switch.sh`; bindings in `aerospace.toml [mode.dock.binding]`.
- [ ] Activate autostart on this machine: load the LaunchAgent
      (`bottom_bar/local.bottom_bar.plist`) — wired into `install.sh`; needs one
      `launchctl bootstrap` or a fresh `./install.sh`. Until then the dock is a
      manual launch (gone on reboot).
      Spec: docs/superpowers/specs/2026-06-02-app-dock-switcher-design.md

### A. Wallpaper + theme picker  (Alphonso 3D carousel)
- [x] Theme picker BUILT 2026-06-02 — `alt-t` opens a native borderless
      choose-gui overlay (Catppuccin-tinted) listing the 4 Catppuccin
      variants; enter swaps the whole stack (ghostty/sketchybar/starship/
      cava/borders) via `bin/swap-palette`. On branch `feat/palette-picker`
      (not yet merged to main).
      FORK RESOLVED: went curated-Catppuccin (hand-tuned), not adaptive.
      Spec: docs/superpowers/specs/2026-06-02-palette-picker-overlay-design.md
      Plan: docs/superpowers/plans/2026-06-02-palette-picker-overlay.md
- [ ] Enhancement thread (requested 2026-06-02, user "huge fan"). Its own
      spec → plan → build when picked up:
      • more palettes beyond the 4 Catppuccin variants (Tokyo Night,
        Gruvbox, Rosé Pine, …) — add `palettes/<name>.sh` (swap-palette skill
        already documents this authoring path)
      • per-theme wallpaper: each palette sets a matching wallpaper on swap
        (recent macOS needs `desktoppr` or an AppleScript helper)
      • deeper per-theme customization (per-variant accent choices, etc.)
      Feasibility: 🟢 medium. The engine is already data-driven, so additive.

### C. Workspace overview / Mission-Control-style preview  ✓ done 2026-06-03
- [x] `alt-up` → themed 3×3 SwiftUI overlay of all 9 workspaces with **live
      window previews** (real screenshots captured on switch; app icons as
      fallback for unvisited spaces). Shipped the hard version, not just the
      icon popup. Replaces native Mission Control (disabled).
      Spec: docs/superpowers/specs/2026-06-03-workspace-overview-design.md

### D. Trackpad swipe gestures  ("steal the swipes")  ✗ tried & removed 2026-06-04
- [ ] Tried **acsandmann/aerospace-swipe** (launchd daemon, 3-finger swipe →
      workspace). Detection became reliable once tuned (lower thresholds,
      `skip_empty` off, direction = `natural_swipe` true). BUT the workspace
      overview's screencapture-on-switch fought the daemon's raw-multitouch
      reading — each ~0.15s grab made the *next* swipe misread, so it stayed
      buggy in real use. Removed the whole thing (daemon, config, native
      horizontal-swipe disable reverted to default).
      Lesson for any retry: a screencapture-on-switch and a multitouch-reading
      gesture daemon contend. Would need capture fully gated off during active
      swiping, or a gesture tool that reads at a higher level (e.g.
      BetterTouchTool) instead of raw multitouch.

### E. Claude session alerts  ✓ done 2026-06-04
- [x] A red/green **ring around a workspace's pill** the instant a Claude Code
      session in that workspace needs you — blocked on a permission/decision
      (red) or finished its turn and parked (green) — plus a sound (Submarine
      for blocks, a soft Tink for turn-done). Event-driven off Claude Code
      hooks (Notification/Stop/UserPromptSubmit/SessionStart/SessionEnd) → a
      bash dispatcher writes per-session state → `claude_dots.sh` recolors the
      pill border. Self-suppresses sound when you're already on that workspace;
      `claude-alert-sound` toggles sound off/on. Built for running many
      parallel sessions across workspaces and seeing at a glance which one is
      waiting (`alt-N` to it).
      Spec: docs/superpowers/specs/2026-06-04-claude-workspace-alerts-design.md
      Plan: docs/superpowers/plans/2026-06-04-claude-workspace-alerts.md

### F. Claude doc-overlay reader  ✓ done 2026-06-05
- [x] A floating, palette-tinted **themed reader** for the specs / plans /
      explainers Claude writes: Claude runs `doc-overlay <file>` and a
      borderless WKWebView card floats on top — stepped heading typography,
      `t` to jump sections, copy-able code, ⌘+/⌘- live resize, persistent
      until esc/✕. ⌥G reopens the last doc. Palette-aware (re-tints on
      `swap-palette`). Clones the wallpaper-picker shell.
      Spec: docs/superpowers/specs/2026-06-05-doc-overlay-design.md
      Plan: docs/superpowers/plans/2026-06-05-doc-overlay.md
- [ ] Roadmap (requested 2026-06-06, user "very happy"; each its own
      spec → plan → build). The through-line: grow the reader toward
      Obsidian-flavored markdown + a small action bar, so it doubles as a
      notes/preview surface for things imported into Obsidian.
      • **Approve/reject actions** — buttons in the card that send a verdict
        (+ optional note) back to Claude. Bridge already exists (JS→native
        `control` channel); open design Q is the return path (state file
        Claude reads next turn vs. notification). 🟢 medium.
      • **Highlight important parts** — render Obsidian-style callouts
        (`> [!important]`, `[!note]`, `[!warning]`) with an accent strip, so
        Claude can flag the key sections. Pairs with the Obsidian goal
        (same syntax). 🟢 low-medium, high value.
      • **Visualizations for research** — vendor Mermaid (like markdown-it)
        so ```mermaid blocks render as flowcharts/graphs client-side. NOTE:
        not token-expensive — diagrams are just text Claude emits; the
        overlay renders them for free. 🟢 medium.
      • **Personal notes → Obsidian** — ✓ SHIPPED 2026-06-07 as
        `bin/note-overlay` (⌥N). Grew during brainstorm from a capture box into
        a unified themed notes surface: a home list of recent vault notes
        (recently-modified first, fuzzy by name; noisy folders hidden via the
        editable `note-overlay/exclude`, seeded with `Reading Dashboard`) +
        `+ New note` capture (folder-routed via the editable
        `note-overlay/folders`) + edit-in-place. Clones the doc-overlay shell
        (themed WKWebView editor); direct filesystem write (no `obsidian://`,
        no focus steal). Satisfies the launcher roadmap #4 "notes → Obsidian"
        too (the launcher just needs a `CUSTOM` row when it's built).
        Spec: docs/superpowers/specs/2026-06-07-note-overlay-design.md ·
        Plan: docs/superpowers/plans/2026-06-07-note-overlay.md
        Still-open follow-ons (each its own thread): doc-overlay
        Obsidian-flavored rendering (callouts/Mermaid); Claude *summarizes*
        jotted notes; in-overlay render preview / content search.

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
