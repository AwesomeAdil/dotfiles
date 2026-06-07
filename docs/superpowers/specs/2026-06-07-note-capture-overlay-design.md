# note-capture — a themed quick-capture overlay → Obsidian

A native, themed, **floating capture box** for jotting your own ideas
straight into your Obsidian vault. Press a keybind → a Macchiato-tinted
card appears, focused and ready → type a note → pick a destination
folder → it's written into the vault as a markdown file, and you stay in
whatever you were doing.

This is the **input** sibling to the read-only `doc-overlay` reader. The
reader renders what *Claude* writes; this captures what *you* write. It
is its own tool, not an extension of the reader (text input vs.
read-only are different surfaces), but it clones the **same window shell
as the `⌥W` wallpaper picker** (`bin/wallpaper-picker.swift`) and reuses
its proven **two-step pattern** — there: pick a file → choose a palette;
here: **type a note → choose a folder**.

This spec covers **v1** only. Deferred items are listed at the end.

## Goal

You have an idea → press `alt-n` → a small floating card appears, text
cursor already blinking → you type → `⌘↵` advances to a folder picker →
you fuzzy-filter to the right folder (Work, a project, a book you're
reading, Misc, To-do) → `⏎` → the note is written into that folder in
your vault → focus returns to where you were. `esc` at any point backs
out without writing.

Same window mechanism as the wallpaper picker (borderless, floating,
palette-tinted, keyboard-driven), so there is no terminal wrapper and no
AeroSpace float rule needed.

## Non-goals

- **Not an extension of `doc-overlay`.** That reader is read-only;
  capture needs free-text input. Separate tool, shared window shell.
- **Not a Claude surface.** These notes are **user-authored**. Claude
  does not invoke `note-capture`. (Claude *summarizing* already-jotted
  notes is a separate, deferred backlog-F thread.)
- **Not tag-based.** Organization is by **folder routing** (the chosen
  destination), not by frontmatter tags. (Tags can be added later by
  hand in Obsidian.)
- **No `obsidian://` round-trip.** The note is written **directly to the
  filesystem**, which works whether Obsidian is open or closed, needs no
  community plugin, and never steals focus. (Optionally opening the new
  note in Obsidian is deferred.)
- **Not Obsidian-flavored rendering.** Callouts / Mermaid in the
  `doc-overlay` reader are a separate backlog-F thread, explicitly out of
  scope here.
- **Not a launcher feature (yet).** It ships standalone with its own
  keybind. When the launcher (`bin/launcher`, Stage-4 backlog) is built,
  it gains a one-line `CUSTOM` row that calls this same tool — additive,
  no rework.

## Decision: clone the wallpaper-picker shell, two-step like its add flow

The wallpaper picker already proves the exact window we want on this
machine — borderless, floating, palette-tinted, keyboard-driven — and
its **add flow is already a two-step SwiftUI sequence** (pick a file,
then choose a palette via an in-overlay chooser that pre-highlights a
default). Capture is the same shape with the steps swapped: compose text,
then choose a folder. We clone that shell.

| Option | Verdict |
|---|---|
| Swift shell + SwiftUI two-step (chosen) | Same window as `⌥W`; the add flow's compose→choose skeleton maps 1:1 onto type→file; native text editing; palette-tinted; zero new deps. |
| `choose` overlay (like the palette picker) | `choose` is a *selector*, not a text field — cannot capture free text. Usable only for the folder step, not compose. Rejected. |
| `doc-overlay` + a text input | The reader is read-only by design; bolting an editor on muddies a clean tool. Rejected — separate tool instead. |

The binary stays small — window + two SwiftUI views + a direct file
write. No web assets (unlike `doc-overlay`, this needs no markdown
rendering).

## Components

### 1. `bin/note-capture` — shell wrapper (near-clone of `bin/doc-overlay`)

- Export a minimal PATH (`~/.local/bin`, `/opt/homebrew/bin`) so the
  launch env (AeroSpace / hook) resolves the binary and `swap-palette`.
- Set `VAULT` (a constant near the top of the file — rarely changes):
  `VAULT="$HOME/Documents/obsidian"`.
- Resolve `$DOTFILES`; export `NOTE_FOLDERS_FILE="$DOTFILES/note-capture/folders"`.
- Export `STATE` (same convention as the `doc-overlay` wrapper) so the
  binary can persist the last-used folder to `$STATE/note-capture/last`.
- Source the current palette (`swap-palette --current`, falling back to
  `macchiato`) and export the `NOTE_*` color contract (below).
- `exec note-capture-bin`.

### 2. `bin/note-capture.swift` → compiled to `~/.local/bin/note-capture-bin`

Borrows the window/keyboard/two-step scaffolding from
`wallpaper-picker.swift`:

- Build a **borderless, rounded, floating** card (`.floating` level,
  centered on open, ~560pt wide). The card **takes focus on open** (an
  activating panel) so the text cursor is live immediately — this is the
  one deliberate difference from the wallpaper picker, which is a
  non-activating panel.
- **Mode `.compose`** — a multi-line text editor (SwiftUI `TextEditor`)
  filling the card, with a themed placeholder ("jot a note…"). The
  **first line becomes the note title**; subsequent lines are the body
  (no separate title field). A footer hint: `⌘↵ file · esc cancel`.
- **Mode `.chooseFolder`** — the folder list, read from
  `NOTE_FOLDERS_FILE`, shown as a **fuzzy-filterable** list (type to
  narrow, `↑↓` move, `⏎` save, `esc` back to compose). Pre-highlights the
  **last-used** folder (persisted to state, below), so the common path is
  *type → ⌘↵ → ⏎*.
- **Write** — on confirm, resolve `VAULT/<folder>`, create it if missing
  (`createDirectory withIntermediateDirectories`), derive the filename
  from the title, and write the file in-process (the GUI holds the
  file-access grant, as the picker's import does). De-dupe on name
  collision. Then terminate.
- **Does not auto-dismiss on focus loss.** Unlike the wallpaper picker
  (which closes on blur to avoid a stranded borderless panel), a
  half-typed note must survive a glance away. Dismiss is explicit: write
  or `esc`. (The picker's `FocusWatcher` blur-to-close is intentionally
  *not* carried over.)

### 3. `note-capture/folders` — the editable destination list (the part you tweak)

A version-controlled, newline-delimited list of vault-relative folders,
`#` for comments. Nested paths allowed. Seeded:

```
# Capture destinations — one vault-relative path per line.
# Missing folders are created on first save. Nested paths are fine.
Work
Projects
Reading
Misc
To-do
```

Adding a specific project or book is a one-line edit (e.g.
`Projects/Dotfiles`, `Reading/SICP`). This is the "tunable knobs"
surface; no recompile needed.

## Repo layout

| File | Change |
|---|---|
| `bin/note-capture` | New wrapper (PATH + `VAULT` + palette → `NOTE_*` env). |
| `bin/note-capture.swift` | New window + two-step SwiftUI card + file write. |
| `note-capture/folders` | New editable destination list (seeded). |
| `install.sh` | chmod + symlink `bin/note-capture` + `swiftc` compile to `note-capture-bin` (mirrors the `doc-overlay` block). |
| `aerospace/aerospace.toml` | `alt-n` binding. |
| `docs/keymap.md` | Document `alt-n` → note-capture. |
| `CHEATSHEET.md` | Add the `alt-n` shortcut. |

No new external dependencies (`swiftc` already used by the pickers;
nothing vendored).

## Data flow

```
alt-n ─► aerospace exec-and-forget ─► note-capture (wrapper)
        │
   wrapper: PATH + VAULT + source palette → NOTE_* env + NOTE_FOLDERS_FILE
        │
   note-capture-bin: themed floating card, focused
        │
   ┌────────────── mode .compose ──────────────┐
   type note  ·  ⌘↵ → file  ·  esc → (esc again to discard) cancel
        │
   ┌──────────── mode .chooseFolder ────────────┐
   read NOTE_FOLDERS_FILE · type to filter · ↑↓ move
   ⏎ → write   ·   esc → back to compose
        │
   write VAULT/<folder>/<Title>.md  (folder created if missing,
        frontmatter `created:`, de-dupe on collision)
        │
   terminate → focus returns to where you were
```

## What lands in the vault

For folder `Work` and a note whose first line is
"Follow up with finance on the dbt model":

```
~/Documents/obsidian/Work/Follow up with finance on the dbt model.md
```
```markdown
---
created: 2026-06-07 14:32
---
Follow up with finance on the dbt model
<any further lines you typed>
```

- **Filename = the title (first line)** — Obsidian-native, spaces kept,
  so the file *is* the title with no extra `# H1`. Sanitized only for
  filesystem-illegal characters (`/`, `:`); whitespace trimmed.
- **Collision** → append ` 1`, ` 2`, … (mirrors the picker's
  `importImage` de-dupe).
- **Empty first line** (started in the body, or whitespace only) →
  fallback name `Note YYYY-MM-DD HHMM.md`.
- **Frontmatter is minimal** — just `created`. No tags (organization is
  by folder).
- **Last-used folder** is persisted by the binary to
  `$STATE/note-capture/last` and pre-highlighted next launch.

## Theming — palette-aware for free

The wrapper sources the active palette exactly like the `doc-overlay` and
wallpaper wrappers, so the card re-tints on `swap-palette` with no extra
work. The env contract (named palette color → env var → Macchiato
default):

| Env var       | Palette color | Default  |
|---------------|---------------|----------|
| `NOTE_BG`     | BASE          | 24273a   |
| `NOTE_PANEL`  | MANTLE        | 1e2030   |
| `NOTE_BORDER` | SURFACE0      | 363a4f   |
| `NOTE_TEXT`   | TEXT          | cad3f5   |
| `NOTE_BODY`   | SUBTEXT0      | a5adcb   |
| `NOTE_ACCENT` | MAUVE         | c6a0f6   |
| `NOTE_SEL`    | SURFACE0      | 363a4f   |

Swift reads these from the environment with hardcoded Macchiato
fallbacks (same `hexColor(env ?? default)` pattern as
`wallpaper-picker.swift`).

## Keybind

`alt-n` ("note"; currently unbound) in `aerospace/aerospace.toml`:

```
alt-n = 'exec-and-forget /Users/dillards/.local/bin/note-capture'
```

Sits alongside `alt-t` (palette), `⌥W` (wallpaper), `alt-g` (doc reader).
No float rule needed — the card floats its own window.

## Edge cases / safety

- **esc with text in compose** — first `esc` shows a "esc again to
  discard" hint; second `esc` cancels. A single stray keystroke never
  destroys an in-progress note.
- **Empty note** — confirming with no text (or whitespace only) writes
  nothing and closes (no empty files).
- **Folder list missing / empty** — fall back to a built-in default list
  (`Misc` at minimum) so capture still works; the card notes the missing
  file.
- **Folder doesn't exist on disk** — created on first save
  (`withIntermediateDirectories`), including nested paths.
- **Filename collision** — numeric suffix, never overwrites an existing
  note.
- **Illegal filename characters** — `/` and `:` sanitized out of the
  title before it becomes a filename; the body keeps the original text.
- **Vault path missing** — if `VAULT` doesn't resolve to a directory,
  render a themed error line and exit cleanly (no silent write to a
  surprise location).
- **No palette / `swap-palette` absent** — wrapper falls back to
  `macchiato` (same guard as the other wrappers).
- **`swiftc` absent** — `install.sh` skips the compile with a warning,
  exactly like the wallpaper / doc-overlay pickers; the command is simply
  unavailable until a machine with `swiftc` runs install.
- **Focus loss mid-compose** — the card stays (does **not** close on
  blur), so your text is never lost to a stray Space switch or
  notification.

## Verification

1. `note-capture` from a shell → focused floating card; cursor live;
   typing appears immediately.
2. Type "Test capture from note-capture", `⌘↵` → folder list appears,
   fuzzy-filter works (`wo` narrows to `Work`), `⏎` →
   `~/Documents/obsidian/Work/Test capture from note-capture.md` exists
   with `created:` frontmatter and the typed text.
3. Multi-line note → first line is the filename/title; remaining lines
   are in the body.
4. Capture the same title twice → second file gets a ` 1` suffix; the
   first is untouched.
5. Pick a nested folder (`Reading/SICP` after adding it to the list) →
   the nested folders are created and the note lands there.
6. `esc` with text → "esc again to discard" hint; second `esc` → closes,
   nothing written. `esc` with empty compose → closes immediately.
7. Last-used folder is pre-highlighted on the next launch.
8. `alt-n` fires the card globally (from any focused app); after writing,
   focus returns to the prior app.
9. `swap-palette mocha` then re-run → card re-tints to Mocha;
   `swap-palette macchiato` to restore.
10. Add a temporary bogus `VAULT` → themed error, clean exit, no stray
    file. Restore.
11. Fresh `./install.sh` → compiles `note-capture-bin`, symlinks
    `note-capture` (mirrors the doc-overlay block).

## Deferred enhancements

- **Open in Obsidian after write** — optional `obsidian://open?...` (or
  `…/file=`) so a capture can jump you into the note when wanted; off by
  default to preserve the no-focus-steal behavior.
- **Per-folder note style** — e.g. a `To-do` destination that writes
  notes as `- [ ]` task lines, or appends to a single tasks file instead
  of one-file-per-note.
- **Optional tags** — derive a frontmatter tag from the folder, or a
  quick tag field, for users who want both folder + tag.
- **Append mode** — append to a daily note or a rolling `Inbox.md` as an
  alternative to one-file-per-note.
- **Launcher row** — once `bin/launcher` exists, a `CUSTOM["Note"]` entry
  pointing at this tool.
- **Title/body split control** — a dedicated title field, or a toggle for
  "first line is body, auto-name by timestamp".

## BACKLOG note

On completion, update **BACKLOG entry F** (doc-overlay roadmap): mark the
"Personal notes → Obsidian" roadmap item as shipped, pointing at
`bin/note-capture` + this spec, and note that the doc-overlay
Obsidian-flavored rendering (callouts/Mermaid) and "Claude summarizes
notes" remain as the open follow-on threads. Also reconcile the Stage-4
launcher item #4 ("Notes → Obsidian"): it is satisfied by this standalone
tool; the launcher just needs a `CUSTOM` row when it's built.
