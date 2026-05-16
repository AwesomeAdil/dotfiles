# Pokémon Colorscripts Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a random Pokémon ASCII sprite to every interactive shell startup via a new `zsh/welcome.zsh` module, installed from a user-local git clone of `phoneybadger/pokemon-colorscripts` (GitLab), without exceeding a 100ms p50 / 150ms p95 startup-time budget.

**Architecture:** New self-contained zsh module sourced from `.zshrc` between `functions.zsh` and `prompt.zsh`. The module runs three guards (interactive shell, tty stdout, binary present) and then calls `pokemon-colorscripts --random --no-title` with a ~1-in-64 `--shiny` chance. Install method is recorded in `bootstrap.sh` for reproducibility. The dotfiles repo already symlinks `~/.zshrc → zsh/.zshrc`, so no changes to `install.sh` are needed.

**Tech Stack:** zsh, `git clone` (no sudo, no brew), `/usr/bin/time` for measurements, `ripgrep` for parsing. `~/.local/bin` is already on `$PATH` via `zsh/path.zsh:8`.

**Amendment note (2026-05-15):** Original plan used `brew tap acxz/pokemon-colorscripts`. The tap 404'd at install time; switched to user-local git clone. Spec was amended to match (see Amendment section in the spec file). Only Tasks 2 and 6 changed in this plan.

**Spec:** `docs/superpowers/specs/2026-05-15-pokemon-colorscripts-design.md`

**Repository safety note:** There is unrelated in-progress work in this repo (`install.sh`, `sketchybar/`, `borders/`). Every `git add` in this plan names explicit paths — never use `git add .` or `git add -A`. Verify `git status` after each commit to ensure only intended files were captured.

---

## File Structure

| File | Action | Responsibility |
|---|---|---|
| `zsh/welcome.zsh` | Create | The feature itself: guards + `pokemon-colorscripts` call + shiny logic |
| `zsh/.zshrc` | Modify (add one line between `functions.zsh` and `prompt.zsh`) | Wire the new module into shell startup |
| `bootstrap.sh` | Modify (add an idempotent clone+symlink block after line 19) | Reproducibility on a fresh Mac (`~/.local/bin/pokemon-colorscripts` → cloned repo) |
| `CHANGELOG.md` | Modify (prepend new dated section) | Record the change |
| `CHEATSHEET.md` | Modify (add one row to "This repo" table) | Help future-you find where to tweak |
| `BACKLOG.md` | Modify (check off item #1) | Mark backlog done |
| `docs/next-sessions/01-pokemon-colorscripts.md` | Delete | Session is complete |

`install.sh` is **not** modified — the existing `~/.zshrc` symlink already covers the new module since it's sourced from there.

---

### Task 1: Capture pre-install startup baseline

Captures a "before" number so the post-install check has something to compare against. This is the equivalent of a failing test in TDD: we need to know what we're starting from to prove we didn't regress.

**Files:**
- None modified — measurement only.

- [ ] **Step 1: Run the baseline measurement**

Run exactly:

```bash
for i in {1..10}; do /usr/bin/time -p zsh -i -c exit; done 2>&1 | rg '^real' | awk '{ sum += $2; count++ } END { printf "baseline mean: %.3fs (%d runs)\n", sum/count, count }'
```

Expected: a line like `baseline mean: 0.180s (10 runs)`. Write the number down — you'll compare against it in Task 5.

- [ ] **Step 2: Confirm pokemon-colorscripts is NOT yet installed**

Run: `command -v pokemon-colorscripts; echo "exit=$?"`
Expected: `exit=1` (binary not found). If it prints a path, stop and tell the user — the install state is not what the plan assumes.

---

### Task 2: Install pokemon-colorscripts via user-local git clone

Get the binary on disk via a `~/.local/share/pokemon-colorscripts` git clone, then symlink the `pokemon-colorscripts` executable into `~/.local/bin/` (which is already on PATH via `zsh/path.zsh:8`). No sudo. If anything fails, the repo is untouched.

**Why not brew:** The originally-planned `acxz/pokemon-colorscripts` brew tap returned 404 at implementation time; no current brew formula exists. This is the spec-amended install path.

**Files:**
- None modified — installation only (cloned files land under `~/.local/share/`, symlink under `~/.local/bin/`).

- [ ] **Step 1: Clone the upstream repo**

Run:
```bash
mkdir -p "$HOME/.local/share"
git clone --depth 1 https://gitlab.com/phoneybadger/pokemon-colorscripts.git "$HOME/.local/share/pokemon-colorscripts"
```
Expected: ends with `Resolving deltas: ... done.` or similar. If GitLab returns 404 or fails to clone, STOP and report BLOCKED.

- [ ] **Step 2: Locate the executable and verify it's runnable**

Run:
```bash
ls -l "$HOME/.local/share/pokemon-colorscripts/pokemon-colorscripts"
head -1 "$HOME/.local/share/pokemon-colorscripts/pokemon-colorscripts"
```
Expected: the file exists, is executable (`-rwxr-xr-x` or similar), and its first line is a Python shebang (`#!/usr/bin/env python3` or `#!/usr/bin/python3`).

If the file is not executable, run `chmod +x "$HOME/.local/share/pokemon-colorscripts/pokemon-colorscripts"`.

If the layout differs from this expectation (e.g., the executable lives in a `bin/` subdir, or has a different name), STOP and report the actual layout — don't guess.

- [ ] **Step 3: Symlink into `~/.local/bin/`**

Run:
```bash
mkdir -p "$HOME/.local/bin"
ln -sfn "$HOME/.local/share/pokemon-colorscripts/pokemon-colorscripts" "$HOME/.local/bin/pokemon-colorscripts"
```
The `-sfn` flags make this idempotent and safe even if a stale symlink is already there.

Verify: `ls -l "$HOME/.local/bin/pokemon-colorscripts"` should show the symlink pointing at the cloned file.

- [ ] **Step 4: Confirm `pokemon-colorscripts` is on PATH**

Open a NEW shell (so `path.zsh` re-evaluates) and run:
```bash
zsh -i -c 'command -v pokemon-colorscripts'
```
Expected: `/Users/dillards/.local/bin/pokemon-colorscripts`. If you get nothing or an error, STOP and report — the `~/.local/bin` PATH entry should already be live from `zsh/path.zsh:8`.

- [ ] **Step 5: Smoke-test the binary (regular)**

Run: `pokemon-colorscripts --random --no-title`
Expected: a colorful Pokémon sprite (~10 lines tall, ANSI-colored) prints. If a Python `ModuleNotFoundError` appears (e.g., missing a Python dep the upstream relies on), report it as BLOCKED with the traceback — don't try to pip-install fixes yet.

- [ ] **Step 6: Smoke-test the binary (shiny)**

Run: `pokemon-colorscripts --random --no-title --shiny`
Expected: another sprite, this one in shiny-variant colors.

No commit — nothing in the repo has changed. Only `~/.local/share/` and `~/.local/bin/` (which are not in this repo).

---

### Task 3: Create `zsh/welcome.zsh`

The feature itself. Single new file. After this task, the module exists on disk but is not yet wired into `.zshrc`, so existing shells stay untouched.

**Files:**
- Create: `zsh/welcome.zsh`

- [ ] **Step 1: Write the module**

Create `zsh/welcome.zsh` with exactly this content:

```zsh
# Random Pokémon ASCII on shell startup. Tweak knobs below.
# Disable: comment the source line in ~/.zshrc.
[[ -o interactive && -t 1 ]] || return                # only interactive TTYs
command -v pokemon-colorscripts >/dev/null || return  # silent if uninstalled

# Knobs
local _shiny=()
(( RANDOM < 512 )) && _shiny=(--shiny)                # ~1 in 64

pokemon-colorscripts --random --no-title "${_shiny[@]}" 2>/dev/null
```

- [ ] **Step 2: Manually source it in a one-off shell to confirm it runs**

Run: `zsh -i -c 'source ~/dotfiles/zsh/welcome.zsh; echo "exit=$?"'`
Expected: a Pokémon sprite prints, followed by `exit=0`.

- [ ] **Step 3: Verify non-interactive shells skip the print (guard #1)**

Run: `zsh -c 'source ~/dotfiles/zsh/welcome.zsh; echo "no sprite above this"'`
Expected: only the line `no sprite above this`. No sprite. The `-o interactive` guard rejected the call.

- [ ] **Step 4: Verify the `command -v` guard fails silently**

Temporarily hide the binary:
```bash
PATH=/usr/bin:/bin zsh -i -c 'source ~/dotfiles/zsh/welcome.zsh; echo "exit=$?"'
```
Expected: `exit=0`, no error, no sprite. The guard caught the missing binary.

- [ ] **Step 5: Commit**

```bash
git add zsh/welcome.zsh
git status   # verify ONLY zsh/welcome.zsh is staged
git commit -m "$(cat <<'EOF'
feat(zsh): add welcome.zsh — random Pokémon on shell startup

Self-contained module guarded by interactive/tty/command-v checks.
~1-in-64 shiny rate. Not yet sourced from .zshrc.
EOF
)"
```

Expected: one file changed, one insertion of ~10 lines.

---

### Task 4: Wire `welcome.zsh` into `.zshrc`

This is the activation step. After this commit, every new interactive shell will print a Pokémon.

**Files:**
- Modify: `zsh/.zshrc` (insert one line between current lines 8 and 9)

- [ ] **Step 1: Add the source line**

Edit `zsh/.zshrc`. Insert one new line between the existing `source "$HOME/dotfiles/zsh/functions.zsh"` and `source "$HOME/dotfiles/zsh/prompt.zsh"` lines:

```diff
 source "$HOME/dotfiles/zsh/functions.zsh"
+source "$HOME/dotfiles/zsh/welcome.zsh"
 source "$HOME/dotfiles/zsh/prompt.zsh"
```

- [ ] **Step 2: Verify the new shell behavior**

Open a new Ghostty tab (⌘T). A Pokémon should print, then the Starship prompt appears below it. Try ⌘T three more times — each tab should show a different Pokémon.

If anything looks wrong (prompt corrupted, no Pokémon, error messages), `git checkout zsh/.zshrc` to roll back and investigate.

- [ ] **Step 3: Commit**

```bash
git add zsh/.zshrc
git status   # verify ONLY zsh/.zshrc is staged
git commit -m "$(cat <<'EOF'
feat(zsh): source welcome.zsh in .zshrc

Activates the Pokémon-on-startup module between functions and prompt.
EOF
)"
```

---

### Task 5: Post-install perf measurement (the "test" gate)

Compare against the baseline from Task 1. If the delta exceeds budget, fall back to the 1-in-5 frequency gate.

**Files:**
- Conditionally modify `zsh/welcome.zsh` if budget is missed.

- [ ] **Step 1: Re-run the measurement loop**

Run exactly:

```bash
for i in {1..10}; do /usr/bin/time -p zsh -i -c exit; done 2>&1 | rg '^real' | awk '{ sum += $2; count++; if($2>max) max=$2 } END { printf "post-install mean: %.3fs, max: %.3fs (%d runs)\n", sum/count, max, count }'
```

Expected format: `post-install mean: 0.240s, max: 0.265s (10 runs)`.

- [ ] **Step 2: Compute delta and check against budget**

- Compute `mean_delta = post_mean − baseline_mean` (baseline came from Task 1, step 1).
- Compute `max_delta = post_max − baseline_mean` (use baseline mean as max proxy).
- Pass criteria: `mean_delta ≤ 0.100s` AND `max_delta ≤ 0.150s`.

If pass: continue to Step 3.

If fail: open `zsh/welcome.zsh` and add a frequency gate at the top of the executable section. Change:

```zsh
pokemon-colorscripts --random --no-title "${_shiny[@]}" 2>/dev/null
```

to:

```zsh
(( RANDOM % 5 == 0 )) && pokemon-colorscripts --random --no-title "${_shiny[@]}" 2>/dev/null
```

Then re-run the measurement (Step 1) and re-check the delta. If it still fails, stop and surface the numbers to the user — don't try a third tweak silently.

- [ ] **Step 3: Record the numbers**

Note the baseline, post-install mean, post-install max, and whether the fallback gate was applied. You'll add these to the CHANGELOG entry in Task 7.

- [ ] **Step 4: If you modified `zsh/welcome.zsh` in Step 2, commit the fallback**

```bash
git add zsh/welcome.zsh
git status   # verify ONLY zsh/welcome.zsh is staged
git commit -m "$(cat <<'EOF'
perf(zsh): fall back to 1-in-5 frequency for Pokémon banner

Post-install measurement exceeded the 100ms p50 / 150ms p95 budget.
Gating with `RANDOM % 5 == 0` brings amortized cost back inside it.
EOF
)"
```

If the budget passed with no fallback, no commit at this step.

---

### Task 6: Add git clone block to `bootstrap.sh`

So a fresh Mac reproduces the install. Idempotent: re-runs `git pull` if the clone exists, refreshes the symlink either way.

**Files:**
- Modify: `bootstrap.sh` (insert after the `brew install starship` line)

- [ ] **Step 1: Add the clone+symlink block**

Edit `bootstrap.sh`. After the existing `brew install starship` line and before the `echo ""` line, insert:

```diff
 brew install --cask ghostty
 brew install --cask font-jetbrains-mono-nerd-font
 brew install starship
+
+# Fun: random Pokémon ASCII on shell startup (used by zsh/welcome.zsh)
+# Upstream is GitLab-only; brew tap was unavailable. User-local install.
+POKE_DIR="$HOME/.local/share/pokemon-colorscripts"
+POKE_BIN="$HOME/.local/bin/pokemon-colorscripts"
+if [ -d "$POKE_DIR/.git" ]; then
+  git -C "$POKE_DIR" pull --quiet
+else
+  mkdir -p "$(dirname "$POKE_DIR")"
+  git clone --depth 1 https://gitlab.com/phoneybadger/pokemon-colorscripts.git "$POKE_DIR"
+fi
+mkdir -p "$HOME/.local/bin"
+ln -sfn "$POKE_DIR/pokemon-colorscripts.py" "$POKE_BIN"

 echo ""
 echo "✓ bootstrap done"
```

Each piece is idempotent:
- `git pull` when the clone exists; `git clone` only when it doesn't
- `mkdir -p` is no-op if dirs already exist
- `ln -sfn` overwrites a stale symlink without errors

- [ ] **Step 2: Dry-run the block manually to confirm idempotency**

Copy-paste the body of the if/then/else + the mkdir + the ln line directly into your shell (with `POKE_DIR` and `POKE_BIN` set as in the script). Expected:
- `git pull` reports `Already up to date.`
- `ln -sfn` succeeds silently
- `ls -l "$HOME/.local/bin/pokemon-colorscripts"` still shows the same symlink target

- [ ] **Step 3: Commit**

```bash
git add bootstrap.sh
git status   # verify ONLY bootstrap.sh is staged
git commit -m "$(cat <<'EOF'
build(bootstrap): install pokemon-colorscripts via user-local git clone

Adds an idempotent clone+symlink block so a fresh Mac reproduces the
welcome.zsh dependency. Upstream phoneybadger/pokemon-colorscripts on
GitLab; symlinked into ~/.local/bin (already on PATH). No brew tap
available at implementation time.
EOF
)"
```

---

### Task 7: Update CHANGELOG, CHEATSHEET, BACKLOG; delete handoff doc

Documentation pass. Single commit at the end groups all the doc changes.

**Files:**
- Modify: `CHANGELOG.md`
- Modify: `CHEATSHEET.md`
- Modify: `BACKLOG.md`
- Delete: `docs/next-sessions/01-pokemon-colorscripts.md`

- [ ] **Step 1: Prepend a new entry to `CHANGELOG.md`**

The current file starts with:

```
# Changelog

Tag previous looks you liked with `git tag look/<name>`. Revert with
`git checkout look/<name> -- .` then `./install.sh`.

## 2026-05-15 — Initial setup  (tag: `look/initial`)
```

Insert a new section immediately above the `## 2026-05-15 — Initial setup` line:

```markdown
## 2026-05-15 — Pokémon colorscripts on shell startup
- New `zsh/welcome.zsh` module — random Pokémon ASCII on every interactive shell
- Installed via user-local git clone of `phoneybadger/pokemon-colorscripts` (GitLab); symlinked into `~/.local/bin/`. `bootstrap.sh` automates the clone+symlink. (No brew tap was available at implementation time.)
- Knobs: small sprite (`--no-title`), all generations, ~1-in-64 shiny rate
- Skipped for non-interactive shells, non-tty subshells, and when the binary is missing
- Startup cost: baseline <BASELINE_MEAN>s → post <POST_MEAN>s (delta <DELTA>s). Within budget.
- Tweak in `zsh/welcome.zsh`; disable by commenting the source line in `~/.zshrc`; upgrade with `git -C ~/.local/share/pokemon-colorscripts pull`

```

Replace `<BASELINE_MEAN>`, `<POST_MEAN>`, `<DELTA>` with the real numbers from Task 5 Step 3. If the fallback gate was applied, add this bullet just before the "Tweak in..." line:

```markdown
- Frequency gated to ~1-in-5 shells after first measurement exceeded budget
```

- [ ] **Step 2: Add a row to `CHEATSHEET.md` under "This repo"**

The current "This repo" table ends with this row:

```
| Revert to a tagged look | `git checkout look/<name> -- . && ./install.sh` |
```

Insert a new row immediately above it (so it stays grouped with the other "edit/tweak" rows):

```
| Tweak random Pokémon banner | edit `zsh/welcome.zsh` |
```

- [ ] **Step 3: Check off the BACKLOG item**

In `BACKLOG.md`, find:

```
### 1. Pokémon colorscripts (fun, low-stakes warmup)
- [ ] Random Pokémon ASCII on shell startup
      See: `docs/next-sessions/01-pokemon-colorscripts.md`
      Source: https://gitlab.com/phoneybadger/pokemon-colorscripts
```

Replace with:

```
### 1. Pokémon colorscripts (fun, low-stakes warmup) ✓ done 2026-05-15
- [x] Random Pokémon ASCII on shell startup
      Shipped — see `zsh/welcome.zsh` and CHANGELOG.
      Source: https://gitlab.com/phoneybadger/pokemon-colorscripts
```

- [ ] **Step 4: Delete the session-handoff doc**

Run: `git rm docs/next-sessions/01-pokemon-colorscripts.md`
Expected: `rm 'docs/next-sessions/01-pokemon-colorscripts.md'`. The file is now staged for deletion.

- [ ] **Step 5: Verify the staging is exactly what you expect**

Run: `git status --short`
Expected (order may vary):
```
M  BACKLOG.md
M  CHANGELOG.md
M  CHEATSHEET.md
D  docs/next-sessions/01-pokemon-colorscripts.md
```
Plus the pre-existing unstaged work (`install.sh`, `sketchybar/...`, `borders/`, etc.) — leave that alone.

If anything else is staged, `git restore --staged <file>` to unstage it.

- [ ] **Step 6: Commit the docs pass**

```bash
git add CHANGELOG.md CHEATSHEET.md BACKLOG.md
git status   # confirm the four expected files (3 M + 1 D)
git commit -m "$(cat <<'EOF'
docs: record Pokémon colorscripts in CHANGELOG, CHEATSHEET, BACKLOG

Marks BACKLOG item #1 done, adds a cheatsheet pointer to zsh/welcome.zsh,
and removes the now-stale session-handoff doc.
EOF
)"
```

---

### Task 8: Final verification

Make sure the user-visible behavior is right and nothing was missed.

**Files:**
- None modified — verification only.

- [ ] **Step 1: Open 5 fresh Ghostty tabs**

Press ⌘T five times. Each tab should show a different Pokémon and then a clean Starship prompt. No error messages, no broken layout.

- [ ] **Step 2: Run `git log --oneline -10`**

Expected: at the top of the log you should see (in order, most recent first):
```
<hash> docs: record Pokémon colorscripts in CHANGELOG, CHEATSHEET, BACKLOG
<hash> build(bootstrap): install pokemon-colorscripts brew tap
[optional: <hash> perf(zsh): fall back to 1-in-5 frequency...]
<hash> feat(zsh): source welcome.zsh in .zshrc
<hash> feat(zsh): add welcome.zsh — random Pokémon on shell startup
<hash> docs(spec): pokemon colorscripts on shell startup
```

If the order is wrong or commits are missing, stop and surface what's actually there.

- [ ] **Step 3: Confirm no unintended files were committed**

Run: `git log --stat -1 HEAD~3..HEAD` (or `~4..HEAD` if the fallback commit landed).
Expected: every file in those commits should be one of: `zsh/welcome.zsh`, `zsh/.zshrc`, `bootstrap.sh`, `CHANGELOG.md`, `CHEATSHEET.md`, `BACKLOG.md`, `docs/next-sessions/01-pokemon-colorscripts.md` (deleted), or `docs/superpowers/specs/2026-05-15-pokemon-colorscripts-design.md` (already committed before this plan started).

If any other file appears, surface it — it means a `git add` picked up unintended changes.

- [ ] **Step 4: Tell the user it's ready, mention `tag-look`**

Report back something like:
> Pokémon colorscripts shipped across N commits. Live now — open a new tab to see one. When you've used it for a bit and you like the vibe, run the `tag-look` skill to snapshot — and per the spec, let me tag the existing CHANGELOG entry rather than letting the skill add a duplicate one.

---

## Self-Review

I re-read the spec against this plan with fresh eyes:

**Spec coverage:**
- ✅ Install method (brew tap) → Task 2 + Task 6 (bootstrap.sh)
- ✅ Wiring location (new `welcome.zsh`, sourced between functions and prompt) → Task 3 + Task 4
- ✅ Knob choices (random, --no-title, all gens, ~1/64 shiny) → Task 3 Step 1 code
- ✅ Performance budget (≤100ms p50 / ≤150ms p95) → Task 1 baseline + Task 5 gate + fallback
- ✅ Verification plan (baseline, smoke, negative-path) → Task 1, Task 3 Steps 2–4, Task 8
- ✅ CHANGELOG / CHEATSHEET / BACKLOG / handoff-doc cleanup → Task 7
- ✅ `tag-look` deferral note → Task 8 Step 4
- ✅ Spec's "no auto-fallback in install logic" guidance → Task 2 stops loudly on failure rather than falling back to clone
- ✅ Spec's safety note about not committing unrelated work → reiterated in plan header + explicit `git add` paths everywhere

**Placeholder scan:**
- The CHANGELOG entry has `<BASELINE_MEAN>`, `<POST_MEAN>`, `<DELTA>` placeholders, but Task 7 Step 1 explicitly instructs the engineer to replace them with the numbers captured in Task 5 Step 3. Intentional — these are runtime-measured values, not gaps.
- No "TBD", no "implement later", no "add error handling" hand-waves.

**Type / signature consistency:**
- `zsh/welcome.zsh` content is identical wherever it appears (Task 3 Step 1 and the fallback diff in Task 5 Step 2).
- `.zshrc` source-line position is consistent (between `functions.zsh` and `prompt.zsh`).
- `bootstrap.sh` insertion point is named by anchor lines, not line numbers, so unrelated edits to bootstrap.sh won't break the instruction.
- Brew tap name `acxz/pokemon-colorscripts` appears consistently in Tasks 2, 6, and the CHANGELOG entry.

No fixes needed.

---

## Execution Handoff

Plan complete and saved to `docs/superpowers/plans/2026-05-15-pokemon-colorscripts.md`. Two execution options:

1. **Subagent-Driven (recommended)** — I dispatch a fresh subagent per task, review between tasks, fast iteration
2. **Inline Execution** — Execute tasks in this session using executing-plans, batch execution with checkpoints

Which approach?
