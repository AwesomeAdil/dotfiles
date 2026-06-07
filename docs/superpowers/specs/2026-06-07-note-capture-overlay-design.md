# note-capture — a themed quick-capture overlay → Obsidian

A native, themed, **floating capture box** for jotting your own ideas
straight into your Obsidian vault. Press a keybind → a Macchiato-tinted
card appears, focused and ready → type a note → pick a destination
folder → it's written into the vault as a markdown file, and you stay in
whatever you were doing.

This is the **input** sibling to the read-only `doc-overlay` reader. The
reader renders what *Claude* writes; this captures what *you* write. It
is its own tool, not an extension of the reader (text input vs.
read-only are different jobs), but it **clones the doc-overlay shell** —
`bin/doc-overlay.swift` + its `template.html` — so the capture card wears
the **exact same visual skin** as the reader: the WKWebView card, the
Macchiato tint, the stepped typography, the rounded chrome. It keeps the
**two-step pattern** proven by the wallpaper picker's add flow — there:
pick a file → choose a palette; here: **type a note → choose a folder** —
but renders both steps in the doc-overlay HTML/CSS surface.

This spec covers **v1** only. Deferred items are listed at the end.

## Goal

You have an idea → press `alt-n` → a doc-overlay-style card appears, text
cursor already blinking in a themed editor → you type → `⌘↵` advances to
a folder picker (same themed surface) → you fuzzy-filter to the right
folder (Work, a project, a book you're reading, Misc, To-do) → `⏎` → the
note is written into that folder in your vault → focus returns to where
you were. `esc` backs out without writing.

Same window mechanism as the doc-overlay reader (borderless, floating,
palette-tinted, focusable, keyboard-driven), so there is no terminal
wrapper and no AeroSpace float rule needed.

## Non-goals

- **Not an extension of `doc-overlay`.** That reader is read-only;
  capture needs free-text input. Separate tool, **shared shell**.
- **Not a Claude surface.** These notes are **user-authored**. Claude
  does not invoke `note-capture`. (Claude *summarizing* already-jotted
  notes is a separate, deferred backlog-F thread.)
- **Not a markdown renderer.** The compose surface is a *themed raw-text
  editor* — it looks like doc-overlay (same fonts/colors/card) but it is
  an input field, not a live-rendered preview. No `markdown-it` is
  vendored for v1. (A render preview is a deferred enhancement.)
- **Not tag-based.** Organization is by **folder routing** (the chosen
  destination), not by frontmatter tags. (Tags can be added later by
  hand in Obsidian.)
- **No `obsidian://` round-trip.** The note is written **directly to the
  filesystem**, which works whether Obsidian is open or closed, needs no
  community plugin, and never steals focus. (Optionally opening the new
  note in Obsidian is deferred.)
- **Not a launcher feature (yet).** It ships standalone with its own
  keybind. When the launcher (`bin/launcher`, Stage-4 backlog) is built,
  it gains a one-line `CUSTOM` row that calls this same tool — additive,
  no rework.

## Decision: clone the doc-overlay shell, swap the read-only view for a themed editor

The user explicitly wants the **doc-overlay visual quality** for the
capture surface. The doc-overlay reader already proves exactly that card
on this machine — borderless, floating, palette-tinted, focusable, with a
WKWebView whose typography/CSS all live in an editable `template.html` (no
recompile to tweak visuals). We clone that shell and replace the
read-only rendered view with a **themed editor** in the same template,
plus a **themed folder-picker** mode.

| Option | Verdict |
|---|---|
| doc-overlay shell + themed HTML editor (chosen) | Matches the reader's look exactly (shared CSS/typography), focusable window already solved, visual tweaks need no recompile, control channel already exists for JS→native messaging. Two modes (compose, choose-folder) are just two views in one template. |
| wallpaper-picker SwiftUI shell + `TextEditor` | A *native* text box; lighter, but a plain SwiftUI field will **not** match the doc-overlay typography/skin the user asked for. Rejected. |
| `choose` overlay (like the palette picker) | `choose` is a *selector*, not a text field — cannot capture free text. Usable only for the folder step, not compose. Rejected. |

The binary stays small — window + WKWebView + a `control` channel + a
direct file write. All typography/CSS/editor behavior lives in the web
template, so visual tweaks need **no recompile** (same property the user
liked about doc-overlay).

## Components

### 1. `bin/note-capture` — shell wrapper (near-clone of `bin/doc-overlay`)

- Export a minimal PATH (`~/.local/bin`, `/opt/homebrew/bin`) so the
  launch env (AeroSpace / hook) resolves the binary and `swap-palette`.
- Set `VAULT` (a constant near the top of the file — rarely changes):
  `VAULT="$HOME/Documents/obsidian"`.
- Resolve `$DOTFILES`; export `NOTE_ASSETS="$DOTFILES/bin/note-capture-web"`
  (the WKWebView `baseURL`) and
  `NOTE_FOLDERS_FILE="$DOTFILES/note-capture/folders"`.
- Export `STATE` (same convention as the `doc-overlay` wrapper) so the
  binary can persist the last-used folder to `$STATE/note-capture/last`.
- Source the current palette (`swap-palette --current`, falling back to
  `macchiato`) and export the `NOTE_*` color contract (below).
- `exec note-capture-bin`.

### 2. `bin/note-capture.swift` → compiled to `~/.local/bin/note-capture-bin`

Borrows the window + WKWebView + control-channel scaffolding from
`doc-overlay.swift`:

- Build a **borderless, rounded, floating, focusable** card (`.floating`
  level, centered on open, ~560pt wide, height that fits the editor). It
  **takes focus on open** so the text cursor is live immediately
  (doc-overlay already makes its window focusable; capture relies on it).
  A small native title strip themed from the `NOTE_*` env shows `note`
  and a `✕`.
- Fill it with a `WKWebView` that loads `template.html`
  (`baseURL = NOTE_ASSETS`), then calls `initCapture(folders, theme,
  lastFolder)` once loaded — passing the parsed folder list, the
  `NOTE_*` theme, and the last-used folder to pre-highlight.
- Register a `WKScriptMessageHandler` on a **`control`** channel. The
  template posts JSON messages:
  - `{action:"save", folder:"<rel path>", text:"<note>"}` → Swift writes
    the file (below) and terminates.
  - `{action:"cancel"}` → Swift closes / terminates.
  (Mode transitions — compose ⇄ choose-folder, fuzzy-filter, the
  esc-twice-to-discard guard — happen **inside the template** in JS; only
  the terminal `save`/`cancel` cross to native.)
- **Write** — on `save`, resolve `VAULT/<folder>`, create it if missing
  (`createDirectory withIntermediateDirectories`), derive the filename
  from the note's first line, write the file in-process (the GUI holds
  the file-access grant, as the picker's import does), de-dupe on name
  collision, persist the chosen folder to `$STATE/note-capture/last`,
  then terminate.
- **Does not auto-dismiss on focus loss** — same as doc-overlay (a normal
  closable window), so a half-typed note survives a glance away. Dismiss
  is explicit: `save` or `esc`/`✕`.

### 3. `bin/note-capture-web/template.html` — the themed surface (the part you tweak)

A self-contained HTML/CSS/JS template that **reuses the doc-overlay type
scale and theme contract** so the card matches the reader. Two views,
toggled in JS:

- **Compose view** — a full-card editor (a styled `<textarea>` or
  `contenteditable`) with a themed placeholder ("jot a note…"), the
  doc-overlay fonts/colors/tint, and a footer hint `⌘↵ file · esc
  cancel`. The **first line becomes the note title**; the rest is the
  body. `⌘↵` → choose-folder view. `esc` → cancel (if there's text,
  **esc again to discard**).
- **Choose-folder view** — a **fuzzy-filterable** list built from the
  `folders` passed by Swift (type to narrow, `↑↓` move, `⏎` →
  `save`, `esc` → back to compose). Pre-highlights `lastFolder`, so the
  common path is *type → ⌘↵ → ⏎*.
- `applyTheme(theme)` sets CSS custom properties from `NOTE_*`; the
  `:root` Macchiato defaults cover any missing var (same mechanism as
  doc-overlay).

No `markdown-it` (no rendering in v1). The doc-overlay type-scale CSS is
carried in this template; factoring a stylesheet shared with doc-overlay
is a deferred cleanup (keeps the reader untouched for now).

### 4. `note-capture/folders` — the editable destination list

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
| `bin/note-capture` | New wrapper (PATH + `VAULT` + `NOTE_ASSETS` + palette → `NOTE_*` env). |
| `bin/note-capture.swift` | New window + WKWebView + `control` channel + file write. |
| `bin/note-capture-web/template.html` | New themed editor + folder-picker surface (reuses doc-overlay type scale). |
| `note-capture/folders` | New editable destination list (seeded). |
| `install.sh` | chmod + symlink `bin/note-capture` + `swiftc` compile to `note-capture-bin` (mirrors the `doc-overlay` block). |
| `aerospace/aerospace.toml` | `alt-n` binding. |
| `docs/keymap.md` | Document `alt-n` → note-capture. |
| `CHEATSHEET.md` | Add the `alt-n` shortcut. |

No new external dependencies (`swiftc` already used by the pickers;
nothing vendored — no `markdown-it` for v1).

## Data flow

```
alt-n ─► aerospace exec-and-forget ─► note-capture (wrapper)
        │
   wrapper: PATH + VAULT + NOTE_ASSETS + NOTE_FOLDERS_FILE + STATE
            + source palette → NOTE_* env
        │
   note-capture-bin: themed focusable card + WKWebView(template.html)
        │  initCapture(folders, theme, lastFolder)
        │
   ┌──────────── compose view (JS) ────────────┐
   type note  ·  ⌘↵ → choose-folder
   esc → (esc again to discard) post {cancel}
        │
   ┌──────── choose-folder view (JS) ───────────┐
   type to filter · ↑↓ move · esc → back to compose
   ⏎ → post {save, folder, text}  ──► native
        │
   Swift: write VAULT/<folder>/<Title>.md  (folder created if missing,
          frontmatter `created:`, de-dupe), save last folder → terminate
        │
   focus returns to where you were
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
default) mirrors doc-overlay's:

| Env var       | Palette color | Default  |
|---------------|---------------|----------|
| `NOTE_BG`     | BASE          | 24273a   |
| `NOTE_PANEL`  | MANTLE        | 1e2030   |
| `NOTE_BORDER` | SURFACE0      | 363a4f   |
| `NOTE_TEXT`   | TEXT          | cad3f5   |
| `NOTE_BODY`   | SUBTEXT0      | a5adcb   |
| `NOTE_ACCENT` | MAUVE         | c6a0f6   |
| `NOTE_SEL`    | SURFACE0      | 363a4f   |

Swift passes the collected `NOTE_*` values to `applyTheme(theme)`, which
sets the matching CSS custom properties; the `:root` Macchiato defaults
cover any missing var.

## Keybind

`alt-n` ("note"; currently unbound) in `aerospace/aerospace.toml`:

```
alt-n = 'exec-and-forget /Users/dillards/.local/bin/note-capture'
```

Sits alongside `alt-t` (palette), `⌥W` (wallpaper), `alt-g` (doc reader).
No float rule needed — the card floats its own window.

## Edge cases / safety

- **esc with text in compose** — first `esc` shows a "esc again to
  discard" hint; second `esc` posts `{cancel}`. A single stray keystroke
  never destroys an in-progress note.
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
  the template shows a themed error and the binary exits cleanly (no
  silent write to a surprise location).
- **No palette / `swap-palette` absent** — wrapper falls back to
  `macchiato` (same guard as the other wrappers).
- **`swiftc` absent** — `install.sh` skips the compile with a warning,
  exactly like the wallpaper / doc-overlay pickers; the command is simply
  unavailable until a machine with `swiftc` runs install.
- **Raw HTML / script in the note text** — the editor handles user text
  as plain text (no markdown rendering in v1), so there is no injection
  surface from what's typed; only `save`/`cancel` cross the bridge.
- **Focus loss mid-compose** — the card stays (does **not** close on
  blur), so your text is never lost to a stray Space switch or
  notification.

## Verification

1. `note-capture` from a shell → a doc-overlay-style focusable card;
   cursor live in the editor; typing appears immediately; fonts/tint
   match the reader.
2. Type "Test capture from note-capture", `⌘↵` → folder view appears in
   the same themed surface, fuzzy-filter works (`wo` narrows to `Work`),
   `⏎` → `~/Documents/obsidian/Work/Test capture from note-capture.md`
   exists with `created:` frontmatter and the typed text.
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
   `swap-palette macchiato` to restore. Visually matches a doc-overlay
   card under the same palette.
10. Add a temporary bogus `VAULT` → themed error, clean exit, no stray
    file. Restore.
11. Fresh `./install.sh` → compiles `note-capture-bin`, symlinks
    `note-capture` (mirrors the doc-overlay block).

## Deferred enhancements

- **Render preview** — vendor `markdown-it` (like doc-overlay) and add an
  edit ⇄ preview toggle (or live split) so you can see the note rendered
  in the doc-overlay style before filing.
- **Shared stylesheet** — factor the doc-overlay type scale into one CSS
  file imported by both the reader and the capture template (removes the
  duplicated CSS; deferred to keep the reader untouched now).
- **Open in Obsidian after write** — optional `obsidian://open?…` (or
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

## BACKLOG note

On completion, update **BACKLOG entry F** (doc-overlay roadmap): mark the
"Personal notes → Obsidian" roadmap item as shipped, pointing at
`bin/note-capture` + this spec, and note that the doc-overlay
Obsidian-flavored rendering (callouts/Mermaid) and "Claude summarizes
notes" remain as the open follow-on threads. Also reconcile the Stage-4
launcher item #4 ("Notes → Obsidian"): it is satisfied by this standalone
tool; the launcher just needs a `CUSTOM` row when it's built.
