# AeroSpace trackpad gestures (aerospace-swipe)

3-finger trackpad swipe ←/→ → AeroSpace workspace prev/next. AeroSpace has no
native gesture support, so this rides a small external daemon.

## What it is

- Upstream: [acsandmann/aerospace-swipe](https://github.com/acsandmann/aerospace-swipe)
  — a launchd daemon that reads raw trackpad multitouch (private
  MultitouchSupport framework) and runs `aerospace workspace`.
- Built from source to `~/.local/src/aerospace-swipe` (NOT in this repo). The
  LaunchAgent `~/Library/LaunchAgents/com.acsandmann.swipe.plist` points at the
  built binary inside that clone, so **the clone must persist**.
- `bootstrap.sh` clones + builds + loads it. `install.sh` symlinks the config
  and reloads the daemon.

## Config (repo-managed)

`aerospace-swipe/config.json` → `~/.config/aerospace-swipe/config.json`.

| key             | val   | meaning                              |
|-----------------|-------|--------------------------------------|
| `fingers`       | 3     | finger count for the gesture         |
| `wrap_around`   | true  | 9 → 1 wraps (matches `alt-←/→`)       |
| `skip_empty`    | true  | swipe skips empty workspaces         |
| `haptic`        | true  | haptic tick on each switch           |
| `natural_swipe` | false | swipe-left = prev, swipe-right = next |

After editing: `make -C ~/.local/src/aerospace-swipe restart` (or re-run
`install.sh`). Flip `natural_swipe` if the direction feels reversed. Advanced
tuning knobs (velocity/travel thresholds) live in the upstream `config.md`.

## Permission

First launch prompts once for **Accessibility** (Settings → Privacy &
Security → Accessibility). Until granted, the daemon logs `Waiting for
accessibility permission...` to `/tmp/swipe.err` and does nothing.

## Conflict handling

`bin/native-mission-control --off` disables BOTH native 3-finger swipe axes —
vertical (Mission Control / App Exposé) and horizontal (swipe-between-pages /
spaces) — so a workspace swipe doesn't also flip browser pages or native
Spaces. Reverse with `native-mission-control --on`.

## Manage

| task      | command                                          |
|-----------|--------------------------------------------------|
| logs      | `/tmp/swipe.out` · `/tmp/swipe.err`              |
| reload    | `make -C ~/.local/src/aerospace-swipe restart`   |
| uninstall | `make -C ~/.local/src/aerospace-swipe uninstall` |
