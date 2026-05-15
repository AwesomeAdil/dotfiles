# Design — Window manager: AeroSpace-first with forward-compat keymap

**Date:** 2026-05-15
**Status:** Approved, awaiting implementation plan
**Replaces:** Amethyst (currently installed)
**Project:** `~/dotfiles`

## Context

Amethyst is the current macOS tiling window manager. It works but feels heavy:
default bindings are `cmd+alt+shift+<letter>` four-finger chords, layouts are
preset rather than dynamic, and the experience is "instant snap" with no motion
feedback.

The honest preference is Hyprland-style visuals (smooth window motion,
satisfying dynamic tiling). Hyprland is Linux-only, so the macOS options are:

- **AeroSpace** — i3-inspired, TOML config, NO animations, NO SIP changes.
- **yabai (vanilla)** — powerful tiling, no animations, partial SIP disable
  needed for advanced features.
- **yabai-with-animations forks** (e.g. FelixKratz/yabai, nstickney/yabai) —
  window animations on top of yabai, still need SIP work.

The user is conflicted on partially disabling SIP — willing in principle if the
payoff is clearly worth it, but doesn't want to commit blind. Animation
expectations are modest: smooth window motion is enough; no need for
workspace-blur or Hyprland-tier desktop effects (which macOS can't do anyway
without much hackier territory).

## Decision

**Install AeroSpace first. Run for ~2 weeks. Decision gate at the end on
whether to migrate to a yabai-with-animations fork.**

Reasoning:

1. The "conflicted on SIP" signal is real and should not be overridden by
   speculation. AeroSpace lets us keep SIP fully on and still get a massive
   upgrade over Amethyst.
2. The 2-week trial reveals whether the actual want is "real tiling WM" (which
   AeroSpace already delivers) vs "window animations specifically" (which only
   yabai-fork delivers). Most users who think they want animations are actually
   reacting to bad tiling. The trial cuts through that uncertainty cheaply.
3. The migration cost — the user's main concern — is neutralized by the
   forward-compat keymap below: a future AeroSpace → yabai+skhd switch is a
   config-grammar rewrite, not a re-learn of muscle memory.
4. Rollback is clean at every stage: AeroSpace is a Homebrew cask, Amethyst
   stays installed (but disabled at login) during the trial, and the dotfiles
   commit can be reverted in one command.

## Keymap — the migration insurance

Modifier: `alt` for focus/layout, `alt+shift` for move/destructive actions.
This subset is expressible identically in both AeroSpace TOML and skhd
`.skhdrc` — only the surrounding grammar differs.

| Action | Binding | Notes |
|---|---|---|
| Focus window left/down/up/right | `alt + h/j/k/l` | vim-direction muscle memory |
| Move/swap window left/down/up/right | `alt + shift + h/j/k/l` | "stronger" = add shift |
| Focus workspace 1..9 | `alt + 1..9` | |
| Move focused window to workspace 1..9 | `alt + shift + 1..9` | |
| Focus previous workspace | `alt + grave` | `tab` is taken by macOS app switcher |
| Toggle fullscreen | `alt + f` | |
| Toggle split orientation | `alt + e` | i3 convention |
| Toggle floating | `alt + shift + space` | `alt+space` solo is a common Spotlight rebind target |
| Close focused window | `alt + shift + q` | |
| Enter resize mode | `alt + r` | inside mode: `h/j/k/l` resize, `esc/enter` exit |
| Reload WM config | `alt + shift + c` | i3 convention |

**Conflicts deliberately avoided:** `cmd+*` (too much macOS/app overlap),
`alt+tab` (system app switcher), `alt+space` solo, `ctrl+arrows` (Mission
Control / Spaces).

**Source of truth:** `docs/keymap.md` holds this table. AeroSpace's TOML is
hand-derived from it. A future `.skhdrc` would be hand-derived from the same
table. The table is the contract; the configs are renderings.

**Amethyst muscle-memory note:** AeroSpace with this keymap will feel
noticeably lighter on the fingers (2 keys held instead of 4). Expect ~2-3 days
of reaching for the wrong chord before the new map settles.

## File layout

```
aerospace/aerospace.toml          → symlinked to ~/.config/aerospace/aerospace.toml
docs/keymap.md                    → WM keymap source of truth
install.sh                        → add aerospace symlink to the existing idempotent installer
BACKLOG.md                        → mark Stage 3 as in-progress, note yabai is gated on trial outcome
CHANGELOG.md                      → "AeroSpace replaces Amethyst" entry when we tag a look
```

The AeroSpace config will:

- Use AeroSpace's own workspaces, not macOS Spaces. (macOS Spaces have poor
  scripting hooks; AeroSpace's workspace model gives instant switching and
  clean sketchybar integration later.)
- Apply Catppuccin Mocha colors where AeroSpace exposes them (gaps,
  indicators).
- Use small gaps to start: inner=8, outer=8 (tune by feel over the trial; the
  number lives in `aerospace.toml`, not buried in the spec).
- Disable animations explicitly (it has none anyway — making the absence
  intentional in config matches the rest of the user's "intentional
  configuration" pattern).

## Amethyst migration order (safety first)

1. `brew install --cask nikitabobko/tap/aerospace`
2. Add `aerospace/aerospace.toml` to the repo, link via `install.sh`
3. **Quit Amethyst** (do NOT uninstall yet — it stays as the fallback during
   the trial)
4. Launch AeroSpace, smoke test for 30 minutes: 4–5 windows, swap, resize,
   workspace switching, config reload via `alt+shift+c`
5. Disable Amethyst's "Start at Login" in System Settings → General →
   Login Items
6. Commit dotfiles changes, tag `look/aerospace-trial-start`
7. **Live with it ~2 weeks**
8. End-of-trial review (see decision gate below)

## 2-week trial — decision gate

| Question | If yes → | If no → |
|---|---|---|
| Do I miss animations enough to take the SIP step? | Open separate spec: yabai-fork research + SIP plan | Stay on AeroSpace, declare done |
| Are there layouts AeroSpace can't do that I need? | Same — open the yabai migration spec | — |
| Has macOS update broken AeroSpace? | Check AeroSpace release notes; usually fast to patch | — |

If "no" across the board:

- `brew uninstall --cask amethyst`
- `rm -rf ~/.config/amethyst`
- Tag `look/aerospace-only`
- Close this thread in BACKLOG

If "yes" on animations:

- Open a new session, write a separate design spec for yabai-fork migration.
  That spec must research current fork maintenance state (FelixKratz/yabai,
  nstickney/yabai, others) before recommending one.
- Migration is mechanical: same keymap table → `.skhdrc`, install
  yabai-fork + skhd, do the SIP dance, swap config. Estimated half a Saturday
  including SIP reboot.

## Rollback paths

| Stage | Failure mode | Recovery |
|---|---|---|
| Install | AeroSpace won't launch / breaks display | Quit AeroSpace, re-launch Amethyst (still installed), file an issue |
| Config edit | Bad TOML, WM unusable | `alt+shift+c` to reload; if still broken, `git checkout aerospace/aerospace.toml` |
| 2 weeks in | AeroSpace not clicking, animations needed | Migrate to yabai-fork (separate spec) using the same keymap table |
| 2 weeks in | Whole experiment regretted | `brew uninstall --cask aerospace`, re-enable Amethyst's login item, `git revert` the dotfiles commit |

Critically: SIP is never touched in this spec. There is no irreversible
operation anywhere in the migration order.

## Out of scope / deferred

- **Sketchybar / status bar** — already queued as the next BACKLOG session.
  Works with both AeroSpace and yabai. Decoupled from this spec.
- **yabai-with-animations migration** — gated on the trial outcome. Separate
  future spec, separate session.
- **Karabiner-Elements / hyper key** — not needed for this keymap. `alt`-based
  chords are comfortable; if they ever feel cramped, add Karabiner later.
- **Launcher app** (Raycast vs speedoflight) — Stage 4 in BACKLOG, independent.
- **macOS Spaces integration** — explicitly avoided. AeroSpace's own
  workspaces are the model.

## Open questions

These do not need to be resolved before implementation, but should be tracked:

- **Catppuccin Mocha values for AeroSpace.** AeroSpace exposes limited color
  knobs (mainly the inner/outer gap indicators if any). Concrete hex values to
  use will be determined while writing `aerospace.toml`.
- **Workspace count.** Default to 1..9 in keymap, but the user may settle on
  fewer (4-5) in practice. Keymap supports up to 9; actual usage will tune.
- **Per-app rules.** Some apps (Finder modal sheets, system dialogs) probably
  want to float by default. Initial config will float a known-good list;
  additions are easy edits.

## Success criteria

The trial succeeds (regardless of which WM wins at the end) if:

1. The user can do every Amethyst-era action with the new keymap by week 2
   without consulting `docs/keymap.md`.
2. No work disruption during the migration: Amethyst remains a working
   fallback for the first 24-48 hours.
3. The trial answer at week 2 is evidence-based ("I noticed I missed X") not
   speculation-based ("I think I'd want Y").

The implementation plan (next step) will turn this design into an ordered
checklist with concrete commands and config snippets.
