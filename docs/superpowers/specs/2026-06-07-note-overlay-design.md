# note-overlay — a themed notes surface for Obsidian (capture · find · edit)

A native, themed, **floating notes surface** for your own Obsidian
vault. Press `alt-n` → a Macchiato-tinted card appears listing your
recent notes with a `+ New note` on top → jot a fresh note (filed into a
folder you pick) or open a recent one and edit it in place → `esc` and
you're back where you were.

This is the **read/write** sibling to the read-only `doc-overlay` reader.
The reader renders what *Claude* writes; `note-overlay` manages what
*you* write. It is its own tool, but it **clones the doc-overlay shell** —
`bin/doc-overlay.swift` + its `template.html` — so the card wears the
**exact same visual skin** as the reader: the WKWebView card, the
Macchiato tint, the stepped typography, the rounded chrome.

This spec covers **v1**. Deferred items are listed at the end.

## Goal

Press `alt-n` → a doc-overlay-style card opens to a **home list** (recent
notes, fuzzy-filterable, `+ New note` pinned on top):

- **Capture:** pick `+ New note` → type in a themed editor → `⌘↵` →
  fuzzy-pick a destination folder → `⏎` → the note is written into your
  vault → focus returns to where you were.
- **Find + edit:** type to filter the list → `⏎` on a note → it opens in
  the same themed editor, prefilled → edit → `⌘S` saves **in place** →
  back to where you were.

Same window mechanism as the doc-overlay reader (borderless, floating,
palette-tinted, focusable, keyboard-driven) — no terminal wrapper, no
AeroSpace float rule.

## Non-goals

- **Not an extension of `doc-overlay`.** That reader is read-only;
  this reads *and writes*. Separate tool, **shared shell**.
- **Not a Claude surface.** These notes are **user-authored**. Claude
  does not invoke `note-overlay`. (Claude *summarizing* notes is a
  separate, deferred backlog-F thread.)
- **Not a markdown renderer.** The editor is a *themed raw-text* surface
  — it looks like doc-overlay (same fonts/colors/card) but shows the raw
  file, not a live-rendered preview. No `markdown-it` is vendored for v1.
  (A render preview is deferred.)
- **Not content search.** Find filters by **filename/path**, not note
  contents — full-text search stays Obsidian's job. (Content search is
  deferred.)
- **No rename-on-edit.** Editing saves **in place** to the same path; the
  first-line-is-title rule applies only when *creating* a note, never
  when editing. Moving/renaming stays Obsidian's job.
- **No merge / conflict resolution.** Save is **last-write-wins** to the
  file. (Detecting an external change before overwriting is deferred.)
- **Not tag-based.** New notes are organized by **folder routing**, not
  frontmatter tags.
- **No `obsidian://` round-trip.** Notes are read/written **directly on
  the filesystem** — works whether Obsidian is open or closed, needs no
  community plugin, never steals focus.
- **Not a launcher feature (yet).** Ships standalone with its own
  keybind; when the launcher (`bin/launcher`, Stage-4 backlog) is built
  it gets a one-line `CUSTOM` row that calls this tool.

## Decision: clone the doc-overlay shell, three views in one template

The user wants the **doc-overlay visual quality** for this surface. The
doc-overlay reader already proves that card on this machine — borderless,
floating, palette-tinted, focusable, with a WKWebView whose
typography/CSS all live in an editable `template.html` (no recompile to
tweak visuals) and a `control` channel for JS→native messaging. We clone
that shell and host **three views** in the template: a **list**, a
**themed editor** (shared by capture + edit), and a **folder picker**.

| Option | Verdict |
|---|---|
| doc-overlay shell + 3 HTML views (chosen) | Matches the reader exactly (shared CSS/typography); focusable window already solved; visuals tweakable with no recompile; one `control` channel already exists. List/editor/folder are just views. |
| wallpaper-picker SwiftUI shell + `TextEditor` | A native text box won't match the doc-overlay skin the user asked for, and a list+editor+picker in SwiftUI is more code for a worse-matched look. Rejected. |
| `choose` overlay (palette-picker style) | A selector only — no free-text editing. Rejected. |

The binary stays small — window + WKWebView + `control` channel + a vault
scan + file read/write. All view logic/CSS lives in the web template, so
visual tweaks need **no recompile**.

## Views & navigation

The window opens to **list**. Mode transitions and filtering happen in JS
inside the template; only terminal actions (open a note, save new, save
edit, cancel) cross the bridge to native.

| View | What it is | Keys |
|---|---|---|
| **list** (entry) | `+ New note` pinned on top, then recent notes (recently-modified first), each showing title + relative time. Type to fuzzy-filter by name. | type filter · `↑↓` move · `⏎` select · `esc` close |
| **compose** (new) | Empty themed editor; first line = title. | type · `⌘↵` → folder · `esc` → list (esc-again if dirty) |
| **folder** | Fuzzy-filterable destination list (from `note-capture/folders`), pre-highlights last-used. | type filter · `↑↓` move · `⏎` write new · `esc` → compose |
| **edit** | Themed editor prefilled with the chosen note's **raw file**. | type · `⌘S`/`⌘↵` save in place · `esc` → list (esc-again if dirty) |

**Esc levels:** list → close · compose/edit → back to list (esc again to
discard when dirty) · folder → back to compose. A native title strip
(themed) shows the mode (`notes` / `new note` / the filename being
edited) and a `✕`.

## Components

### 1. `bin/note-overlay` — shell wrapper (near-clone of `bin/doc-overlay`)

- Export a minimal PATH (`~/.local/bin`, `/opt/homebrew/bin`) so the
  launch env (AeroSpace) resolves the binary and `swap-palette`.
- Set `VAULT="$HOME/Documents/obsidian"` (constant near the top — rarely
  changes).
- Resolve `$DOTFILES`; export `NOTE_ASSETS="$DOTFILES/bin/note-overlay-web"`
  (the WKWebView `baseURL`) and
  `NOTE_FOLDERS_FILE="$DOTFILES/note-overlay/folders"`.
- Export `STATE` (same convention as `doc-overlay`) so the binary can
  persist the last-used folder to `$STATE/note-overlay/last`.
- Source the active palette (`swap-palette --current`, falling back to
  `macchiato`) and export the `NOTE_*` color contract (below).
- `exec note-overlay-bin`.

### 2. `bin/note-overlay.swift` → compiled to `~/.local/bin/note-overlay-bin`

Borrows the window + WKWebView + control-channel scaffolding from
`doc-overlay.swift`:

- Build a **borderless, rounded, floating, focusable** card (`.floating`
  level, centered, ~600pt wide, comfortable height). Focusable on open so
  typing/navigation is live immediately. Themed title strip + `✕`.
- **Scan the vault** for notes: recurse `VAULT` for `*.md`, **excluding**
  `.obsidian`, `.omc`, `.trash`, `attachments`, any dotfolder, and any folder
  listed in `note-overlay/exclude` (`NOTE_EXCLUDE_FILE`); collect
  `{path (vault-relative), title (filename sans .md), mtime}`;
  sort by mtime desc. (FileManager enumeration, like the wallpaper
  picker's `scanItems`.)
- Load `template.html` (`baseURL = NOTE_ASSETS`); once loaded call
  `initNotes({notes, folders, theme, lastFolder})`.
- Register a `WKScriptMessageHandler` on the **`control`** channel; the
  template posts JSON:
  - `{action:"open", path}` → Swift reads that file and calls
    `openForEdit(path, content)` so the editor shows the raw text.
  - `{action:"saveNew", folder, text}` → write a **new** note (below).
  - `{action:"saveEdit", path, content}` → overwrite that file **in
    place**, verbatim (no rename).
  - `{action:"cancel"}` → close / terminate.
- **Write/persist** in-process (the GUI holds the file-access grant).
  `saveNew` resolves `VAULT/<folder>`, creates it if missing, derives the
  filename from the first line, de-dupes on collision, persists the
  chosen folder to `$STATE/note-overlay/last`. `saveEdit` writes the
  bytes back to `path`. Then terminate.
- **Does not auto-dismiss on focus loss** — same as doc-overlay, so a
  half-typed note or edit survives a glance away. Dismiss is explicit.

### 3. `bin/note-overlay-web/template.html` — the themed surface (the part you tweak)

A self-contained HTML/CSS/JS template that **reuses the doc-overlay type
scale and theme contract**. Holds the three views (list, editor, folder)
and toggles them in JS:

- **list** — renders `+ New note` + the `notes` array (title + relative
  time); a text input fuzzy-filters by name; arrow/enter navigation;
  selecting `+ New note` → compose; selecting a note posts
  `{action:"open", path}`.
- **editor** — one component used for both compose (empty, `saveNew` via
  the folder step) and edit (prefilled by `openForEdit`, `saveEdit`
  directly). Themed placeholder, doc-overlay fonts/colors, footer hint
  per mode.
- **folder** — fuzzy list from `folders`, pre-highlights `lastFolder`,
  posts `{action:"saveNew", folder, text}` on `⏎`.
- `applyTheme(theme)` sets CSS custom properties from `NOTE_*`; `:root`
  Macchiato defaults cover any missing var (same as doc-overlay).

No `markdown-it` (no rendering in v1). The doc-overlay type-scale CSS is
carried in this template; factoring a stylesheet shared with doc-overlay
is a deferred cleanup (keeps the reader untouched for now).

### 4. `note-overlay/folders` — the editable destination list (new notes only)

A version-controlled, newline-delimited list of vault-relative folders,
`#` comments, nested paths allowed. Seeded:

```
# Destinations for NEW notes — one vault-relative path per line.
# Missing folders are created on first save. Nested paths are fine.
Work
Projects
Reading
Misc
To-do
```

Adding a specific project/book is a one-line edit (`Projects/Dotfiles`,
`Reading/SICP`). Tunable knobs; no recompile.

## Repo layout

| File | Change |
|---|---|
| `bin/note-overlay` | New wrapper (PATH + `VAULT` + `NOTE_ASSETS` + palette → `NOTE_*` env). |
| `bin/note-overlay.swift` | New window + WKWebView + vault scan + `control` channel + read/write. |
| `bin/note-overlay-web/template.html` | New list + editor + folder views (reuses doc-overlay type scale). |
| `note-overlay/folders` | New editable destination list (seeded). |
| `note-overlay/exclude` | New editable list of folders to hide from the recent/find list (seeded with `Reading Dashboard`). |
| `install.sh` | chmod + symlink `bin/note-overlay` + `swiftc` compile to `note-overlay-bin` (mirrors the `doc-overlay` block). |
| `aerospace/aerospace.toml` | `alt-n` binding. |
| `docs/keymap.md` | Document `alt-n` → note-overlay. |
| `CHEATSHEET.md` | Add the `alt-n` shortcut. |

No new external dependencies (`swiftc` already used by the pickers;
nothing vendored).

## Data flow

```
alt-n ─► aerospace exec-and-forget ─► note-overlay (wrapper)
        │  PATH + VAULT + NOTE_ASSETS + NOTE_FOLDERS_FILE + STATE
        │  + source palette → NOTE_* env
        │
   note-overlay-bin: scan VAULT for *.md (path,title,mtime, sorted)
        │  themed focusable card + WKWebView(template.html)
        │  initNotes({notes, folders, theme, lastFolder})
        │
   ┌──────────────── list (JS) ────────────────┐
   type filter · ↑↓ · ⏎
        ├── "+ New note" ─────────────► compose
        └── a note ─► post {open,path} ─► native reads file
                                          └► openForEdit(path,content) ─► edit
   compose:  type · ⌘↵ → folder · type filter · ⏎
                 └─► post {saveNew, folder, text} ─► native writes new file
   edit:     type · ⌘S
                 └─► post {saveEdit, path, content} ─► native overwrites in place
   esc:      compose/edit → list (esc again if dirty) · list → {cancel}
        │
   native: write / overwrite, persist last folder → terminate
        │
   focus returns to where you were
```

## New note: what lands in the vault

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

- **Filename = the title (first line)** — Obsidian-native, spaces kept.
  Sanitized only for filesystem-illegal characters (`/`, `:`); trimmed.
- **Collision** → append ` 1`, ` 2`, … (mirrors the picker's de-dupe).
- **Empty first line** → fallback name `Note YYYY-MM-DD HHMM.md`.
- **Frontmatter** is minimal — just `created`. No tags.
- **Last-used folder** persisted to `$STATE/note-overlay/last`,
  pre-highlighted next launch.

## Editing: save in place

- The editor opens the note's **raw file contents verbatim** (frontmatter
  included) and saves them back to the **same path** on `⌘S`/`⌘↵`.
- **No rename, no folder step** — an edit never moves or retitles the
  file, even if you change the first line. (Renaming/moving stays
  Obsidian's job; rename-aware edit is deferred.)
- **Last-write-wins** — the bytes in the editor overwrite the file. If
  Obsidian (or anything) changed the file after it was opened here, that
  change is overwritten. (Detecting an external modification before
  saving is deferred.)

## Find / recent list

- Source: all `*.md` under `VAULT` except (a) the system folders `.obsidian`,
  `.omc`, `.trash`, `attachments`, and dotfolders, and (b) any folder listed in
  the editable `note-overlay/exclude` file (vault-relative paths, `#` comments;
  seeded with `Reading Dashboard`, which holds ~169 of the vault's notes and
  would otherwise flood the list — those notes stay in the vault/Obsidian, just
  hidden here). ~175 files today — a trivial scan.
- Default order: **recently modified first** (mtime desc).
- Filter: fuzzy match on the **vault-relative path / filename** as you
  type (not contents).
- Rows show the title (filename sans `.md`) and a relative time
  (e.g. "2m", "yesterday").

## Theming — palette-aware for free

The wrapper sources the active palette like the `doc-overlay`/wallpaper
wrappers, so the card re-tints on `swap-palette` for free. Env contract
(palette color → env var → Macchiato default), mirroring doc-overlay:

| Env var       | Palette color | Default  |
|---------------|---------------|----------|
| `NOTE_BG`     | BASE          | 24273a   |
| `NOTE_PANEL`  | MANTLE        | 1e2030   |
| `NOTE_BORDER` | SURFACE0      | 363a4f   |
| `NOTE_TEXT`   | TEXT          | cad3f5   |
| `NOTE_BODY`   | SUBTEXT0      | a5adcb   |
| `NOTE_ACCENT` | MAUVE         | c6a0f6   |
| `NOTE_SEL`    | SURFACE0      | 363a4f   |

Swift passes `NOTE_*` to `applyTheme(theme)`, which sets the matching CSS
custom properties; `:root` Macchiato defaults cover any missing var.

## Keybind

`alt-n` ("note"; currently unbound) in `aerospace/aerospace.toml`:

```
alt-n = 'exec-and-forget /Users/dillards/.local/bin/note-overlay'
```

Sits alongside `alt-t` (palette), `⌥W` (wallpaper), `alt-g` (doc reader).
No float rule — the card floats its own window.

## Edge cases / safety

- **esc with unsaved text** (compose or edit) — first `esc` shows an "esc
  again to discard" hint; second `esc` posts `{cancel}` (or returns to
  list). A stray keystroke never destroys work.
- **Empty new note** — confirming with no text writes nothing, returns to
  list (no empty files).
- **Folder list missing/empty** — fall back to a built-in default
  (`Misc`) so capture still works; the card notes the missing file.
- **Folder doesn't exist** — created on first save
  (`withIntermediateDirectories`), nested paths included.
- **Filename collision** (new) — numeric suffix; never overwrites.
- **Illegal filename characters** (new) — `/`, `:` sanitized from the
  title; the body keeps the original text.
- **Edit of a moved/deleted note** — if `{open,path}`'s file no longer
  exists, show a themed error and return to list (re-scan).
- **External modification before saveEdit** — v1 is last-write-wins (see
  Editing); documented, not guarded, in v1.
- **Vault path missing** — if `VAULT` isn't a directory, the template
  shows a themed error and the binary exits cleanly (no surprise writes).
- **Large/odd files** — only `*.md` are listed; binary/huge files are not
  in scope.
- **No palette / `swap-palette` absent** — wrapper falls back to
  `macchiato`.
- **`swiftc` absent** — `install.sh` skips the compile with a warning,
  like the other pickers; the command is unavailable until a machine with
  `swiftc` runs install.
- **Plain-text safety** — the editor treats note text as plain text (no
  markdown rendering), so there is no script-injection surface from note
  contents; only the four `control` actions cross the bridge.
- **Focus loss mid-edit** — the card stays (no blur-close), so work is
  never lost to a Space switch or notification.

## Verification

1. `note-overlay` → doc-overlay-style focusable card opens to the **list**:
   `+ New note` on top, recent notes below with relative times; fonts/tint
   match the reader.
2. Type a few letters → list fuzzy-filters by name; `↑↓`/`⏎` navigate.
3. `+ New note` → empty editor; type "Test note from note-overlay",
   `⌘↵` → folder view (fuzzy: `wo` → `Work`), `⏎` →
   `~/Documents/obsidian/Work/Test note from note-overlay.md` exists with
   `created:` frontmatter and the text. First line = filename/title.
4. Re-open `note-overlay` → the just-created note appears at/near the top
   of the list (recent-first).
5. `⏎` on that note → editor opens with its **raw contents**; change a
   line, `⌘S` → the file on disk reflects the edit, **same path** (no new
   file, no rename), frontmatter intact.
6. Create the same title twice → second new file gets a ` 1` suffix; the
   first untouched.
7. Add `Reading/SICP` to `note-overlay/folders`, capture into it → nested
   folders created, note lands there.
8. `esc` with unsaved text → "esc again" hint; second `esc` → back to
   list / closes, nothing written. `esc` on the list → closes.
9. Last-used folder pre-highlighted on next capture.
10. `alt-n` fires globally; after save, focus returns to the prior app.
11. `swap-palette mocha` then re-run → card re-tints to Mocha; matches a
    doc-overlay card under the same palette; `swap-palette macchiato` to
    restore.
12. Temporary bogus `VAULT` → themed error, clean exit, no stray file.
13. Fresh `./install.sh` → compiles `note-overlay-bin`, symlinks
    `note-overlay` (mirrors the doc-overlay block).

## Deferred enhancements

- **Render preview** — vendor `markdown-it` (like doc-overlay) + an
  edit ⇄ preview toggle (or live split) to see the note rendered in the
  doc-overlay style.
- **Content search** — filter the list by note *contents*, not just name.
- **Detect external change** — before `saveEdit`, compare mtime and warn
  if the file changed since it was opened (avoid clobbering Obsidian
  edits).
- **Rename-aware edit / move** — let an edit retitle (rename the file) or
  move it to another folder.
- **New-note from filter** — when the list filter has no match, offer
  "+ New note: <filter>" that prefills the title.
- **Shared stylesheet** — factor the doc-overlay type scale into one CSS
  file imported by both the reader and this template.
- **Open in Obsidian** — optional `obsidian://open?…` to jump into a note.
- **Per-folder note style** — e.g. `To-do` writes `- [ ]` task lines.
- **Optional tags** — derive a frontmatter tag from the folder.
- **Launcher row** — once `bin/launcher` exists, a `CUSTOM["Notes"]`
  entry pointing at this tool.

## BACKLOG note

On completion, update **BACKLOG entry F** (doc-overlay roadmap): mark the
"Personal notes → Obsidian" roadmap item as shipped (note it grew into a
capture + find + edit surface, `bin/note-overlay` + this spec), and note
that doc-overlay Obsidian-flavored rendering (callouts/Mermaid) and
"Claude summarizes notes" remain open follow-on threads. Also reconcile
Stage-4 launcher item #4 ("Notes → Obsidian"): satisfied by this
standalone tool; the launcher just needs a `CUSTOM` row when built.
