# Wi-Fi SSID helper

The only **compiled** piece in these dotfiles. It exists so the sketchybar
Wi-Fi widget can show the real network **name**. Built 2026-06-03.

## Why it has to exist

macOS 14+ **redacts the Wi-Fi SSID** from every plain command-line tool —
`networksetup`, `ipconfig getsummary`, `system_profiler` all return
`<redacted>` unless the asking process holds **Location Services** permission.
There is no shell-only way around it (verified on this machine).

## The other gotcha: "responsible process"

Even with Location permission granted, macOS only unredacts the SSID for the
process it considers **responsible**. A helper launched as a child of the shell
or of sketchybar is attributed to the *parent* (still redacted). Only a process
launched by **launchd / LaunchServices** is its own responsible process.

That's why the agent runs `open -g` (LaunchServices) instead of the binary
directly — `open` makes the app its own responsible process. Running the raw
binary from launchd did **not** work; routing through `open -g` does.

## How it works

```
LaunchAgent (every 60s)
  → /usr/bin/open -g  ~/.local/share/WifiSSID.app
      → app reads SSID via CoreWLAN (authorized, own responsible process)
      → writes the name to  ~/.cache/wifi-ssid
sketchybar/plugins/wifi.sh
  → reads ~/.cache/wifi-ssid  (cheap, no privileged call)
  → shows  󰖩 <name>
```

## Files

| File | Role |
|---|---|
| `bin/wifi-ssid.swift` | source: CoreLocation auth + CoreWLAN read → cache |
| `bin/build-wifi-ssid` | compiles, signs the `.app` bundle, loads the agent |
| `~/.local/share/WifiSSID.app` | built+signed bundle (not in git) |
| `~/Library/LaunchAgents/com.adil.wifissid.plist` | the timer (generated) |
| `~/.cache/wifi-ssid` | the cached name wifi.sh reads |
| `sketchybar/plugins/wifi.sh` | consumer; falls back to icon if empty |

`install.sh` runs `bin/build-wifi-ssid`, which is idempotent.

## One-time setup

First run pops a **Location** prompt (or appears in System Settings → Privacy &
Security → Location Services as **WifiSSID**) — allow/toggle it on once. Done.

## If it ever breaks (future macOS API change)

`wifi.sh` already degrades gracefully: empty cache → clean connected icon, no
name. The bar keeps working. To fully remove:

```sh
launchctl bootout gui/$(id -u)/com.adil.wifissid
rm -rf ~/.local/share/WifiSSID.app ~/Library/LaunchAgents/com.adil.wifissid.plist ~/.cache/wifi-ssid
```

Then optionally drop the SSID line from `wifi.sh` (it no-ops without the cache
anyway). Rationale for taking this on lives in
`docs/superpowers/specs/2026-06-02-sketchybar-modernization-design.md`.
