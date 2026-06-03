# Changelog

Tag previous looks you liked with `git tag look/<name>`. Revert with
`git checkout look/<name> -- .` then `./install.sh`.

## 2026-06-03 — sketchybar modernization (titles, widgets, cava, wifi name)

Big restyle + features for the top bar. Event-driven / slow-poll, so idle stays
near-flat. Every accent is semantic, so the whole bar follows `swap-palette`.

**Look**
- Segmented dark pills per item (CRUST) on a translucent SURFACE0 gray bar;
  taller bar (38px); blur off. `bin/swap-palette` now paints the bar
  `0xcc<surface0>` so pill contrast survives theme swaps.
- New `sketchybar/settings.sh` (shared dimensions/animation); `colors.sh` gained
  semantic accent vars (TITLE/WIFI/VOLUME/MEDIA/PILL_BG) that follow the palette.

**Workspace titles** — centered accent pill naming the focused workspace; rename
on the fly with `alt-shift-t` or by clicking it (`bin/rename-workspace`). Names
persist in `sketchybar/workspace_names`.

**Widgets** — volume (click-mute, scroll), wifi, battery (self-refreshes every
2 min). Dropped the redundant front-app pill; merged clock + pomodoro into one.

**Wifi network name** — `bin/wifi-ssid.swift` + `bin/build-wifi-ssid`: a signed
CoreLocation/CoreWLAN `.app` run by a LaunchAgent (macOS only unredacts the SSID
for a launchd-owned process), caching to `~/.cache/wifi-ssid`. Degrades to a
connected icon if a future macOS breaks it. See `docs/wifi-ssid-helper.md`.

**cava in the bar** — `alt-shift-v` toggles a visualizer: routes output to the
Multi-Output device, runs cava (raw → Braille center-mirror waveform) via a
launchd bridge, restores output + volume keys when off. Files: `bin/cava-toggle`,
`bin/cava-sketchybar`, `cava/config-bar`.

Spec: `docs/superpowers/specs/2026-06-02-sketchybar-modernization-design.md`
Plan: `docs/superpowers/plans/2026-06-02-sketchybar-modern-phase1.md`

## 2026-05-18 — AeroSpace multi-monitor keybinds
- `ctrl-alt-←/→` → `focus-monitor --wrap-around prev/next`
- `ctrl-alt-shift-←/→` → `move-node-to-monitor --wrap-around prev/next`
- Convention: extends the existing `alt = focus / alt+shift = move` rule, scoped
  to monitors via the `ctrl-alt-` namespace (matches the `ctrl-left/right`
  workspace cycle, just one modifier away)
- docs/keymap.md + CHEATSHEET updated. Reload with `⌥⇧C`.

## 2026-05-17 — cava + BlackHole (audio visualizer for Apple Music)
- `brew install cava` + `brew install --cask blackhole-2ch` added to `bootstrap.sh`
- `cava/config` symlinked to `~/.config/cava/config` by `install.sh`
- Config uses `portaudio` (Homebrew cava is built without `audio_unit`); `source = auto` reads the system input device, which we point at BlackHole 2ch
- Catppuccin Macchiato gradient (blue → mauve, 8 stops)
- **One-time setup per machine** — BlackHole is a loopback driver, so audio has to go out *to* it AND come back in *from* it:
  1. (If freshly installed) `sudo killall coreaudiod` so Core Audio picks up the new driver without rebooting
  2. Open **Audio MIDI Setup** (Spotlight: `audio midi`)
  3. `+` (bottom-left) → **Create Multi-Output Device**
  4. Check **MacBook Pro Speakers** (or your headphones) **and** **BlackHole 2ch**. Drift Correction on everything except the master.
  5. **System Settings → Sound → Output** → pick the Multi-Output Device (so you still hear music)
  6. **System Settings → Sound → Input** → pick **BlackHole 2ch** (so cava reads the loopback)
  7. Play music in Apple Music → run `cava` in a terminal
- To disable visualization later: switch system output back to plain Speakers. The Multi-Output Device + Input setting can stay defined.
- Tweak colors / sensitivity in `cava/config`. Quit with `q` or `⌃C`.

## 2026-05-15 — Pokémon colorscripts on shell startup
- New `zsh/welcome.zsh` module — random Pokémon ASCII on every interactive shell
- Installed via user-local git clone of `phoneybadger/pokemon-colorscripts` (GitLab); symlinked into `~/.local/bin/`. `bootstrap.sh` automates the clone+symlink. (No brew tap was available at implementation time.)
- Knobs: small sprite (`--no-title`), all generations, ~1-in-64 shiny rate
- Skipped for non-interactive shells, non-tty subshells, and when the binary is missing
- Startup cost: marginal cost of `pokemon-colorscripts` is mean 33ms / max 70ms (10 runs). Well inside the 100ms p50 / 150ms p95 budget.
- Tweak in `zsh/welcome.zsh`; disable by commenting the source line in `~/.zshrc`; upgrade with `git -C ~/.local/share/pokemon-colorscripts pull`
- Spec: `docs/superpowers/specs/2026-05-15-pokemon-colorscripts-design.md` · Plan: `docs/superpowers/plans/2026-05-15-pokemon-colorscripts.md`

## 2026-05-15 — Sketchybar + AeroSpace integration  (tag: `look/sketchybar-aerospace`)
Minimal sketchybar driven by AeroSpace workspace events, with per-space app-icon strips.
- 9 numbered workspaces, focused workspace highlighted in Catppuccin Mocha mauve
- Per-workspace app-icon strips via `sketchybar-app-font` (kvndrsslr v2.0.40)
- Front-app pill renders the active app's glyph via `icon_map.sh`
- Bar styling: top, height 30, `blur_radius=30`, base @ 80% opacity, 10px corner-radius pills
- Event-driven: `aerospace_workspace_change` (from AeroSpace `exec-on-workspace-change`)
  + `front_app_switched` (built-in) + `power_source_change` + 60s clock scheduler. Zero polling.
- `ctrl-left`/`ctrl-right` cycle workspaces (replaces native Mission Control shortcut)
- `show_in_fullscreen=on` so the bar stays visible in fullscreen apps
- AeroSpace `outer.top=38` reserves vertical space for sketchybar
- Ghostty `macos-titlebar-style = hidden` for chrome-free terminal windows
- Requires: System Settings → Control Center → Menu Bar Only → Auto-hide = **Always**
  (macOS Tahoe 26.3 broke the `_HIHideMenuBar` defaults key — only the GUI toggle works)

## 2026-05-15 — AeroSpace replaces Amethyst (trial start)  (tag: `look/aerospace-trial-start`)
- AeroSpace 0.20.3-Beta installed via Homebrew cask `nikitabobko/tap/aerospace`
- Config: `aerospace/aerospace.toml`, symlinked by `install.sh`
- Keymap source-of-truth: `docs/keymap.md` (alt-based, i3-style,
  forward-compat with yabai+skhd)
- 9 numbered workspaces (letter-workspaces dropped on purpose)
- 8px gaps; 38px top gap to clear sketchybar
- `exec-on-workspace-change` hooked into sketchybar's
  `aerospace_workspace_change` trigger
- Layout extensions added during smoke-test (not in original spec):
  alt+a (tiles↔accordion), alt+0 (balance), alt+shift+r (flatten),
  alt+ctrl+h/j/k/l (join-with)
- **JankyBorders** (FelixKratz/formulae/borders) installed for the
  focus indicator AeroSpace deliberately lacks — Catppuccin Mocha
  mauve, 4px round, transparent inactive
- Amethyst stays installed but Login Item disabled — safety fallback
  for the 2-week trial
- No SIP changes
- 2-week trial gate: decide on yabai-with-animations migration on or
  after 2026-05-29

## 2026-05-15 — Minimal sketchybar
- Custom macOS status bar replacing the native menu bar
- 4 items, all event-driven (no polling): Spaces · Active app · Battery · Clock
- Catppuccin Mocha palette, JetBrains Mono Nerd Font, top position, ~90% opacity
- Idle CPU: **0.0%** over a 60s sample, 11MB RSS (acceptance: <0.5% per proc, <1% total)
- Plugin scripts are not resident at idle — they fire only on sketchybar events
- Old FelixKratz config archived to `~/.dotfiles-backup-20260515-183646/` by install.sh
- Spaceman tracked on BACKLOG as fallback if this ever feels heavy

## 2026-05-15 — Initial setup  (tag: `look/initial`)
- Ghostty + Catppuccin Mocha + JetBrains Mono Nerd Font 14pt
- Background opacity 0.75, blur 30, macOS titlebar-style tabs
- Starship prompt (Catppuccin Mocha preset + analyst tweaks)
- Zsh modularized into env/path/plugins/aliases/functions/prompt
- Secrets moved out to `~/.config/zsh/secrets.zsh` (gitignored)
- Three starter Claude skills: `add-secret`, `swap-theme`, `tag-look`
