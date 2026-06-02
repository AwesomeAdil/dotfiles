# Palette picker overlay — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Press `alt-t` → a floating Ghostty `fzf` overlay lists the Catppuccin variants → arrowing recolors Ghostty live → `enter` swaps the whole desktop (ghostty, sketchybar, starship, cava, borders), `esc` cancels.

**Architecture:** Extract the existing Claude-only `swap-palette` skill logic into a standalone, deterministic shell engine (`bin/swap-palette`) driven by per-variant data files (`palettes/catppuccin-*.sh`). A thin launcher (`bin/palette-picker`) wraps `fzf` for the overlay + live preview. AeroSpace binds `alt-t` and floats the picker window. The skill is rewritten to delegate to the engine.

**Tech Stack:** bash (3.2-compatible — macOS system bash), `fzf`, Ghostty (`SIGUSR2` reload), AeroSpace, sketchybar, JankyBorders, cava. Tests: `bats-core`.

**Spec:** `docs/superpowers/specs/2026-06-02-palette-picker-overlay-design.md`

---

## File structure

| File | Responsibility |
|------|----------------|
| `palettes/catppuccin-{latte,frappe,macchiato,mocha}.sh` | Per-variant data: 26 named colors (`NAME=0xff…`) + scalars (`GHOSTTY_THEME`, `STARSHIP_PALETTE`, `VARIANT_LABEL`, `CAVA_GRADIENT`, `BORDER_ACCENT`). The single source of truth. |
| `bin/swap-palette` | The engine. Subcommands: `<variant>` (full swap), `--ghostty-only <variant>`, `--list`, `--current`. Pure helpers + per-tool apply functions + gated reloads. |
| `bin/palette-picker` | The fzf overlay launcher: live preview on highlight, full commit on enter, restore on esc. |
| `test/swap-palette.bats` | Tests: data integrity, pure helpers, full-swap parity, ghostty-only isolation, reload gating. |
| `install.sh` | +2 symlinks (`bin/*` → `~/.local/bin/`). |
| `bootstrap.sh` | +`bats-core` dev dependency. |
| `aerospace/aerospace.toml` | `alt-t` binding + `[[on-window-detected]]` float rule. |
| `.claude/skills/swap-palette/SKILL.md` | Rewritten to delegate to `bin/swap-palette`. |
| `.claude/skills/swap-palette/references/catppuccin-*.md` | Hex tables deleted (data moved to `palettes/`). |
| `docs/keymap.md`, `CHEATSHEET.md` | Document `alt-t`. |

**Engine conventions (apply to all `bin/swap-palette` code):**
- `#!/usr/bin/env bash` + `set -euo pipefail`.
- **bash 3.2 only.** No `${x,,}` (use `tr`), no `declare -A`, no `mapfile`. Indirect `${!name}` and indexed arrays are fine.
- `DOTFILES="${DOTFILES:-$HOME/dotfiles}"` (matches `install.sh`). Tests override it.
- `PALETTE_RELOAD="${PALETTE_RELOAD:-1}"`. Tests set `0` to skip all reloads/signals.
- macOS BSD `sed -i ''` (in-place, empty backup arg).
- Bottom guard so the file is `source`-able by bats without running `main`:
  `[ "${BASH_SOURCE[0]}" = "${0}" ] && main "$@"`

---

### Task 1: Palette data files + test harness

**Files:**
- Create: `palettes/catppuccin-macchiato.sh`, `palettes/catppuccin-mocha.sh`, `palettes/catppuccin-frappe.sh`, `palettes/catppuccin-latte.sh`
- Create: `test/swap-palette.bats`
- Modify: `bootstrap.sh` (add `bats-core`)

- [ ] **Step 1: Install the test runner**

Run: `brew install bats-core`
Expected: bats installed; `bats --version` prints e.g. `Bats 1.x`.

- [ ] **Step 2: Add bats-core to bootstrap.sh**

In `bootstrap.sh`, under the `# Core packages` block (after the `brew install starship` line at line 20), add:

```bash
brew install bats-core   # shell test runner (dotfiles test suite)
```

- [ ] **Step 3: Create `palettes/catppuccin-macchiato.sh`**

```bash
# Catppuccin Macchiato — palette data (single source of truth).
# Named colors are 0xff (sketchybar/borders format); the engine derives
# #rrggbb for starship/cava and 0xcc<base> for the bar background.

GHOSTTY_THEME="Catppuccin Macchiato"
STARSHIP_PALETTE="catppuccin_macchiato"
VARIANT_LABEL="Macchiato"

ROSEWATER=0xfff4dbd6
FLAMINGO=0xfff0c6c6
PINK=0xfff5bde6
MAUVE=0xffc6a0f6
RED=0xffed8796
MAROON=0xffee99a0
PEACH=0xfff5a97f
YELLOW=0xffeed49f
GREEN=0xffa6da95
TEAL=0xff8bd5ca
SKY=0xff91d7e3
SAPPHIRE=0xff7dc4e4
BLUE=0xff8aadf4
LAVENDER=0xffb7bdf8
TEXT=0xffcad3f5
SUBTEXT1=0xffb8c0e0
SUBTEXT0=0xffa5adcb
OVERLAY2=0xff939ab7
OVERLAY1=0xff8087a2
OVERLAY0=0xff6e738d
SURFACE2=0xff5b6078
SURFACE1=0xff494d64
SURFACE0=0xff363a4f
BASE=0xff24273a
MANTLE=0xff1e2030
CRUST=0xff181926

# cava gradient: 6 named colors, low band → high band (purple-heavy on dark).
CAVA_GRADIENT=(BLUE LAVENDER MAUVE MAUVE PINK MAUVE)
# borders focused-window accent (named color).
BORDER_ACCENT=MAUVE
```

- [ ] **Step 4: Create `palettes/catppuccin-mocha.sh`**

```bash
# Catppuccin Mocha — palette data (single source of truth).
GHOSTTY_THEME="Catppuccin Mocha"
STARSHIP_PALETTE="catppuccin_mocha"
VARIANT_LABEL="Mocha"

ROSEWATER=0xfff5e0dc
FLAMINGO=0xfff2cdcd
PINK=0xfff5c2e7
MAUVE=0xffcba6f7
RED=0xfff38ba8
MAROON=0xffeba0ac
PEACH=0xfffab387
YELLOW=0xfff9e2af
GREEN=0xffa6e3a1
TEAL=0xff94e2d5
SKY=0xff89dceb
SAPPHIRE=0xff74c7ec
BLUE=0xff89b4fa
LAVENDER=0xffb4befe
TEXT=0xffcdd6f4
SUBTEXT1=0xffbac2de
SUBTEXT0=0xffa6adc8
OVERLAY2=0xff9399b2
OVERLAY1=0xff7f849c
OVERLAY0=0xff6c7086
SURFACE2=0xff585b70
SURFACE1=0xff45475a
SURFACE0=0xff313244
BASE=0xff1e1e2e
MANTLE=0xff181825
CRUST=0xff11111b

CAVA_GRADIENT=(BLUE LAVENDER MAUVE MAUVE PINK MAUVE)
BORDER_ACCENT=MAUVE
```

- [ ] **Step 5: Create `palettes/catppuccin-frappe.sh` and `palettes/catppuccin-latte.sh`**

These migrate the two remaining reference tables (which still exist at this point — they are deleted in Task 8). For **each** of `frappe` and `latte`:

1. Open `.claude/skills/swap-palette/references/catppuccin-<variant>.md`.
2. Copy the 26 lines from its `## sketchybar/colors.sh` block, **removing the `export ` prefix** (keep `NAME=0xff…`). Do **not** copy `BAR_COLOR`, `BAR_BORDER_COLOR`, or the semantic aliases — the engine derives/preserves those.
3. Add the scalar header per this table:

   | file | `GHOSTTY_THEME` | `STARSHIP_PALETTE` | `VARIANT_LABEL` |
   |---|---|---|---|
   | `catppuccin-frappe.sh` | `Catppuccin Frappe` | `catppuccin_frappe` | `Frappé` |
   | `catppuccin-latte.sh`  | `Catppuccin Latte`  | `catppuccin_latte`  | `Latte` |

   ⚠️ Verify the exact Ghostty theme name with `ghostty +list-themes | grep -i frappe` (Ghostty spells it `Catppuccin Frappe`, no accent). Use whatever that command prints.
4. Add `BORDER_ACCENT=MAUVE`.
5. Add `CAVA_GRADIENT`:
   - `frappe` (dark): `CAVA_GRADIENT=(BLUE LAVENDER MAUVE MAUVE PINK MAUVE)`
   - `latte` (light): mirror the existing latte reference's `## cava/config` block — map each of its 6 `gradient_color_N` hex values to the matching named color from the same reference's colors block, and list those names in order. (Latte uses muted teal/sapphire/mauve so bars stay visible on the light background.)

- [ ] **Step 6: Write the failing data-integrity test**

Create `test/swap-palette.bats`:

```bash
#!/usr/bin/env bats

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  SUT="$REPO/bin/swap-palette"
}

@test "all four palette data files exist and define the key vars" {
  for v in latte frappe macchiato mocha; do
    f="$REPO/palettes/catppuccin-$v.sh"
    [ -f "$f" ]
    ( . "$f"
      [ -n "$GHOSTTY_THEME" ]
      [ -n "$STARSHIP_PALETTE" ]
      [ -n "$VARIANT_LABEL" ]
      [ -n "$MAUVE" ]
      [ -n "$BASE" ]
      [ "${#CAVA_GRADIENT[@]}" -eq 6 ]
      [ -n "$BORDER_ACCENT" ] )
  done
}

@test "macchiato and mocha carry known-good accent values" {
  ( . "$REPO/palettes/catppuccin-macchiato.sh"; [ "$MAUVE" = "0xffc6a0f6" ] && [ "$BASE" = "0xff24273a" ] )
  ( . "$REPO/palettes/catppuccin-mocha.sh";     [ "$MAUVE" = "0xffcba6f7" ] && [ "$BASE" = "0xff1e1e2e" ] )
}
```

- [ ] **Step 7: Run the test**

Run: `bats test/swap-palette.bats -f "palette data"`
Expected: both data tests PASS (files were created in steps 3–5).

- [ ] **Step 8: Commit**

```bash
git add palettes/ test/swap-palette.bats bootstrap.sh
git commit -m "feat(palette): per-variant data files + test harness"
```

---

### Task 2: Engine skeleton + pure helpers (`--list`, `--current`, color math)

**Files:**
- Create: `bin/swap-palette`
- Test: `test/swap-palette.bats`

- [ ] **Step 1: Write the failing tests**

Append to `test/swap-palette.bats`:

```bash
@test "--list emits the four variants light→dark" {
  run "$SUT" --list
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "latte" ]
  [ "${lines[1]}" = "frappe" ]
  [ "${lines[2]}" = "macchiato" ]
  [ "${lines[3]}" = "mocha" ]
}

@test "--current reads the variant from ghostty config line 1" {
  export DOTFILES="$BATS_TEST_TMPDIR/df"
  mkdir -p "$DOTFILES/ghostty" "$DOTFILES/palettes"
  cp "$REPO"/palettes/catppuccin-*.sh "$DOTFILES/palettes/"
  printf 'theme = "Catppuccin Mocha"\n' > "$DOTFILES/ghostty/config"
  run "$SUT" --current
  [ "$status" -eq 0 ]
  [ "$output" = "mocha" ]
}

@test "rgb helper strips 0xff to #rrggbb" {
  ( . "$SUT" >/dev/null 2>&1 || true; MAUVE=0xffc6a0f6; [ "$(rgb MAUVE)" = "#c6a0f6" ] )
}
```

- [ ] **Step 2: Run to verify failure**

Run: `bats test/swap-palette.bats -f "--list|--current|rgb"`
Expected: FAIL — `bin/swap-palette` does not exist.

- [ ] **Step 3: Create `bin/swap-palette` with helpers + skeleton**

```bash
#!/usr/bin/env bash
set -euo pipefail

DOTFILES="${DOTFILES:-$HOME/dotfiles}"
PALETTE_RELOAD="${PALETTE_RELOAD:-1}"

# Canonical color order (matches sketchybar/colors.sh and the starship block).
COLOR_NAMES=(ROSEWATER FLAMINGO PINK MAUVE RED MAROON PEACH YELLOW GREEN TEAL \
             SKY SAPPHIRE BLUE LAVENDER TEXT SUBTEXT1 SUBTEXT0 OVERLAY2 OVERLAY1 \
             OVERLAY0 SURFACE2 SURFACE1 SURFACE0 BASE MANTLE CRUST)

# --- pure helpers ---------------------------------------------------------
lc()  { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }   # bash 3.2: no ${x,,}
rgb() { local v="${!1}"; printf '#%s' "${v#0xff}"; }       # NAME -> #rrggbb

list_variants() {
  local v
  for v in latte frappe macchiato mocha; do
    [ -f "$DOTFILES/palettes/catppuccin-$v.sh" ] && echo "$v"
  done
}

current_variant() {
  local line theme v
  line="$(sed -n '1p' "$DOTFILES/ghostty/config")"
  theme="${line#theme = \"}"; theme="${theme%\"}"
  for v in latte frappe macchiato mocha; do
    ( . "$DOTFILES/palettes/catppuccin-$v.sh"
      [ "$GHOSTTY_THEME" = "$theme" ] && echo "$v" ) || true
  done
}

load_variant() {
  local v="$1" f="$DOTFILES/palettes/catppuccin-$1.sh"
  [ -f "$f" ] || { echo "swap-palette: unknown palette '$v'" >&2; exit 1; }
  # shellcheck disable=SC1090
  . "$f"
}

usage() {
  cat >&2 <<'EOF'
usage: swap-palette <variant>          swap the whole desktop
       swap-palette --ghostty-only <v> rewrite ghostty theme + reload (preview)
       swap-palette --list             list available variants
       swap-palette --current          print the current variant
variants: latte frappe macchiato mocha
EOF
}

main() {
  case "${1:-}" in
    --list)         list_variants ;;
    --current)      current_variant ;;
    --ghostty-only) shift; ghostty_only "${1:-}" ;;
    -h|--help|"")   usage ;;
    *)              full_swap "$1" ;;
  esac
}

# (apply_* / reload_* / full_swap / ghostty_only added in Tasks 3–4)
full_swap()    { :; }   # placeholder, replaced in Task 3
ghostty_only() { :; }   # placeholder, replaced in Task 4

[ "${BASH_SOURCE[0]}" = "${0}" ] && main "$@"
```

Then make it executable: `chmod +x bin/swap-palette`

> Note: the `rgb` test sources the script; the bottom guard prevents `main` from running on `source`. The `full_swap`/`ghostty_only` placeholders are replaced (not appended) in Tasks 3–4.

- [ ] **Step 4: Run to verify pass**

Run: `bats test/swap-palette.bats -f "--list|--current|rgb"`
Expected: all three PASS.

- [ ] **Step 5: Commit**

```bash
git add bin/swap-palette test/swap-palette.bats
git commit -m "feat(palette): swap-palette engine skeleton + --list/--current"
```

---

### Task 3: Full-swap apply functions + parity test

**Files:**
- Modify: `bin/swap-palette` (replace the `full_swap` placeholder; add `apply_*`)
- Test: `test/swap-palette.bats`

- [ ] **Step 1: Write the failing parity test**

Append to `test/swap-palette.bats`:

```bash
# Copy the themeable configs into a throwaway DOTFILES and never reload.
make_fixture() {
  export DOTFILES="$BATS_TEST_TMPDIR/df"
  export PALETTE_RELOAD=0
  mkdir -p "$DOTFILES"/{ghostty,sketchybar,starship,cava,borders,palettes}
  cp "$REPO/ghostty/config"          "$DOTFILES/ghostty/config"
  cp "$REPO/sketchybar/colors.sh"    "$DOTFILES/sketchybar/colors.sh"
  cp "$REPO/sketchybar/sketchybarrc" "$DOTFILES/sketchybar/sketchybarrc"
  cp "$REPO/starship/starship.toml"  "$DOTFILES/starship/starship.toml"
  cp "$REPO/cava/config"             "$DOTFILES/cava/config"
  cp "$REPO/borders/bordersrc"       "$DOTFILES/borders/bordersrc"
  cp "$REPO"/palettes/catppuccin-*.sh "$DOTFILES/palettes/"
}

@test "full swap to mocha rewrites all six targets with known-good values" {
  make_fixture
  run "$SUT" mocha
  [ "$status" -eq 0 ]

  # ghostty
  [ "$(sed -n '1p' "$DOTFILES/ghostty/config")" = 'theme = "Catppuccin Mocha"' ]
  # sketchybar colors + derived bar bg
  grep -qx 'export MAUVE=0xffcba6f7'   "$DOTFILES/sketchybar/colors.sh"
  grep -qx 'export BASE=0xff1e1e2e'    "$DOTFILES/sketchybar/colors.sh"
  grep -q  '^export BAR_COLOR=0xcc1e1e2e' "$DOTFILES/sketchybar/colors.sh"
  # semantic aliases must be preserved untouched
  grep -qx 'export ITEM_BG_COLOR=$SURFACE0' "$DOTFILES/sketchybar/colors.sh"
  # starship
  grep -qx "palette = 'catppuccin_mocha'" "$DOTFILES/starship/starship.toml"
  grep -qx '[palettes.catppuccin_mocha]'  "$DOTFILES/starship/starship.toml"
  grep -qx 'mauve = "#cba6f7"'            "$DOTFILES/starship/starship.toml"
  # cava (gradient_3 = mauve, gradient_1 = blue)
  grep -qx "gradient_color_1 = '#89b4fa'" "$DOTFILES/cava/config"
  grep -qx "gradient_color_3 = '#cba6f7'" "$DOTFILES/cava/config"
  # borders
  grep -q  'active_color=0xffcba6f7' "$DOTFILES/borders/bordersrc"
}
```

- [ ] **Step 2: Run to verify failure**

Run: `bats test/swap-palette.bats -f "full swap to mocha"`
Expected: FAIL — `full_swap` is a no-op placeholder, ghostty line unchanged.

- [ ] **Step 3: Replace the `full_swap` placeholder and add apply functions**

In `bin/swap-palette`, **replace** the line `full_swap()    { :; }   # placeholder, replaced in Task 3` with:

```bash
apply_ghostty() {
  sed -i '' "1s|.*|theme = \"$GHOSTTY_THEME\"|" "$DOTFILES/ghostty/config"
}

apply_sketchybar() {
  local f="$DOTFILES/sketchybar/colors.sh" n
  for n in "${COLOR_NAMES[@]}"; do
    sed -i '' "s|^export $n=0x.*|export $n=${!n}|" "$f"
  done
  sed -i '' "s|^export BAR_COLOR=0x[0-9a-fA-F]*|export BAR_COLOR=0xcc${BASE#0xff}|" "$f"
  sed -i '' "s|Catppuccin [A-Z][a-zé]*|Catppuccin $VARIANT_LABEL|" "$f"
}

apply_sketchybarrc() {
  sed -i '' "s|Catppuccin [A-Z][a-zé]*|Catppuccin $VARIANT_LABEL|" \
    "$DOTFILES/sketchybar/sketchybarrc"
}

apply_starship() {
  local f="$DOTFILES/starship/starship.toml" tmp n
  sed -i '' "s|^palette = '.*'|palette = '$STARSHIP_PALETTE'|" "$f"
  sed -i '' "s|Catppuccin [A-Z][a-zé]* palette|Catppuccin $VARIANT_LABEL palette|" "$f"
  # Regenerate the [palettes.*] block (assumed last block in the file).
  tmp="$(mktemp)"
  awk '/^\[palettes\.catppuccin_/{exit} {print}' "$f" > "$tmp"
  echo "[palettes.$STARSHIP_PALETTE]" >> "$tmp"
  for n in "${COLOR_NAMES[@]}"; do
    printf '%s = "%s"\n' "$(lc "$n")" "$(rgb "$n")" >> "$tmp"
  done
  mv "$tmp" "$f"
}

apply_cava() {
  local f="$DOTFILES/cava/config" i name
  for i in 1 2 3 4 5 6; do
    name="${CAVA_GRADIENT[$((i-1))]}"
    sed -i '' "s|^gradient_color_$i = '.*'|gradient_color_$i = '$(rgb "$name")'|" "$f"
  done
  sed -i '' "s|Catppuccin [A-Z][a-zé]*|Catppuccin $VARIANT_LABEL|" "$f"
}

apply_borders() {
  local f="$DOTFILES/borders/bordersrc" accent="${!BORDER_ACCENT}"
  sed -i '' "s|^\( *active_color=\)0x[0-9a-fA-F]*|\1$accent|" "$f"
  sed -i '' "s|Catppuccin [A-Z][a-zé]*|Catppuccin $VARIANT_LABEL|g" "$f"
}

full_swap() {
  load_variant "$1"
  apply_ghostty
  apply_sketchybar
  apply_sketchybarrc
  apply_starship
  apply_cava
  apply_borders
  reload_all
  echo "✓ palette → $VARIANT_LABEL"
  echo "  review:   git -C \"$DOTFILES\" diff"
  echo "  happy?    snapshot it with the tag-look skill"
}
```

> `reload_all` is defined in Task 4. Until then it's the no-op nature of `PALETTE_RELOAD=0` that keeps tests safe — but to run this task's test before Task 4 exists, temporarily add a stub. Add this line just below the `ghostty_only() { :; }` placeholder for now (replaced in Task 4):
> ```bash
> reload_all() { :; }   # placeholder, replaced in Task 4
> ```

- [ ] **Step 4: Run to verify pass**

Run: `bats test/swap-palette.bats -f "full swap to mocha"`
Expected: PASS — all six targets carry the Mocha values; semantic aliases preserved.

- [ ] **Step 5: Commit**

```bash
git add bin/swap-palette test/swap-palette.bats
git commit -m "feat(palette): full-desktop swap apply functions + parity test"
```

---

### Task 4: Reloads (gated) + `--ghostty-only` + isolation test

**Files:**
- Modify: `bin/swap-palette` (replace `reload_all` and `ghostty_only` placeholders)
- Test: `test/swap-palette.bats`

- [ ] **Step 1: Write the failing tests**

Append to `test/swap-palette.bats`:

```bash
@test "--ghostty-only touches only ghostty/config" {
  make_fixture
  cp "$DOTFILES/sketchybar/colors.sh" "$BATS_TEST_TMPDIR/colors.before"
  run "$SUT" --ghostty-only latte
  [ "$status" -eq 0 ]
  [ "$(sed -n '1p' "$DOTFILES/ghostty/config")" = 'theme = "Catppuccin Latte"' ]
  # everything else unchanged
  diff "$BATS_TEST_TMPDIR/colors.before" "$DOTFILES/sketchybar/colors.sh"
}

@test "reloads are skipped when PALETTE_RELOAD=0 (no signals fired)" {
  make_fixture            # sets PALETTE_RELOAD=0
  run "$SUT" mocha        # would otherwise call sketchybar/pkill/kill
  [ "$status" -eq 0 ]     # succeeds with no external processes touched
}
```

- [ ] **Step 2: Run to verify failure**

Run: `bats test/swap-palette.bats -f "ghostty-only|reloads are skipped"`
Expected: FAIL — `ghostty_only` is a no-op, so the ghostty line is unchanged.

- [ ] **Step 3: Replace the placeholders with real reload logic**

In `bin/swap-palette`, **replace** `reload_all() { :; }   # placeholder, replaced in Task 4` with:

```bash
reload_ghostty() {
  [ "$PALETTE_RELOAD" = 1 ] || return 0
  # ONLY SIGUSR2 — any other signal crashes Ghostty. Reloads all windows.
  if pgrep -x ghostty >/dev/null 2>&1; then
    kill -s USR2 $(pgrep -x ghostty) 2>/dev/null || true
  fi
}

reload_all() {
  [ "$PALETTE_RELOAD" = 1 ] || return 0
  command -v sketchybar >/dev/null 2>&1 && sketchybar --reload >/dev/null 2>&1 || true
  reload_ghostty
  if command -v borders >/dev/null 2>&1 && pgrep -x borders >/dev/null 2>&1; then
    pkill -x borders 2>/dev/null || true
    ( "$DOTFILES/borders/bordersrc" >/dev/null 2>&1 & )
  fi
  # cava: config rewritten; it re-reads on next launch (foreground TUI).
}
```

And **replace** `ghostty_only() { :; }   # placeholder, replaced in Task 4` with:

```bash
ghostty_only() {
  load_variant "$1"
  apply_ghostty
  reload_ghostty
}
```

- [ ] **Step 4: Run to verify pass**

Run: `bats test/swap-palette.bats`
Expected: ALL tests PASS (full suite).

- [ ] **Step 5: Commit**

```bash
git add bin/swap-palette test/swap-palette.bats
git commit -m "feat(palette): gated reloads + --ghostty-only preview path"
```

---

### Task 5: The fzf overlay launcher

**Files:**
- Create: `bin/palette-picker`

> `palette-picker` is an interactive fzf wrapper — its logic is the fzf wiring, verified manually in Task 10. The testable pieces (`--current`, `--list`) already live in the engine and are covered.

- [ ] **Step 1: Create `bin/palette-picker`**

```bash
#!/usr/bin/env bash
set -euo pipefail

# Ensure the engine is on PATH (the alt-t launch env is minimal).
export PATH="$HOME/.local/bin:$PATH"

orig="$(swap-palette --current || true)"
[ -n "$orig" ] || orig="macchiato"

# fzf: arrow → live ghostty recolor; enter → selection; esc → empty + non-zero.
choice="$(
  swap-palette --list | fzf \
    --prompt='palette ❯ ' \
    --height=100% --layout=reverse --no-info --cycle \
    --header='↑↓ preview · enter swap all · esc cancel' \
    --bind='focus:execute-silent(swap-palette --ghostty-only {})'
)" || choice=""

if [ -n "$choice" ]; then
  swap-palette "$choice"
else
  # cancelled: undo the live ghostty preview
  swap-palette --ghostty-only "$orig"
fi
```

Then: `chmod +x bin/palette-picker`

- [ ] **Step 2: Smoke-test the launcher logic without a keybind**

First symlink the engine so `swap-palette` resolves on PATH (Task 6 does this permanently; do it now to test):

Run:
```bash
mkdir -p ~/.local/bin
ln -sf "$PWD/bin/swap-palette" ~/.local/bin/swap-palette
~/.local/bin/swap-palette --current
```
Expected: prints `macchiato` (your current palette).

- [ ] **Step 3: Run the picker interactively in a normal terminal**

Run: `bash bin/palette-picker`
Expected: an fzf list of the 4 variants appears; arrowing recolors the current Ghostty window live; `esc` leaves you on `macchiato`; running again and pressing `enter` on another variant swaps the whole desktop and prints the `✓ palette → …` hint.

- [ ] **Step 4: Commit**

```bash
git add bin/palette-picker
git commit -m "feat(palette): fzf overlay launcher with live preview + cancel-restore"
```

---

### Task 6: Install symlinks + bootstrap

**Files:**
- Modify: `install.sh`

- [ ] **Step 1: Add the symlink block to `install.sh`**

After the bottom-dock block (the `launchctl bootstrap …` line at line 42), before the `# Bootstrap empty secrets file` block, add:

```bash
# Palette picker — system-wide Catppuccin swap (alt-t overlay + swap-palette skill).
chmod +x "$DOTFILES/bin/swap-palette" "$DOTFILES/bin/palette-picker"
link "$DOTFILES/bin/swap-palette"   "$HOME/.local/bin/swap-palette"
link "$DOTFILES/bin/palette-picker" "$HOME/.local/bin/palette-picker"
```

- [ ] **Step 2: Run the installer (idempotent) and verify links**

Run: `./install.sh && ls -l ~/.local/bin/swap-palette ~/.local/bin/palette-picker`
Expected: both symlinks point into `…/dotfiles/bin/`; installer prints `✓ linked` (or `✓ already linked` on re-run).

- [ ] **Step 3: Commit**

```bash
git add install.sh
git commit -m "build(palette): symlink swap-palette + palette-picker into ~/.local/bin"
```

---

### Task 7: AeroSpace keybind + float rule

**Files:**
- Modify: `aerospace/aerospace.toml`

- [ ] **Step 1: Add the `alt-t` binding**

In `aerospace/aerospace.toml`, under `[mode.main.binding]`, directly after the `alt-d = …` line (line 144), add:

```toml
# Palette picker overlay — floating Ghostty running fzf. Arrow to preview
# (ghostty recolors live), enter swaps the whole desktop, esc cancels.
# See bin/palette-picker.
alt-t = 'exec-and-forget /Applications/Ghostty.app/Contents/MacOS/ghostty --title=palette-picker --window-width=46 --window-height=14 -e /Users/dillards/.local/bin/palette-picker'
```

- [ ] **Step 2: Add the float rule at end of file**

Append to the very end of `aerospace/aerospace.toml` (after the `[mode.resize.binding]` block — `[[on-window-detected]]` is a new top-level table, so it correctly closes the resize-mode table):

```toml
# Float the palette-picker overlay (matched by its pinned title) rather than
# tiling it. See alt-t above / bin/palette-picker.
[[on-window-detected]]
if.app-id = 'com.mitchellh.ghostty'
if.window-title-regex-substring = 'palette-picker'
run = ['layout floating']
```

- [ ] **Step 3: Reload AeroSpace and verify**

Run: `aerospace reload-config` (or press `⌥⇧C`).
Then press `⌥T`.
Expected: a small Ghostty window floats (does not tile into the layout) showing the fzf palette list. Arrow → live recolor. `esc` → window closes, desktop unchanged. `⌥T` again, `enter` on a variant → whole desktop swaps, window closes.

> If the window tiles instead of floating, the title match failed: run `aerospace list-windows --all | grep -i palette` to see the actual window title and adjust `if.window-title-regex-substring` (Ghostty may suffix the title). If Ghostty ignores `--title`, add `title = "palette-picker"` is not an option for a transient window — instead match on the command by giving the picker a distinctive working title via `--class=palette-picker` and switch the rule to `if.app-name-regex-substring`.

- [ ] **Step 4: Commit**

```bash
git add aerospace/aerospace.toml
git commit -m "feat(aerospace): alt-t opens the floating palette picker"
```

---

### Task 8: Rewrite the skill to delegate + delete reference hex tables

**Files:**
- Modify: `.claude/skills/swap-palette/SKILL.md`
- Delete: `.claude/skills/swap-palette/references/catppuccin-{latte,frappe,macchiato,mocha}.md`

- [ ] **Step 1: Rewrite `SKILL.md`**

Replace the entire body of `.claude/skills/swap-palette/SKILL.md` (keep the frontmatter `name`/`description`) with:

```markdown
# Swap palette

Swap the active palette across every themed tool in the dotfiles repo at
once (ghostty, sketchybar, starship, cava, borders). The logic lives in
`bin/swap-palette`, driven by `palettes/catppuccin-<variant>.sh` data files
— this skill is a thin wrapper plus the authoring path for new palettes.
The neovim repo is **not** in scope.

## Swapping to an existing variant

The four Catppuccin variants ship as data files. To swap:

    bin/swap-palette <latte|frappe|macchiato|mocha>

That rewrites all six configs and reloads each tool (ghostty via SIGUSR2,
sketchybar --reload, borders restart; starship/cava apply on next prompt/
launch). It does **not** commit — review with `git diff`, then suggest the
`tag-look` skill if the user is happy.

The user can also trigger this interactively with `⌥T` (the fzf overlay,
`bin/palette-picker`).

If the user names a variant, just run the command. If not, ask which:
- **Latte** — light, daytime
- **Frappé** — muted dark
- **Macchiato** — current default, balanced dark
- **Mocha** — high-contrast dark

## Adding a NEW (non-Catppuccin) palette

To add Tokyo Night / Gruvbox / Rose Pine / etc.:

1. Create `palettes/<name>.sh` mirroring an existing file: the 26 named
   colors (`NAME=0xff…`), plus `GHOSTTY_THEME`, `STARSHIP_PALETTE`,
   `VARIANT_LABEL`, `CAVA_GRADIENT` (6 named colors), `BORDER_ACCENT`.
2. Confirm the Ghostty theme name exists: `ghostty +list-themes | grep -i <name>`.
   If there's no matching built-in theme, the ghostty line won't resolve —
   pick the closest or add a custom theme file first.
3. If the variant slug isn't one of latte/frappe/macchiato/mocha, add it to
   the ordered lists in `bin/swap-palette` (`list_variants` and
   `current_variant`) so the picker and `--current` see it.
4. Test against a fixture before going live:
   `DOTFILES=/tmp/df PALETTE_RELOAD=0 bin/swap-palette <name>` then inspect
   the rewritten files. Add a parity case to `test/swap-palette.bats`.
5. Update this skill's `description` to list the new option.
```

- [ ] **Step 2: Delete the now-redundant reference hex tables**

> NOTE: the entire `.claude/skills/swap-palette/` dir is **untracked** in git (it
> was never committed). So use plain `rm`, not `git rm`. Committing the rewritten
> `SKILL.md` in step 4 newly tracks it — intended, since the skill is now part of
> this feature.

Run:
```bash
rm -r .claude/skills/swap-palette/references
```

> Before deleting, double-check Task 1 step 5 captured the latte/frappe cava
> gradient names from these files (they vanish with the dir).

- [ ] **Step 3: Verify the skill still describes reality**

Run: `bin/swap-palette --help`
Expected: usage matches what the skill now documents (the 4 variants, the subcommands).

- [ ] **Step 4: Commit**

```bash
git add .claude/skills/swap-palette/SKILL.md
git commit -m "refactor(palette): skill delegates to bin/swap-palette; drop hex tables"
```

---

### Task 9: Docs — keymap + cheatsheet

**Files:**
- Modify: `docs/keymap.md`, `CHEATSHEET.md`

- [ ] **Step 1: Add `alt-t` to `docs/keymap.md`**

In the keymap table, after the `| Open app-dock switcher | …` row (line 29), add:

```markdown
| Open palette picker | `alt + t` | floating fzf overlay; `↑/↓` previews (Ghostty recolors live), `enter` swaps the whole desktop, `esc` cancels |
```

- [ ] **Step 2: Add `⌥T` to `CHEATSHEET.md`**

In the `## Window manager (AeroSpace)` table, after the `| App-dock switcher | …` row (line 29), add:

```markdown
| Palette picker | ⌥T → ↑↓ preview · ⏎ swap all · Esc cancel |
```

Also, in the `## This repo` table, after the `| Tag current look | … |` row (line 110), add:

```markdown
| Swap colour palette | ⌥T overlay, or the `swap-palette` skill |
```

- [ ] **Step 3: Commit**

```bash
git add docs/keymap.md CHEATSHEET.md
git commit -m "docs(palette): document the alt-t picker in keymap + cheatsheet"
```

---

### Task 10: End-to-end verification

**Files:** none (verification only)

- [ ] **Step 1: Full test suite**

Run: `bats test/swap-palette.bats`
Expected: all tests PASS.

- [ ] **Step 2: Real parity against the live repo (non-destructive)**

Run:
```bash
DOTFILES="$(mktemp -d)/df"; mkdir -p "$DOTFILES"
git archive HEAD | tar -x -C "$DOTFILES"     # clean copy of the repo
PALETTE_RELOAD=0 DOTFILES="$DOTFILES" bin/swap-palette mocha
git -C "$DOTFILES" --git-dir=/dev/null diff --no-index "$PWD/ghostty/config" "$DOTFILES/ghostty/config" || true
```
Expected: the only differences vs the live repo are the palette values (ghostty theme line, the 26 colors, starship palette, cava gradient, borders accent) — i.e. exactly the same shape of change as commit `ff2b7ae` (Mocha→Macchiato), in reverse.

- [ ] **Step 3: Live interactive run**

Press `⌥T`. Arrow through all four variants (watch Ghostty recolor live), `esc` to confirm restore, then `⌥T` + `enter` on Mocha. Confirm: sketchybar, borders, and the prompt all reflect Mocha; `git diff` shows the 6-file change uncommitted; the `✓ palette → Mocha` hint printed.

- [ ] **Step 4: Restore to Macchiato and confirm clean state**

Run: `bin/swap-palette macchiato && git diff --stat`
Expected: working tree returns to the Macchiato baseline (diff empty for the palette files if Macchiato was the committed state).

- [ ] **Step 5: Tag the look (optional, user choice)**

If the user wants to keep a non-default palette, suggest the `tag-look` skill. Otherwise leave the tree clean.

---

## Self-review notes

- **Spec coverage:** overlay mechanism (T5/T7), engine extraction + data files (T1–T4), live ghostty preview via SIGUSR2 (T4 `reload_ghostty`, T5 fzf `focus` bind), commit-on-enter / cancel-restore (T5), skill-becomes-wrapper + reference deletion (T8), no auto-commit (T3 prints hint only), signal safety (T4 USR2-only + guards), cava "next launch" behaviour (T4), install + keybind + docs (T6/T7/T9), parity + isolation tests (T3/T4/T10). All spec sections map to a task.
- **bash 3.2:** no `${x,,}` (uses `lc`/`tr`), no `declare -A`, only indexed arrays + `${!name}`.
- **Naming consistency:** `full_swap`, `ghostty_only`, `apply_ghostty/sketchybar/sketchybarrc/starship/cava/borders`, `reload_all`, `reload_ghostty`, `load_variant`, `list_variants`, `current_variant`, `rgb`, `lc` — same names across all tasks.
- **Known residual risk (flagged inline):** the AeroSpace title-match for floating (T7 step 3 has the fallback). Confirm during execution.
