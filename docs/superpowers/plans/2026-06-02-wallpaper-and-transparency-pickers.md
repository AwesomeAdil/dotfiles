# Wallpaper Picker + Transparency Keys — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a hotkey-launched, themed wallpaper picker (with live desktop preview) backed by per-palette wallpaper folders, plus live Ghostty transparency nudge keys.

**Architecture:** Mirror the existing `swap-palette` shape — pure-bash, bats-tested **engines** (`bin/set-wallpaper`, `bin/set-opacity`) do the work; a thin themed **SwiftUI overlay** (`bin/wallpaper-picker.swift` + bash launcher) is the front-end; AeroSpace keybinds + `install.sh` wire it; a skill + docs round it out. Wallpaper images live outside git under `~/Pictures/Wallpapers/<palette>/`.

**Tech Stack:** bash 3.2 (macOS), `osascript` (wallpaper setter), `sed`/`awk`, `bats-core` (tests), Swift 6.x via CommandLineTools (SwiftUI + AppKit `NSPanel`), AeroSpace, Ghostty (`SIGUSR2` reload).

**Branch:** `feat/wallpaper-picker` (already created; spec committed at `4e62c5c`). Commit after every task. Merge to `main` only after the user verifies.

---

## Spec reference

`docs/superpowers/specs/2026-06-02-wallpaper-and-transparency-pickers-design.md`

## File structure

| Path | Responsibility | Action |
|------|----------------|--------|
| `bin/set-wallpaper` | Engine: set/list/random/restore desktop wallpaper | Create |
| `bin/set-opacity` | Engine: nudge/set Ghostty opacity + SIGUSR2 reload | Create |
| `bin/wallpaper-picker.swift` | Themed SwiftUI thumbnail overlay (source) | Create |
| `bin/wallpaper-picker` | Bash launcher: theme env + exec compiled binary | Create |
| `test/set-wallpaper.bats` | Engine tests (stubbed osascript) | Create |
| `test/set-opacity.bats` | Engine tests (temp ghostty config) | Create |
| `.claude/skills/set-wallpaper/SKILL.md` | Skill: swap/list/randomize + authoring path | Create |
| `install.sh` | Compile Swift, symlink bins, mkdir folders | Modify |
| `aerospace/aerospace.toml` | Binds `⌥W`, `⌥[`, `⌥]` | Modify |
| `docs/keymap.md` | Source-of-truth for keybinds | Modify |
| `.gitignore` | Guard against committing images | Modify |
| `.claude/skills/tag-look/SKILL.md` | Snapshot wallpaper in a "look" | Modify |
| `CHEATSHEET.md`, `README.md` | User-facing docs | Modify |
| `~/Pictures/Wallpapers/<palette>/` | Image store (NOT git) | Create at install |

The 8 palette slugs (canonical folder names, from `palettes/*.sh`):
`latte frappe macchiato mocha tokyo-night gruvbox rose-pine nord`.

---

## Phase 1 — Wallpapers folder + `set-wallpaper` engine

### Task 1.1: `.gitignore` guard so images are never committed

**Files:**
- Modify: `.gitignore`

- [ ] **Step 1: Append an images guard**

Add to the end of `.gitignore`:

```gitignore
# Wallpaper images live under ~/Pictures/Wallpapers (outside the repo).
# Guard against ever committing binaries if a wallpapers/ dir is symlinked in.
wallpapers/
*.jpg
*.jpeg
*.png
*.heic
```

Note: the repo currently tracks no images, so these globs are safe. If a
future tracked asset needs an exception, add a `!path` negation.

- [ ] **Step 2: Verify nothing currently-tracked gets ignored**

Run: `git check-ignore -v $(git ls-files) ; echo "exit=$?"`
Expected: no output lines (no tracked file matches), `exit=1`.

- [ ] **Step 3: Commit**

```bash
git add .gitignore
git commit -m "chore(wallpaper): gitignore guard for wallpaper images"
```

### Task 1.2: `set-wallpaper --list` (and slug scoping)

**Files:**
- Create: `bin/set-wallpaper`
- Test: `test/set-wallpaper.bats`

- [ ] **Step 1: Write the failing test**

Create `test/set-wallpaper.bats`:

```bash
#!/usr/bin/env bats

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  SUT="$REPO/bin/set-wallpaper"
  export WALLPAPER_DIR="$BATS_TEST_TMPDIR/walls"
  export XDG_STATE_HOME="$BATS_TEST_TMPDIR/state"
  mkdir -p "$WALLPAPER_DIR/nord" "$WALLPAPER_DIR/macchiato"
  : > "$WALLPAPER_DIR/nord/snow-peak.jpg"
  : > "$WALLPAPER_DIR/nord/fjord.png"
  : > "$WALLPAPER_DIR/macchiato/dune.jpg"
  : > "$WALLPAPER_DIR/macchiato/notes.txt"   # non-image, must be ignored

  # Stub osascript: 'get picture' echoes $OSA_CURRENT; 'set picture' logs args.
  export OSA_LOG="$BATS_TEST_TMPDIR/osa.log"
  export OSA_CURRENT="$BATS_TEST_TMPDIR/original.jpg"
  : > "$OSA_CURRENT"
  cat > "$BATS_TEST_TMPDIR/osascript" <<'EOF'
#!/usr/bin/env bash
if printf '%s ' "$@" | grep -q 'get picture'; then
  printf '%s\n' "${OSA_CURRENT}"
else
  printf '%s\n' "$*" >> "$OSA_LOG"
fi
EOF
  chmod +x "$BATS_TEST_TMPDIR/osascript"
  export OSASCRIPT="$BATS_TEST_TMPDIR/osascript"
}

@test "--list lists all images across palettes, sorted, ignoring non-images" {
  run "$SUT" --list
  [ "$status" -eq 0 ]
  printf '%s\n' "${lines[@]}" | grep -q "macchiato/dune.jpg"
  printf '%s\n' "${lines[@]}" | grep -q "nord/snow-peak.jpg"
  printf '%s\n' "${lines[@]}" | grep -q "nord/fjord.png"
  ! printf '%s\n' "${lines[@]}" | grep -q "notes.txt"
}

@test "--list <slug> scopes to one palette folder" {
  run "$SUT" --list nord
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 2 ]
  printf '%s\n' "${lines[@]}" | grep -q "nord/fjord.png"
  ! printf '%s\n' "${lines[@]}" | grep -q "macchiato"
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `bats test/set-wallpaper.bats`
Expected: FAIL — `bin/set-wallpaper` does not exist (status 127 / command not found).

- [ ] **Step 3: Create the engine with `--list`**

Create `bin/set-wallpaper`:

```bash
#!/usr/bin/env bash
set -euo pipefail

DOTFILES="${DOTFILES:-$HOME/dotfiles}"
WALLPAPER_DIR="${WALLPAPER_DIR:-$HOME/Pictures/Wallpapers}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles"
PREV_FILE="$STATE_DIR/wallpaper.prev"
OSASCRIPT="${OSASCRIPT:-osascript}"

PALETTES=(latte frappe macchiato mocha tokyo-night gruvbox rose-pine nord)

# --- osascript wrappers (overridable for tests) ---------------------------
_get_picture() {
  "$OSASCRIPT" -e 'tell application "System Events" to get picture of current desktop'
}
_set_picture() {  # $1 = POSIX path
  "$OSASCRIPT" -e "tell application \"System Events\" to set picture of every desktop to \"$1\"" >/dev/null
}

# --- helpers --------------------------------------------------------------
list() {  # $1 = optional slug
  local root="$WALLPAPER_DIR"
  [ -n "${1:-}" ] && root="$WALLPAPER_DIR/$1"
  [ -d "$root" ] || return 0
  find "$root" -type f \
    \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.heic' \) \
    2>/dev/null | sort
}

usage() {
  cat >&2 <<EOF
usage: set-wallpaper <path>           set the desktop wallpaper
       set-wallpaper --current        print the current wallpaper path
       set-wallpaper --list [slug]    list wallpapers (optionally one palette)
       set-wallpaper --random [slug]  set a random wallpaper
       set-wallpaper --restore        re-set the previous wallpaper
palettes: ${PALETTES[*]}
EOF
}

main() {
  case "${1:-}" in
    --list)    shift; list "${1:-}" ;;
    -h|--help|"") usage ;;
    --*)       echo "set-wallpaper: unknown option '$1'" >&2; usage; exit 1 ;;
    *)         echo "set-wallpaper: not implemented yet" >&2; exit 1 ;;
  esac
}

main "$@"
```

- [ ] **Step 4: Make executable and run tests**

Run: `chmod +x bin/set-wallpaper && bats test/set-wallpaper.bats`
Expected: the two `--list` tests PASS.

- [ ] **Step 5: Commit**

```bash
git add bin/set-wallpaper test/set-wallpaper.bats
git commit -m "feat(wallpaper): set-wallpaper engine with --list"
```

### Task 1.3: `--current`, `set <path>`, `--restore` (with prev-state)

**Files:**
- Modify: `bin/set-wallpaper`
- Test: `test/set-wallpaper.bats`

- [ ] **Step 1: Add failing tests**

Append to `test/set-wallpaper.bats`:

```bash
@test "--current prints what osascript reports" {
  run "$SUT" --current
  [ "$status" -eq 0 ]
  [ "$output" = "$OSA_CURRENT" ]
}

@test "set <path> logs an osascript set call with that path" {
  run "$SUT" "$WALLPAPER_DIR/nord/snow-peak.jpg"
  [ "$status" -eq 0 ]
  grep -q "set picture of every desktop" "$OSA_LOG"
  grep -q "nord/snow-peak.jpg" "$OSA_LOG"
}

@test "set <path> saves the previous wallpaper for restore" {
  "$SUT" "$WALLPAPER_DIR/nord/snow-peak.jpg"
  [ -f "$XDG_STATE_HOME/dotfiles/wallpaper.prev" ]
  run cat "$XDG_STATE_HOME/dotfiles/wallpaper.prev"
  [ "$output" = "$OSA_CURRENT" ]
}

@test "set <missing> errors" {
  run "$SUT" "$WALLPAPER_DIR/nope.jpg"
  [ "$status" -ne 0 ]
}

@test "--restore re-sets the saved previous wallpaper" {
  "$SUT" "$WALLPAPER_DIR/nord/snow-peak.jpg"   # prev = original
  : > "$OSA_LOG"                                 # clear log
  run "$SUT" --restore
  [ "$status" -eq 0 ]
  grep -q "$(cat "$OSA_CURRENT")" "$OSA_LOG"
}
```

- [ ] **Step 2: Run to verify the new tests fail**

Run: `bats test/set-wallpaper.bats`
Expected: the 5 new tests FAIL ("not implemented yet"); the 2 `--list` tests still PASS.

- [ ] **Step 3: Implement set/current/restore**

In `bin/set-wallpaper`, add these functions above `usage()`:

```bash
current() { _get_picture; }

set_wall() {  # $1 = path
  local p="$1"
  [ -f "$p" ] || { echo "set-wallpaper: no such file: $p" >&2; exit 1; }
  mkdir -p "$STATE_DIR"
  _get_picture > "$PREV_FILE" 2>/dev/null || true
  _set_picture "$p"
}

restore() {
  [ -f "$PREV_FILE" ] || { echo "set-wallpaper: no previous wallpaper saved" >&2; exit 1; }
  _set_picture "$(cat "$PREV_FILE")"
}
```

Replace the `main()` `case` body with:

```bash
main() {
  case "${1:-}" in
    --current) current ;;
    --list)    shift; list "${1:-}" ;;
    --restore) restore ;;
    -h|--help|"") usage ;;
    --*)       echo "set-wallpaper: unknown option '$1'" >&2; usage; exit 1 ;;
    *)         set_wall "$1" ;;
  esac
}
```

- [ ] **Step 4: Run tests**

Run: `bats test/set-wallpaper.bats`
Expected: all 7 tests PASS.

- [ ] **Step 5: Commit**

```bash
git add bin/set-wallpaper test/set-wallpaper.bats
git commit -m "feat(wallpaper): set/current/restore with prev-state"
```

### Task 1.4: `--random [slug]`

**Files:**
- Modify: `bin/set-wallpaper`
- Test: `test/set-wallpaper.bats`

- [ ] **Step 1: Add failing test**

Append to `test/set-wallpaper.bats`:

```bash
@test "--random <slug> sets a file from that palette folder" {
  run "$SUT" --random nord
  [ "$status" -eq 0 ]
  grep -qE "nord/(snow-peak.jpg|fjord.png)" "$OSA_LOG"
  ! grep -q "macchiato" "$OSA_LOG"
}

@test "--random errors when the folder is empty" {
  mkdir -p "$WALLPAPER_DIR/latte"
  run "$SUT" --random latte
  [ "$status" -ne 0 ]
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `bats test/set-wallpaper.bats`
Expected: the 2 `--random` tests FAIL ("unknown option '--random'").

- [ ] **Step 3: Implement `random()`**

Add to `bin/set-wallpaper` (above `usage()`):

```bash
random() {  # $1 = optional slug
  local files=() f
  while IFS= read -r f; do [ -n "$f" ] && files+=("$f"); done < <(list "${1:-}")
  [ "${#files[@]}" -gt 0 ] || { echo "set-wallpaper: no wallpapers found" >&2; exit 1; }
  set_wall "${files[$((RANDOM % ${#files[@]}))]}"
}
```

Add the case branch in `main()` (after `--restore`):

```bash
    --random)  shift; random "${1:-}" ;;
```

- [ ] **Step 4: Run tests**

Run: `bats test/set-wallpaper.bats`
Expected: all 9 tests PASS.

- [ ] **Step 5: Commit**

```bash
git add bin/set-wallpaper test/set-wallpaper.bats
git commit -m "feat(wallpaper): --random palette-scoped selection"
```

### Task 1.5: Install wiring — symlink engine + create palette folders

**Files:**
- Modify: `install.sh`

- [ ] **Step 1: Add wiring after the palette-picker block**

In `install.sh`, find the block that ends with the `palette-picker` symlink
(around the `link "$DOTFILES/bin/palette-picker" ...` line). Immediately after
it, insert:

```bash
# Wallpaper + transparency engines.
chmod +x "$DOTFILES/bin/set-wallpaper" "$DOTFILES/bin/set-opacity"
link "$DOTFILES/bin/set-wallpaper" "$HOME/.local/bin/set-wallpaper"
link "$DOTFILES/bin/set-opacity"   "$HOME/.local/bin/set-opacity"

# Dedicated per-palette wallpaper folders (images live OUTSIDE the repo).
WALLPAPER_DIR="${WALLPAPER_DIR:-$HOME/Pictures/Wallpapers}"
for slug in latte frappe macchiato mocha tokyo-night gruvbox rose-pine nord; do
  mkdir -p "$WALLPAPER_DIR/$slug"
done
echo "✓ wallpaper folders ready under $WALLPAPER_DIR"
```

Note: `bin/set-opacity` is created in Phase 3; `chmod +x` on a not-yet-existing
file would fail. Until Phase 3 lands, either create an empty executable
placeholder OR add `set-opacity` to this block during Task 3.x. Chosen approach:
add `set-opacity` lines in Task 3.4 — for now include ONLY `set-wallpaper`:

```bash
chmod +x "$DOTFILES/bin/set-wallpaper"
link "$DOTFILES/bin/set-wallpaper" "$HOME/.local/bin/set-wallpaper"
WALLPAPER_DIR="${WALLPAPER_DIR:-$HOME/Pictures/Wallpapers}"
for slug in latte frappe macchiato mocha tokyo-night gruvbox rose-pine nord; do
  mkdir -p "$WALLPAPER_DIR/$slug"
done
echo "✓ wallpaper folders ready under $WALLPAPER_DIR"
```

- [ ] **Step 2: Run the installer (idempotent) and verify**

Run: `./install.sh && ls -d ~/Pictures/Wallpapers/*/ && command -v set-wallpaper`
Expected: 8 palette folders listed; `set-wallpaper` resolves to `~/.local/bin/set-wallpaper`.

- [ ] **Step 3: Commit**

```bash
git add install.sh
git commit -m "build(wallpaper): symlink set-wallpaper + create palette folders"
```

---

## Phase 2 — `wallpaper-picker` themed overlay (⌥W)

### Task 2.1: SwiftUI overlay source

**Files:**
- Create: `bin/wallpaper-picker.swift`

- [ ] **Step 1: Write the overlay**

Create `bin/wallpaper-picker.swift`:

```swift
import SwiftUI
import AppKit

// ---- shell helpers -------------------------------------------------------
@discardableResult
func sh(_ args: [String]) -> String {
  let p = Process()
  p.executableURL = URL(fileURLWithPath: "/usr/bin/env")
  p.arguments = args
  let pipe = Pipe(); p.standardOutput = pipe; p.standardError = Pipe()
  do { try p.run() } catch { return "" }
  let d = pipe.fileHandleForReading.readDataToEndOfFile()
  p.waitUntilExit()
  return String(data: d, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
}

func hexColor(_ hex: String, _ fallback: Color) -> Color {
  let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
  guard s.count == 6, let v = Int(s, radix: 16) else { return fallback }
  return Color(red: Double((v >> 16) & 0xff)/255.0,
               green: Double((v >> 8) & 0xff)/255.0,
               blue: Double(v & 0xff)/255.0)
}

// ---- model ---------------------------------------------------------------
struct Wall: Identifiable { let id = UUID(); let path: String; let palette: String
  var name: String { (path as NSString).lastPathComponent } }

final class Model: ObservableObject {
  @Published var items: [Wall] = []
  @Published var sel: Int = 0
  let original: String
  let bg: Color, selColor: Color, accent: Color
  private var work: DispatchWorkItem?

  init() {
    bg = hexColor(ProcessInfo.processInfo.environment["WP_BG"] ?? "24273a",
                  Color(red:0.14,green:0.15,blue:0.23))
    selColor = hexColor(ProcessInfo.processInfo.environment["WP_SEL"] ?? "363a4f",
                        Color(red:0.21,green:0.23,blue:0.31))
    accent = hexColor(ProcessInfo.processInfo.environment["WP_ACCENT"] ?? "c6a0f6",
                      Color.purple)
    original = sh(["set-wallpaper", "--current"])

    let cur = sh(["swap-palette", "--current"])
    let order = ["latte","frappe","macchiato","mocha","tokyo-night","gruvbox","rose-pine","nord"]
    let sorted = order.sorted { (cur == $0 ? 0:1, $0) < (cur == $1 ? 0:1, $1) }
    var all: [Wall] = []
    for slug in sorted {
      let out = sh(["set-wallpaper", "--list", slug])
      for line in out.split(separator: "\n") where !line.isEmpty {
        all.append(Wall(path: String(line), palette: slug))
      }
    }
    items = all
  }

  func move(_ d: Int) {
    guard !items.isEmpty else { return }
    sel = max(0, min(items.count - 1, sel + d))
    preview()
  }

  private func preview() {  // debounced live-apply
    work?.cancel()
    let path = items[sel].path
    let w = DispatchWorkItem { sh(["set-wallpaper", path]) }
    work = w
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: w)
  }

  func commit() { work?.cancel(); if !items.isEmpty { sh(["set-wallpaper", items[sel].path]) }; quit() }
  func cancel() { work?.cancel(); if !original.isEmpty { sh(["set-wallpaper", original]) }; quit() }
  private func quit() { NSApp.terminate(nil) }
}

// ---- view ----------------------------------------------------------------
struct Cell: View {
  let wall: Wall; let selected: Bool; let accent: Color
  var body: some View {
    let img = NSImage(contentsOfFile: wall.path) ?? NSImage()
    return VStack(spacing: 4) {
      Image(nsImage: img).resizable().aspectRatio(contentMode: .fill)
        .frame(width: 150, height: 90).clipped().cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8)
          .stroke(selected ? accent : .clear, lineWidth: 3))
      Text(wall.name).font(.system(size: 10)).lineLimit(1)
        .foregroundColor(.white.opacity(selected ? 1 : 0.6))
    }.frame(width: 158)
  }
}

struct ContentView: View {
  @ObservedObject var m: Model
  let cols = Array(repeating: GridItem(.fixed(158), spacing: 12), count: 4)
  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text("wallpaper").font(.system(size: 16, weight: .semibold))
        .foregroundColor(m.accent)
      if m.items.isEmpty {
        Text("No wallpapers yet — drop images into ~/Pictures/Wallpapers/<palette>/")
          .foregroundColor(.white.opacity(0.7)).padding(.vertical, 30)
      } else {
        ScrollView {
          LazyVGrid(columns: cols, spacing: 12) {
            ForEach(Array(m.items.enumerated()), id: \.element.id) { i, w in
              Cell(wall: w, selected: i == m.sel, accent: m.accent)
            }
          }
        }.frame(maxHeight: 460)
      }
      Text("← → ↑ ↓ browse · ⏎ keep · esc restore")
        .font(.system(size: 11)).foregroundColor(.white.opacity(0.5))
    }
    .padding(20)
    .frame(width: 720)
    .background(m.bg)
    .cornerRadius(14)
  }
}

// ---- app -----------------------------------------------------------------
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let model = Model()

let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 720, height: 560),
                    styleMask: [.borderless, .nonactivatingPanel],
                    backing: .buffered, defer: false)
panel.level = .floating
panel.isOpaque = false
panel.backgroundColor = .clear
panel.hasShadow = true
panel.contentView = NSHostingView(rootView: ContentView(m: model))
panel.center()
panel.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)

NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in
  switch e.keyCode {
  case 123: model.move(-1)            // ←
  case 124: model.move(1)             // →
  case 126: model.move(-4)            // ↑
  case 125: model.move(4)             // ↓
  case 36, 76: model.commit()         // return / enter
  case 53: model.cancel()             // esc
  default: break
  }
  return nil
}

app.run()
```

- [ ] **Step 2: Compile it**

Run: `swiftc -O bin/wallpaper-picker.swift -o /tmp/wp-test && echo OK`
Expected: `OK` (compiles clean). Do NOT launch interactively here.

- [ ] **Step 3: Commit**

```bash
git add bin/wallpaper-picker.swift
git commit -m "feat(wallpaper): themed SwiftUI thumbnail overlay source"
```

### Task 2.2: Bash launcher (themes from current palette)

**Files:**
- Create: `bin/wallpaper-picker`

- [ ] **Step 1: Write the launcher**

Create `bin/wallpaper-picker`:

```bash
#!/usr/bin/env bash
set -euo pipefail

# Themed launcher for the compiled wallpaper overlay. Mirrors palette-picker:
# the ⌥W launch env is minimal, so ensure the engine (~/.local/bin) and the
# Homebrew tools resolve, then pass the current palette's colors via env.
export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"
DOTFILES="${DOTFILES:-$HOME/dotfiles}"

slug="$(swap-palette --current 2>/dev/null || echo macchiato)"
if [ -f "$DOTFILES/palettes/$slug.sh" ]; then
  # shellcheck disable=SC1090
  . "$DOTFILES/palettes/$slug.sh"
fi
export WP_BG="${BASE#0xff}"
export WP_SEL="${SURFACE0#0xff}"
export WP_ACCENT="${MAUVE#0xff}"

exec wallpaper-picker-bin
```

- [ ] **Step 2: Lint the launcher**

Run: `chmod +x bin/wallpaper-picker && bash -n bin/wallpaper-picker && echo OK`
Expected: `OK` (no syntax errors).

- [ ] **Step 3: Commit**

```bash
git add bin/wallpaper-picker
git commit -m "feat(wallpaper): themed launcher for the overlay"
```

### Task 2.3: Install wiring — compile Swift + symlink launcher

**Files:**
- Modify: `install.sh`

- [ ] **Step 1: Add compile + symlink after the set-wallpaper block**

In `install.sh`, after the wallpaper-folder loop added in Task 1.5, insert:

```bash
# Wallpaper picker overlay — compile the SwiftUI source to a binary, then
# symlink the themed launcher (bound to ⌥W). Warn (don't fail) if no Swift.
if command -v swiftc >/dev/null 2>&1; then
  swiftc -O "$DOTFILES/bin/wallpaper-picker.swift" -o "$HOME/.local/bin/wallpaper-picker-bin" \
    && echo "✓ compiled wallpaper-picker-bin" \
    || echo "⚠ wallpaper-picker compile failed (picker disabled)"
else
  echo "⚠ swiftc not found — skipping wallpaper picker overlay"
fi
chmod +x "$DOTFILES/bin/wallpaper-picker"
link "$DOTFILES/bin/wallpaper-picker" "$HOME/.local/bin/wallpaper-picker"
```

- [ ] **Step 2: Run installer and verify the binary exists**

Run: `./install.sh && ls -l ~/.local/bin/wallpaper-picker-bin ~/.local/bin/wallpaper-picker`
Expected: both present; `wallpaper-picker` is a symlink, `wallpaper-picker-bin` is a compiled binary.

- [ ] **Step 3: Commit**

```bash
git add install.sh
git commit -m "build(wallpaper): compile overlay + symlink launcher"
```

### Task 2.4: AeroSpace bind ⌥W

**Files:**
- Modify: `aerospace/aerospace.toml`
- Modify: `docs/keymap.md`

- [ ] **Step 1: Add the bind next to the palette-picker bind**

In `aerospace/aerospace.toml`, directly below the existing
`alt-t = 'exec-and-forget /Users/dillards/.local/bin/palette-picker'` line, add:

```toml
# Wallpaper picker overlay — themed SwiftUI thumbnail grid with live desktop
# preview. Pick + enter keeps it, esc restores. See bin/wallpaper-picker.
alt-w = 'exec-and-forget /Users/dillards/.local/bin/wallpaper-picker'
```

- [ ] **Step 2: Validate the config and reload**

Run: `aerospace reload-config && echo OK`
Expected: `OK` with no parse error.

- [ ] **Step 3: Document the keybind**

Add a row to `docs/keymap.md` near the `⌥T` palette entry:

```markdown
| `⌥W` | Wallpaper picker overlay (thumbnail grid, live preview) |
```

(Match the existing table's exact column format in that file.)

- [ ] **Step 4: Manual smoke test (interactive — performed by the user)**

Press `⌥W`. Expected: a themed borderless grid appears; arrow keys move the
highlight and the desktop updates live; `⏎` keeps the highlighted wallpaper;
`esc` restores the original. If the folders are empty, the "drop images" hint
shows instead.

- [ ] **Step 5: Commit**

```bash
git add aerospace/aerospace.toml docs/keymap.md
git commit -m "feat(wallpaper): bind alt-w to the picker overlay"
```

---

## Phase 3 — `set-opacity` engine + nudge keys (⌥[ / ⌥])

### Task 3.1: `--current` + clamp

**Files:**
- Create: `bin/set-opacity`
- Test: `test/set-opacity.bats`

- [ ] **Step 1: Write failing tests**

Create `test/set-opacity.bats`:

```bash
#!/usr/bin/env bats

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  SUT="$REPO/bin/set-opacity"
  export DOTFILES="$BATS_TEST_TMPDIR/df"
  mkdir -p "$DOTFILES/ghostty"
  cat > "$DOTFILES/ghostty/config" <<'EOF'
theme = "Nord"
font-size = 15
background-opacity = 0.70
background-blur-radius = 5
EOF
}

@test "--current reads background-opacity from the config" {
  run "$SUT" --current
  [ "$status" -eq 0 ]
  [ "$output" = "0.70" ]
}

@test "set clamps above 1.00 to 1.00" {
  run "$SUT" 1.5
  [ "$status" -eq 0 ]
  grep -q "^background-opacity = 1.00$" "$DOTFILES/ghostty/config"
}

@test "set clamps below the floor (0.30)" {
  run "$SUT" 0.05
  [ "$status" -eq 0 ]
  grep -q "^background-opacity = 0.30$" "$DOTFILES/ghostty/config"
}

@test "set rewrites only the opacity line" {
  "$SUT" 0.85
  grep -q "^background-opacity = 0.85$" "$DOTFILES/ghostty/config"
  grep -q '^theme = "Nord"$' "$DOTFILES/ghostty/config"
  grep -q "^background-blur-radius = 5$" "$DOTFILES/ghostty/config"
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `bats test/set-opacity.bats`
Expected: FAIL — `bin/set-opacity` not found.

- [ ] **Step 3: Create the engine**

Create `bin/set-opacity`:

```bash
#!/usr/bin/env bash
set -euo pipefail

DOTFILES="${DOTFILES:-$HOME/dotfiles}"
CONFIG="$DOTFILES/ghostty/config"
FLOOR="0.30"
STEP_DEFAULT="0.05"

current() {
  awk -F'=' '/^background-opacity[[:space:]]*=/{gsub(/[[:space:]]/,"",$2); print $2; exit}' "$CONFIG"
}

clamp() {  # $1 -> [FLOOR,1.00], 2 decimals
  awk -v v="$1" -v lo="$FLOOR" 'BEGIN{ if(v<lo)v=lo; if(v>1)v=1; printf "%.2f", v }'
}

reload_ghostty() {
  # ONLY SIGUSR2 — any other signal crashes Ghostty (mirrors swap-palette).
  if pgrep -x ghostty >/dev/null 2>&1; then
    kill -s USR2 $(pgrep -x ghostty) 2>/dev/null || true
  fi
}

apply() {  # $1 value
  local v; v="$(clamp "$1")"
  sed -i '' "s|^background-opacity[[:space:]]*=.*|background-opacity = $v|" "$CONFIG"
  reload_ghostty
  echo "$v"
}

usage() {
  cat >&2 <<EOF
usage: set-opacity <0..1>      set Ghostty background-opacity
       set-opacity --up [s]    increase by step (default $STEP_DEFAULT)
       set-opacity --down [s]  decrease by step
       set-opacity --current   print current opacity
EOF
}

main() {
  case "${1:-}" in
    --current) current ;;
    -h|--help|"") usage ;;
    --*)       echo "set-opacity: unknown option '$1'" >&2; usage; exit 1 ;;
    *)         apply "$1" ;;
  esac
}

main "$@"
```

- [ ] **Step 4: Make executable and run tests**

Run: `chmod +x bin/set-opacity && bats test/set-opacity.bats`
Expected: all 4 tests PASS.

- [ ] **Step 5: Commit**

```bash
git add bin/set-opacity test/set-opacity.bats
git commit -m "feat(opacity): set-opacity engine with clamp + --current"
```

### Task 3.2: `--up` / `--down` nudge

**Files:**
- Modify: `bin/set-opacity`
- Test: `test/set-opacity.bats`

- [ ] **Step 1: Add failing tests**

Append to `test/set-opacity.bats`:

```bash
@test "--up adds the default step" {
  run "$SUT" --up
  [ "$status" -eq 0 ]
  grep -q "^background-opacity = 0.75$" "$DOTFILES/ghostty/config"
}

@test "--down subtracts the default step" {
  run "$SUT" --down
  [ "$status" -eq 0 ]
  grep -q "^background-opacity = 0.65$" "$DOTFILES/ghostty/config"
}

@test "--up respects a custom step" {
  run "$SUT" --up 0.10
  [ "$status" -eq 0 ]
  grep -q "^background-opacity = 0.80$" "$DOTFILES/ghostty/config"
}

@test "--down never goes below the floor" {
  "$SUT" 0.32
  "$SUT" --down
  grep -q "^background-opacity = 0.30$" "$DOTFILES/ghostty/config"
}
```

- [ ] **Step 2: Run to verify failure**

Run: `bats test/set-opacity.bats`
Expected: the 4 new tests FAIL ("unknown option '--up'").

- [ ] **Step 3: Implement `step()`**

Add to `bin/set-opacity` (above `usage()`):

```bash
step() {  # $1 = direction (+1/-1), $2 = step size
  local cur new
  cur="$(current)"
  new="$(awk -v c="$cur" -v d="$1" -v s="${2:-$STEP_DEFAULT}" 'BEGIN{printf "%.2f", c + d*s}')"
  apply "$new"
}
```

Add case branches in `main()` (after `--current`):

```bash
    --up)      shift; step 1 "${1:-$STEP_DEFAULT}" ;;
    --down)    shift; step -1 "${1:-$STEP_DEFAULT}" ;;
```

- [ ] **Step 4: Run tests**

Run: `bats test/set-opacity.bats`
Expected: all 8 tests PASS.

- [ ] **Step 5: Commit**

```bash
git add bin/set-opacity test/set-opacity.bats
git commit -m "feat(opacity): --up/--down live nudge with floor"
```

### Task 3.3: AeroSpace binds ⌥[ / ⌥]

**Files:**
- Modify: `aerospace/aerospace.toml`
- Modify: `docs/keymap.md`

- [ ] **Step 1: Add the binds below the alt-w bind**

In `aerospace/aerospace.toml`, below the `alt-w` line, add:

```toml
# Terminal transparency — live nudge Ghostty opacity ±0.05 and reload.
alt-leftSquareBracket  = 'exec-and-forget /Users/dillards/.local/bin/set-opacity --down'
alt-rightSquareBracket = 'exec-and-forget /Users/dillards/.local/bin/set-opacity --up'
```

- [ ] **Step 2: Validate config**

Run: `aerospace reload-config && echo OK`
Expected: `OK`. If a key token is rejected, the error names it — correct the
token (AeroSpace key names) and re-run.

- [ ] **Step 3: Document the keybinds**

Add to `docs/keymap.md`:

```markdown
| `⌥[` | Terminal more opaque … `⌥]` more transparent (Ghostty) |
```

(Split into two rows if that file lists one bind per row.)

- [ ] **Step 4: Manual smoke test (user)**

Open Ghostty. Press `⌥]` a few times — the terminal grows more transparent
live; `⌥[` reverses it; it floors at 0.30. Confirm `ghostty/config`'s
`background-opacity` line updated.

- [ ] **Step 5: Commit**

```bash
git add aerospace/aerospace.toml docs/keymap.md
git commit -m "feat(opacity): bind alt-[ / alt-] to live opacity nudge"
```

### Task 3.4: Add set-opacity to the installer

**Files:**
- Modify: `install.sh`

- [ ] **Step 1: Add the symlink in the wallpaper engine block**

In the Task 1.5 block, extend it to also wire `set-opacity`:

```bash
chmod +x "$DOTFILES/bin/set-opacity"
link "$DOTFILES/bin/set-opacity" "$HOME/.local/bin/set-opacity"
```

- [ ] **Step 2: Run installer and verify**

Run: `./install.sh && command -v set-opacity`
Expected: resolves to `~/.local/bin/set-opacity`.

- [ ] **Step 3: Commit**

```bash
git add install.sh
git commit -m "build(opacity): symlink set-opacity"
```

---

## Phase 4 — Integration: tag-look + skill + docs

### Task 4.1: Extend `tag-look` to snapshot the wallpaper

**Files:**
- Modify: `.claude/skills/tag-look/SKILL.md`

- [ ] **Step 1: Add wallpaper to the look snapshot**

In `.claude/skills/tag-look/SKILL.md`, in the CHANGELOG bullet-list step
(currently "theme, font, opacity, prompt style"), add wallpaper:

```markdown
   - bullet list of notable settings (theme, font, opacity, prompt style,
     wallpaper). Capture the wallpaper with:
     `set-wallpaper --current` (record basename + palette folder).
```

- [ ] **Step 2: Verify the skill still reads cleanly**

Run: `sed -n '1,40p' .claude/skills/tag-look/SKILL.md`
Expected: the wallpaper line is present and the numbered steps stay in order.

- [ ] **Step 3: Commit**

```bash
git add .claude/skills/tag-look/SKILL.md
git commit -m "docs(tag-look): snapshot wallpaper in a saved look"
```

### Task 4.2: `set-wallpaper` skill

**Files:**
- Create: `.claude/skills/set-wallpaper/SKILL.md`

- [ ] **Step 1: Write the skill**

Create `.claude/skills/set-wallpaper/SKILL.md`:

```markdown
---
name: set-wallpaper
description: Use when the user wants to change the desktop wallpaper, organize wallpapers by palette, or adjust terminal transparency. Wraps the set-wallpaper / set-opacity engines and the ⌥W picker overlay.
---

# Wallpaper + transparency

Wallpapers live OUTSIDE the repo under `~/Pictures/Wallpapers/<palette>/`
(one folder per palette slug: `latte frappe macchiato mocha tokyo-night
gruvbox rose-pine nord`). The repo owns the tooling, not the images.

## Change the wallpaper

- Interactive: press `⌥W` for the themed thumbnail overlay (live preview;
  enter keeps, esc restores). See `bin/wallpaper-picker`.
- Scripted:
  - `set-wallpaper <path>` — set a specific image
  - `set-wallpaper --random <palette>` — random from one palette
  - `set-wallpaper --list [palette]` — list available wallpapers
  - `set-wallpaper --restore` — revert to the previous wallpaper

## Add wallpapers to a palette

Drop image files (`.jpg/.jpeg/.png/.heic`) into the matching palette folder,
e.g. snowy/arctic shots → `~/Pictures/Wallpapers/nord/`. They appear in the
`⌥W` overlay immediately — no rebuild needed.

## Terminal transparency

- `⌥[` more opaque, `⌥]` more transparent (live, floors at 0.30).
- Scripted: `set-opacity 0.80`, `set-opacity --up`, `set-opacity --down`,
  `set-opacity --current`. Edits `ghostty/config` and reloads via SIGUSR2.

## Coupling (opt-in, default OFF)

`swap-palette` does not change the wallpaper by default. To also set a
palette's wallpaper on swap, the opt-in hook is `PALETTE_SET_WALLPAPER=1`
(documented in the wallpaper spec) — left off so the user picks by feel.

If the user is happy with a wallpaper + opacity combo, suggest the
`tag-look` skill to snapshot it.
```

- [ ] **Step 2: Verify frontmatter parses (no tabs, valid YAML)**

Run: `head -4 .claude/skills/set-wallpaper/SKILL.md`
Expected: `---`, `name:`, `description:`, `---` lines present.

- [ ] **Step 3: Commit**

```bash
git add .claude/skills/set-wallpaper/SKILL.md
git commit -m "docs(wallpaper): add set-wallpaper skill"
```

### Task 4.3: CHEATSHEET + README

**Files:**
- Modify: `CHEATSHEET.md`
- Modify: `README.md`

- [ ] **Step 1: Add the shortcuts to CHEATSHEET.md**

Add (match the file's existing format/section for keybinds):

```markdown
- `⌥W` — wallpaper picker overlay (thumbnail grid, live preview)
- `⌥[` / `⌥]` — terminal more opaque / more transparent (live)
```

- [ ] **Step 2: Add a short README section**

In `README.md`, add under the personalization/features area:

```markdown
### Wallpapers & transparency

- `⌥W` opens a themed thumbnail picker; images live in
  `~/Pictures/Wallpapers/<palette>/`.
- `⌥[` / `⌥]` nudge Ghostty's transparency live.
- Engines: `set-wallpaper`, `set-opacity` (see the `set-wallpaper` skill).
```

- [ ] **Step 3: Verify and commit**

Run: `grep -n "⌥W" CHEATSHEET.md README.md`
Expected: matches in both files.

```bash
git add CHEATSHEET.md README.md
git commit -m "docs(wallpaper): document wallpaper picker + transparency keys"
```

### Task 4.4: Full test-suite green

**Files:** none (verification)

- [ ] **Step 1: Run the whole suite**

Run: `bats test/`
Expected: `swap-palette.bats`, `set-wallpaper.bats`, `set-opacity.bats` all PASS, 0 failures.

- [ ] **Step 2: Re-run the installer idempotently**

Run: `./install.sh && echo OK`
Expected: `OK`, no errors, "already linked" lines for existing symlinks.

---

## Phase 5 — Migrate + curate images (consent-gated)

### Task 5.1: Inventory existing wallpapers

**Files:** none (investigation)

- [ ] **Step 1: List candidate images the user already has**

Run:
```bash
find "$HOME/Desktop" "$HOME/Pictures" -maxdepth 2 -type f \
  \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.heic' \) \
  2>/dev/null | grep -viE 'Photos Library|Screenshots' | head -50
```
Expected: the scattered wallpapers (e.g. the moon/mountain/snow images, the
current Desktop jpg). Record the list.

### Task 5.2: Copy into palette folders with clean names (user-approved mapping)

**Files:** none (operates on `~/Pictures/Wallpapers`, not the repo)

- [ ] **Step 1: Propose a mapping and get explicit approval**

Present a proposed `source → palette/clean-name.ext` mapping (e.g. snowy peaks
→ `nord/snow-peak.jpg`; purple moon mist → `tokyo-night/moon-mist.jpg`). Wait
for the user to confirm/adjust. Do NOT proceed without approval.

- [ ] **Step 2: Copy (never move/delete) per the approved mapping**

For each approved pair:
```bash
cp "<source>" "$HOME/Pictures/Wallpapers/<palette>/<clean-name>.<ext>"
```
Originals stay in place.

- [ ] **Step 3: Verify the picker sees them**

Run: `set-wallpaper --list`
Expected: the copied wallpapers appear under their palette folders.

### Task 5.3: Curate a per-palette starter set (consent before any download)

**Files:** none

- [ ] **Step 1: Ask before fetching anything external**

Propose sources for per-palette wallpapers (e.g. known palette wallpaper
collections). Confirm the source + license with the user BEFORE downloading.
If declined, stop here — the tool is fully usable with migrated images only.

- [ ] **Step 2: Download into the matching palette folders (if approved)**

Place fetched images under `~/Pictures/Wallpapers/<palette>/` with clean names.
Re-run `set-wallpaper --list` to confirm.

---

## Final verification (before merge to main)

- [ ] `bats test/` — all suites green.
- [ ] `./install.sh` idempotent, compiles `wallpaper-picker-bin`, creates folders.
- [ ] `⌥W` overlay: opens, live-previews, enter keeps, esc restores (user smoke test).
- [ ] `⌥[` / `⌥]` nudge Ghostty opacity live, floor at 0.30 (user smoke test).
- [ ] `aerospace reload-config` clean (binds valid).
- [ ] No images committed (`git status` shows none; `.gitignore` guard holds).
- [ ] Then: merge `feat/wallpaper-picker` → `main`.

---

## Self-review

**Spec coverage:** folder (1.5), engine set/list/random/restore (1.2–1.4),
Swift overlay + live preview + theming (2.1–2.2), install compile (2.3), ⌥W
(2.4), set-opacity + nudge keys (3.1–3.3), install wiring (1.5, 3.4), tag-look
(4.1), skill (4.2), keymap/CHEATSHEET/README (2.4, 3.3, 4.3), gitignore guard
(1.1), migrate + curate (5.1–5.3), opt-in coupling documented (4.2). osascript
per-space risk + bracket-token risk handled via smoke tests + `reload-config`.
The opt-in coupling **code hook** in `swap-palette` is documented but not
implemented (spec §4.9 calls it "wired minimally; promoted later") — left as a
doc-only opt-in for this plan; promote in a follow-up if the user wants it.

**Placeholder scan:** all code steps contain complete, runnable content; no
TBD/TODO. Migration mapping is intentionally user-approved at execution time
(not a placeholder — it operates on the user's personal files and needs consent).

**Type/name consistency:** engine subcommands (`--current/--list/--random/
--restore/--up/--down`), env vars (`WP_BG/WP_SEL/WP_ACCENT`, `WALLPAPER_DIR`,
`OSASCRIPT`), binary name `wallpaper-picker-bin` + launcher `wallpaper-picker`,
and the `set-wallpaper`/`set-opacity` names are used consistently across the
Swift, launcher, install, and tests.
```
