# Starship Prompt Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.
>
> **For this particular plan:** the spec is "edit one file then live-iterate." Subagent-driven is overkill — the controller (Claude in the parent session) should execute inline. Each step is small enough that no review handoff is needed mid-edit.

**Goal:** Replace the 290-line Catppuccin Powerline preset with a 3-segment cool-palette version that fits an analyst's workflow.

**Architecture:** Single-file edit. `starship/starship.toml` is symlinked to `~/.config/starship.toml`, so changes go live on the next prompt render. No bootstrap, no install.sh re-run. Revert is `git checkout` away.

**Tech Stack:** Starship 1.25.1, TOML config, Catppuccin Mocha palette.

**Spec:** `~/dotfiles/docs/2026-05-15-starship-redesign-design.md`

---

## Task 1: Commit the spec doc

The design doc was written earlier in the brainstorming session but isn't committed yet. Commit it before touching code so the design is recorded ahead of the change.

**Files:**
- Add: `~/dotfiles/docs/2026-05-15-starship-redesign-design.md`

- [ ] **Step 1: Commit the spec**

```bash
cd ~/dotfiles
git add docs/2026-05-15-starship-redesign-design.md
git commit -m "docs(starship): design for slim cool-palette redesign"
```

Expected: one commit added, working tree clean.

---

## Task 2: Replace `starship/starship.toml`

This is the main edit. We're replacing the entire file with a slimmer version. The current file is committed and tagged `look/initial`, so reverting is `git checkout look/initial -- starship/starship.toml`.

**Files:**
- Replace: `~/dotfiles/starship/starship.toml`

- [ ] **Step 1: Confirm current state is clean before editing**

```bash
cd ~/dotfiles
git status starship/starship.toml
```

Expected: file is tracked and unmodified.

- [ ] **Step 2: Replace the file entirely with this exact content**

Path: `~/dotfiles/starship/starship.toml`

```toml
"$schema" = 'https://starship.rs/config-schema.json'

# Layout: chevron-segmented blocks (powerline style) on a top line,
# then the prompt character on its own line below.
format = """
[](sapphire)\
$directory\
[](fg:sapphire bg:blue)\
$git_branch\
$git_status\
[](fg:blue bg:lavender)\
$python\
[ ](fg:lavender)\
$line_break\
$character"""

palette = 'catppuccin_mocha'

# ─── Directory ────────────────────────────────────────────────────────────
[directory]
style = "bg:sapphire fg:crust"
format = "[ $path ]($style)"
truncation_length = 3
truncation_symbol = "…/"

[directory.substitutions]
"Documents" = "󰈙 "
"Downloads" = " "
"Music" = "󰝚 "
"Pictures" = " "
"Developer" = "󰲋 "

# ─── Git ──────────────────────────────────────────────────────────────────
[git_branch]
symbol = ""
style = "bg:blue fg:crust"
format = '[ $symbol $branch ]($style)'

[git_status]
style = "bg:blue fg:crust"
format = '[ $all_status$ahead_behind]($style)'
conflicted = '≠'
ahead = '⇡${count}'
behind = '⇣${count}'
diverged = '⇕⇡${ahead_count}⇣${behind_count}'
up_to_date = ''
untracked = '?'
stashed = '$'
modified = '!'
staged = '+'
renamed = '»'
deleted = '✘'

# ─── Python (only renders in python contexts / active venv) ──────────────
[python]
symbol = ""
style = "bg:lavender fg:crust"
format = '[ $symbol $version( \($virtualenv\) )]($style)'

# ─── Prompt character ─────────────────────────────────────────────────────
[character]
disabled = false
success_symbol = '[❯](bold green) '
error_symbol = '[❯](bold red) '
vimcmd_symbol = '[❮](bold green) '

# ─── Catppuccin Mocha palette ────────────────────────────────────────────
[palettes.catppuccin_mocha]
rosewater = "#f5e0dc"
flamingo = "#f2cdcd"
pink = "#f5c2e7"
mauve = "#cba6f7"
red = "#f38ba8"
maroon = "#eba0ac"
peach = "#fab387"
yellow = "#f9e2af"
green = "#a6e3a1"
teal = "#94e2d5"
sky = "#89dceb"
sapphire = "#74c7ec"
blue = "#89b4fa"
lavender = "#b4befe"
text = "#cdd6f4"
subtext1 = "#bac2de"
subtext0 = "#a6adc8"
overlay2 = "#9399b2"
overlay1 = "#7f849c"
overlay0 = "#6c7086"
surface2 = "#585b70"
surface1 = "#45475a"
surface0 = "#313244"
base = "#1e1e2e"
mantle = "#181825"
crust = "#11111b"
```

- [ ] **Step 3: Verify the new file parses**

```bash
STARSHIP_CONFIG=~/dotfiles/starship/starship.toml \
  starship prompt --status=0 2>&1 | head -5
```

Expected: prompt-shaped output, no `ERROR` or `failed to parse` strings.

Also confirm line count dropped:

```bash
wc -l ~/dotfiles/starship/starship.toml
```

Expected: somewhere around 75-85 lines (down from 290).

- [ ] **Step 4: DO NOT commit yet** — wait for the live verify in Task 3.

---

## Task 3: Live verify (user)

This is a user step. The current shell session was started under the OLD prompt — the new prompt won't take effect until a fresh shell. Easiest way: open a new Ghostty pane (`⌘D`) or run `exec zsh` in the current pane.

- [ ] **Step 1: Spawn a fresh shell**

In a Ghostty pane, run:
```bash
exec zsh
```

(Or `⌘T` for a new tab.)

- [ ] **Step 2: Check the prompt in each context**

| Context | Run | Expected to see |
|---|---|---|
| Plain home dir | `cd ~` then look at prompt | Just sapphire `~ ` block + `❯ ` |
| Inside dotfiles repo | `cd ~/dotfiles` | sapphire dir + blue git branch (`main`) + chevrons |
| Inside repo with dirty tree | (already true if you have untracked changes) | git block shows `!` or `?` after branch |
| With python venv active | activate any venv, then look | lavender python segment appears |
| After failed command | `false` then look at prompt | `❯ ` turns red |
| After success | `true` then look at prompt | `❯ ` is green again |

- [ ] **Step 3: User reports back** — "looks good" or specific feedback for iteration.

---

## Task 4: Iterate (only if user has feedback)

Loop until the user is satisfied. Each iteration is small: change one or two lines, save, user spawns fresh shell, user reports.

- [ ] **Step 1: Identify the specific change** (e.g., "swap sapphire for teal", "add command duration back", "drop the line break")

- [ ] **Step 2: Edit the relevant lines in `starship/starship.toml`**

- [ ] **Step 3: Verify parse still works**

```bash
STARSHIP_CONFIG=~/dotfiles/starship/starship.toml \
  starship prompt --status=0 2>&1 | head -3
```

- [ ] **Step 4: User spawns fresh shell, reports back**

Repeat until done.

---

## Task 5: Commit the final version

Once the user is happy with the prompt, commit. Don't tag a look until they've lived with it a day or two.

- [ ] **Step 1: Sanity check the file is in good state**

```bash
cd ~/dotfiles
git diff --stat starship/starship.toml
```

Expected: ~210 line deletions, ~80 line additions (approximate — depends on iteration).

- [ ] **Step 2: Commit**

```bash
cd ~/dotfiles
git add starship/starship.toml
git commit -m "feat(starship): slim to dir+git+python in cool palette

Drop the 9 unused language modules (C, Rust, Go, Node, Bun, PHP, Java,
Kotlin, Haskell), OS icon, username, time, conda, and command duration.
Recolor to a cool-only chain (sapphire → blue → lavender) instead of the
warm-to-cool rainbow gradient.

Net: 290 lines → ~80 lines.

Spec: docs/2026-05-15-starship-redesign-design.md"
```

- [ ] **Step 3: Final state check**

```bash
cd ~/dotfiles
git log --oneline -n 5
git status
```

Expected: clean tree, latest commit visible.

---

## Done

Optional follow-up: after living with the new prompt for a day or two, suggest the `tag-look` skill to snapshot it as a named look (e.g. `look/cool-slim`). Skip for now — premature.

---

## Self-review notes

**Spec coverage:**
- ✓ 3 segments dir + git + python — Task 2 format string
- ✓ Cool-only palette (sapphire → blue → lavender) — Task 2 module styles
- ✓ Two-line layout — Task 2 format ends with `$line_break\n$character`
- ✓ Success/error prompt char — Task 2 `[character]` block
- ✓ Cut OS, username, time, conda, 9 languages, cmd_duration — Task 2 (those module blocks are absent from the new file)
- ✓ Path truncation to 3 dirs — Task 2 `[directory]` `truncation_length = 3`
- ✓ Directory icon substitutions kept — Task 2 `[directory.substitutions]`
- ✓ Catppuccin palette block preserved — Task 2 `[palettes.catppuccin_mocha]`
- ✓ Live iteration loop — Task 4
- ✓ Commit only after user satisfied — Task 5 placement

**Placeholder scan:** No TBDs. All code is complete and exact.

**Type / name consistency:** Module names (`directory`, `git_branch`, `git_status`, `python`, `character`) match exactly across format string and module blocks. Palette name `catppuccin_mocha` matches between top-level `palette` declaration and the `[palettes.catppuccin_mocha]` block.

**Known edge cases (acceptable for v1):**
- When git is hidden but python is active (rare: python project that's not a git repo): the python chevron's `fg:blue` will transition from "nothing" instead of from a real blue block. Visually a tiny blue sliver may show before the lavender python block. Iterate in Task 4 if user notices.
- When directory is the only segment (e.g., `cd /tmp`): the closing `[ ](fg:lavender)` still renders a lavender chevron tip on the right of the sapphire block. Likely a small visual seam — also iterate if noticed.
