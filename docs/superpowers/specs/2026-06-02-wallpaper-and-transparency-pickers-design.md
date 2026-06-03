# Wallpaper picker + transparency control — design

- **Date:** 2026-06-02
- **Status:** Design — awaiting user review
- **Author:** brainstorming session
- **Topic:** a hotkey-launched, themed wallpaper picker backed by a dedicated
  per-palette wallpapers folder, plus live terminal-transparency nudge keys.

## 1. Goal

Give Adil two fast, aesthetic "desktop feel" controls that fit the existing
dotfiles idiom (the `swap-palette` engine + `palette-picker` overlay + skill,
bound to `⌥T`):

1. A **wallpaper picker** — a native, themed, borderless overlay (`⌥W`) that
   shows wallpaper **thumbnails** and live-previews them on the real desktop as
   you browse. Backed by a dedicated, organized wallpapers folder.
2. **Terminal transparency control** — live nudge keys (`⌥[` / `⌥]`) that step
   Ghostty's `background-opacity` and reload instantly, so the terminal can be
   tuned to whatever wallpaper is up.

Motivation: wallpapers are currently scattered across `~/Pictures` and
`~/Desktop` with junk names (`1354305.jpg`, `0qrz1l`,
`moon-and-mountains-…-purm`), there is no quick way to switch them, and
different wallpapers want different terminal opacity.

## 2. User decisions (locked)

| Decision        | Choice                                            |
|-----------------|---------------------------------------------------|
| Picker form     | Hotkey overlay, **not** terminal, **not** macOS dialog |
| Visual style    | Themed thumbnail grid w/ live desktop preview     |
| Folder org      | **Paired with palettes** (one subfolder per palette) |
| Seeding         | **Migrate** existing images **+ curate** more (ask before fetch) |
| Transparency    | **Live nudge keys** (`⌥[` / `⌥]`), no overlay     |
| Coupling        | swap-palette does **not** auto-set wallpaper by default; opt-in hook left in place |

Environment facts that constrain the design:

- macOS **26.3 (Tahoe)**; wallpaper store is `com.apple.wallpaper/Store/Index.plist`.
- `osascript … set picture of every desktop` is the working setter (read-back
  verified live).
- Swift toolchain present (`swift 6.3.2`, CLT) — native overlay is viable, no
  Xcode needed.
- Ghostty reload is **SIGUSR2 only**; other signals crash it.
- `⌥W`, `⌥[`, `⌥]` are unbound in `aerospace/aerospace.toml`.

## 3. Architecture

Mirror the proven `swap-palette` shape: a pure-bash **engine** (testable with
bats), a thin **picker** front-end, **data** on disk, **install wiring**, a
**keybind**, and a **skill** + docs. New pieces:

```
bin/set-wallpaper          engine: set/list/random/restore desktop wallpaper
bin/wallpaper-picker.swift source: themed thumbnail-grid overlay
  → compiled to ~/.local/bin/wallpaper-picker by install.sh
bin/set-opacity            engine: nudge/set Ghostty background-opacity + reload
~/Pictures/Wallpapers/<slug>/   per-palette image folders (NOT in git)
.claude/skills/set-wallpaper/   skill (mirrors swap-palette/swap-theme docs)
test/set-wallpaper.bats    engine tests
test/set-opacity.bats      engine tests
```

Touched existing files: `install.sh`, `aerospace/aerospace.toml`,
`docs/keymap.md`, `CHEATSHEET.md`, `README.md`, `.gitignore`,
`.claude/skills/tag-look/SKILL.md`.

The 8 palette slugs (from `palettes/*.sh`) are the canonical folder names:
`latte frappe macchiato mocha tokyo-night gruvbox rose-pine nord`.

## 4. Components

### 4.1 Wallpapers folder

- Canonical store: `WALLPAPER_DIR="${WALLPAPER_DIR:-$HOME/Pictures/Wallpapers}"`.
- One subfolder per palette slug. Images live **outside** git (binary bloat);
  `install.sh` ensures the 8 subfolders exist.
- `.gitignore` gets a guard so no stray image is ever committed even if the
  folder is symlinked into the repo later.

### 4.2 `bin/set-wallpaper` (engine, pure bash, `set -euo pipefail`)

| Invocation                 | Behaviour                                       |
|----------------------------|-------------------------------------------------|
| `set-wallpaper <path>`     | Save current → state file, then set via osascript |
| `set-wallpaper --current`  | Print current wallpaper path                    |
| `set-wallpaper --list [slug]` | List images (a palette's folder, or all)     |
| `set-wallpaper --random [slug]` | Set a random image (scoped to slug if given) |
| `set-wallpaper --restore`  | Re-set the previously saved wallpaper           |
| `-h/--help`                | Usage                                           |

- Setter: `osascript -e 'tell application "System Events" to set picture of
  every desktop to POSIX file "<path>"'`.
- Previous-wallpaper state saved to `${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/wallpaper.prev`
  (so `--restore` and the picker's Esc work). Not in git.
- Slug resolution and listing are pure → covered by bats. The osascript side
  effect is validated by a manual integration check.

### 4.3 `bin/wallpaper-picker.swift` → `wallpaper-picker` (overlay)

- A single-file SwiftUI app, compiled to `~/.local/bin/wallpaper-picker`.
- Borderless floating panel (`NSPanel`, `.floating` level, non-activating) so
  AeroSpace leaves it alone (an explicit float rule is the fallback if needed).
- Reads `WALLPAPER_DIR`; renders a **thumbnail grid grouped by palette**,
  scrolled to the **current** palette's section on open (current palette read
  via `swap-palette --current`).
- Theming: reads the active palette's hex (BASE/SURFACE/TEXT/MAUVE) so the
  overlay matches the desktop — same colors `palette-picker` uses
  (`#24273a` / `#363a4f` / mauve `#c6a0f6` for Macchiato).
- Interaction: arrow keys move; movement **live-applies** the highlighted
  wallpaper to the real desktop (debounced ~150 ms) so you see the full image;
  **Enter** commits; **Esc** restores the original (via the saved state) and
  closes. Selection delegates to `bin/set-wallpaper`.

### 4.4 `bin/set-opacity` (engine, pure bash)

| Invocation              | Behaviour                                         |
|-------------------------|---------------------------------------------------|
| `set-opacity <0..1>`    | Clamp, rewrite `background-opacity` line, reload  |
| `set-opacity --up [s]`  | current + step (default 0.05), clamp ≤ 1.00, reload |
| `set-opacity --down [s]`| current − step, clamp ≥ 0.00 (floor configurable), reload |
| `set-opacity --current` | Print current opacity                             |

- Edits `background-opacity = N` in `$DOTFILES/ghostty/config` via `sed`
  (same idiom as `swap-palette`'s line-1 rewrite).
- Reload: `kill -s USR2 $(pgrep -x ghostty)` **only** — reuse `swap-palette`'s
  `reload_ghostty` verbatim. No other signal.
- Values rounded to 2 decimals; sensible floor (e.g. 0.30) so the terminal
  never becomes invisible — floor is a named constant.

### 4.5 AeroSpace keybinds (`[mode.main.binding]`)

```
alt-w               = 'exec-and-forget /Users/dillards/.local/bin/wallpaper-picker'
alt-leftSquareBracket  = 'exec-and-forget /Users/dillards/.local/bin/set-opacity --down'
alt-rightSquareBracket = 'exec-and-forget /Users/dillards/.local/bin/set-opacity --up'
```

(Exact bracket key tokens verified against AeroSpace's key table during
implementation.) `docs/keymap.md` updated in the same change — it is the
documented source of truth for every binding.

### 4.6 `tag-look` integration

The existing `tag-look` skill already lists opacity as a notable setting.
Extend its CHANGELOG template to also capture the **current wallpaper**
(basename + palette folder) so a saved "look" = palette + theme + font +
opacity + wallpaper. No engine change — a docs/skill edit.

### 4.7 Skill + docs

- New `.claude/skills/set-wallpaper/SKILL.md` mirroring `swap-palette`/`swap-theme`:
  how to swap, list, randomize, the `⌥W` overlay, and the authoring path for
  adding wallpapers to a palette folder.
- Transparency documented in the same skill or a short note (it is keybind-only,
  no overlay).
- `CHEATSHEET.md` gains `⌥W`, `⌥[`, `⌥]`. `README.md` gains a short section.

### 4.8 `install.sh` wiring

- `chmod +x` + symlink `bin/set-wallpaper`, `bin/set-opacity` into `~/.local/bin`.
- Compile `bin/wallpaper-picker.swift` → `~/.local/bin/wallpaper-picker`
  (`swiftc -O`), guarded so a missing toolchain warns rather than fails the
  whole install.
- `mkdir -p` the 8 `~/Pictures/Wallpapers/<slug>` folders.

### 4.9 Optional coupling hook (opt-in, default OFF)

`swap-palette` gains an opt-in (`PALETTE_SET_WALLPAPER=1` env or `--wallpaper`
flag) that, after swapping, calls `set-wallpaper --random <slug>` for the new
palette. Off by default so the user keeps picking by feeling. Spec'd now,
wired minimally; can be promoted later.

## 5. Data flow

```
⌥W → wallpaper-picker → (browse, live-apply debounced)
        ↳ set-wallpaper <path> → osascript → desktop
        ↳ Esc → set-wallpaper --restore (saved prev)

⌥] → set-opacity --up → sed ghostty/config → kill -s USR2 ghostty → live
⌥[ → set-opacity --down → … (same)
```

## 6. Image migration + curation

1. **Inventory** existing wallpapers in `~/Pictures` + `~/Desktop` (the moon /
   mountain / snow images already present, plus the current Desktop jpg).
2. **Copy** (never move/delete) each into the best-fitting palette folder with
   a clean kebab name (e.g. snowy peaks → `nord/`, purple moon mist →
   `tokyo-night/` or `mocha/`). Mapping reviewed with the user.
3. **Curate**: propose a small per-palette starter set; **confirm sources with
   the user before any download**. Nothing fetched without consent.

## 7. Risks & mitigations

| Risk                                   | Mitigation                          |
|----------------------------------------|-------------------------------------|
| osascript sets only current space/display on multi-space | Acceptable for primary use; validate with a real set; document the limit. Tahoe `Index.plist` fallback only if it proves insufficient. |
| Live-apply janks on every keypress     | Debounce ~150 ms; apply on movement settle |
| Swift panel gets tiled by AeroSpace    | NSPanel floating/non-activating; AeroSpace float rule as fallback |
| Wrong Ghostty reload signal crashes it | Reuse `reload_ghostty` (SIGUSR2 only), do not invent |
| Images accidentally committed          | Keep store outside repo + `.gitignore` guard |
| Bracket key token names differ in AeroSpace | Verify against AeroSpace key table before finalizing binds |

## 8. Testing

- `test/set-wallpaper.bats` — listing, slug scoping, `--current`, `--random`
  selection, `--restore` reads saved state (mirror `swap-palette.bats` harness
  with a `DOTFILES`/`WALLPAPER_DIR` tmpdir).
- `test/set-opacity.bats` — clamp math, floor, line rewrite on a temp config,
  `--up`/`--down`/`--current`, no-op when Ghostty absent.
- Swift overlay: manual smoke (launch, browse, live preview, Enter/Esc) — not
  unit-tested.
- Run: `bats test/` (bats-core already in `bootstrap.sh`).

## 9. Phasing (for the implementation plan)

1. Folder + `.gitignore` + `set-wallpaper` engine + bats + migrate existing.
2. `wallpaper-picker.swift` overlay + `⌥W` + install compile/symlink.
3. `set-opacity` engine + `⌥[`/`⌥]` + bats.
4. `tag-look` integration + `set-wallpaper` skill + `keymap.md`/`CHEATSHEET`/`README`.
5. Curate per-palette starter wallpapers (with consent).

## 10. Out of scope (YAGNI)

- A transparency overlay UI (keys only).
- Per-wallpaper remembered opacity.
- Multi-monitor per-display wallpapers.
- Auto wallpaper-on-palette-swap by default (left as opt-in hook only).
- Committing images into the repo.
```
