# Doc overlay — a floating themed reader for Claude's docs

A native, themed, **floating reader** for the specs, implementation
plans, and explainers Claude writes. When a doc is ready, Claude runs
`doc-overlay <file.md>` and a Macchiato-tinted card floats on top so you
can glean the structure at a glance — stepped heading sizes, jump-to
section nav, copy-able code — instead of parsing the terminal scrollback
or hand-opening the `.md`.

Built on the **same window shell as the `⌥W` wallpaper picker**
(`bin/wallpaper-picker.swift`): a borderless, palette-tinted floating
panel. The one structural change is the contents — a `WKWebView`
rendering markdown, rather than a SwiftUI grid — because the asks
(differentiated heading typography, a section TOC, copy buttons, live
text scaling) are all trivial in HTML/CSS and painful elsewhere.

This spec covers **v1** only. Deferred items are listed at the end.

## Goal

Claude finishes a spec/plan → runs `doc-overlay <file>` → a small
floating card renders the markdown with a clear, **stepped** heading
hierarchy → you scroll/read, press `t` to jump between sections, ⌘+/⌘−
to resize the text, click to copy code → `esc` or `✕` to dismiss. The
card **persists** while you work in other windows so you can reference
it.

## Non-goals

- **Not auto-triggered by file writes.** Claude calls `doc-overlay`
  deliberately when a doc is *finished*, so nothing pops mid-draft or
  steals focus while Claude is still writing.
- **Not an editor.** Read-only. Editing stays in nvim; no handoff
  button in v1 (deferred).
- **Not a Markdown superset.** Renders headings, body, lists, tables,
  links, inline + block code. Raw embedded HTML is **not** executed
  (safety). Local images are deferred.
- **Not multi-doc aware.** Each invocation is its own window; no
  tabbing or single-instance IPC in v1.

## Decision: reuse the wallpaper-picker shell, swap contents for a WKWebView

The wallpaper picker already proves the exact window we want on this
machine — borderless, floating, palette-tinted, keyboard-driven — and
its wrapper already sources the current palette and exports colors as
env vars. We clone that shell and replace the SwiftUI grid with a
`WKWebView`.

| Option                        | Verdict                          |
|-------------------------------|----------------------------------|
| Swift shell + WKWebView       | **Chosen.** Native themed card;  |
|                               | all rich rendering in one        |
|                               | editable template; self-         |
|                               | contained (vendored markdown-it, |
|                               | no CDN/node).                    |
| Swift shell + `pandoc`        | Adds a runtime dep; pandoc HTML  |
|                               | needs wrangling for TOC/anchors. |
| `glow` in a floating terminal | No clickable TOC, no copy        |
|                               | buttons, font size = terminal    |
|                               | zoom, needs a float rule.        |
|                               | Rejected.                        |

The binary stays tiny — window + webview plumbing only. All
typography/CSS/JS lives in `template.html`, so visual tweaks need **no
recompile**.

## Components

### 1. `bin/doc-overlay` — shell wrapper (near-clone of `bin/wallpaper-picker`)

- Export a minimal PATH (`~/.local/bin`, `/opt/homebrew/bin`) so the
  launch env (AeroSpace / hook) resolves the binary and tools.
- Resolve `$DOTFILES`; export `DOC_ASSETS="$DOTFILES/bin/doc-overlay-web"`.
- Source the current palette (`swap-palette --current`, falling back to
  `macchiato`) and export the `DOC_*` color contract below.
- Record the shown path to `$STATE/doc-overlay/last` for `--last`.
- `exec doc-overlay-bin "$@"`.

`doc-overlay --last` re-opens the most recently shown doc.

### 2. `bin/doc-overlay.swift` → compiled to `~/.local/bin/doc-overlay-bin`

Borrows window/keyboard scaffolding from `wallpaper-picker.swift`:

- Parse the file-path arg (or `--last`); read the markdown. Missing/
  unreadable → render a themed error card, exit cleanly.
- Build a **persistent, focusable, movable** floating window: borderless
  rounded card at `.floating` level, centered on open, width ~680pt,
  height ~82% of screen. A **native title-bar strip** (themed from the
  same env colors) shows `spec · <filename>` on the left and a `✕` on
  the right; dragging it moves the window (`performDrag`).
- Fill the rest with a `WKWebView` that loads `template.html`
  (`baseURL = DOC_ASSETS`, so the vendored `markdown-it.min.js`
  resolves), then calls `renderDoc(markdown, meta)` and
  `applyTheme(theme)` once loaded.
- Register a `WKScriptMessageHandler` on a `control` channel: the
  template posts `"close"` (from `esc` or `✕`) → Swift closes the
  window / terminates.
- Unlike the wallpaper picker, it does **not** auto-dismiss on focus
  loss — it is a normal closable window (the `✕` is the always-clickable
  affordance that avoids the "stranded borderless panel" problem the
  picker had to work around).

### 3. `bin/doc-overlay-web/` — vendored web assets (the part you tweak)

- **`template.html`** — Macchiato-default `:root` CSS variables
  (overridden live by `applyTheme`), the **Generous** type scale, code
  blocks with a hover **copy** button, the **toggle TOC**, and key
  handlers (`t` toggle TOC, `⌘+`/`⌘-` scale, `esc` close). Renders with
  `markdown-it({ html: false, linkify: true })`.
- **`markdown-it.min.js`** — vendored, offline, no CDN.

## Repo layout

| File                              | Change               |
|-----------------------------------|----------------------|
| `bin/doc-overlay`                 | New wrapper.         |
| `bin/doc-overlay.swift`           | New window + webview.|
| `bin/doc-overlay-web/template.html`| New render+theme.   |
| `bin/doc-overlay-web/markdown-it.min.js`| New (vendored). |
| `install.sh`                      | chmod + symlink +    |
|                                   | `swiftc` compile.    |
| `aerospace/aerospace.toml`        | `--last` keybind.    |
| `docs/keymap.md`                  | Document the tool.   |
| `CHEATSHEET.md`                   | Add the shortcut.    |
| `.gitignore`                      | Ignore `.superpowers/`.|
| global Claude instructions        | Trigger note (below).|

No new external dependencies (`swiftc` already used by the picker;
`markdown-it` is vendored).

## Data flow

```
Claude finishes a spec/plan ─► doc-overlay <file.md>
        │
   wrapper: PATH + source palette → DOC_* env + DOC_ASSETS;
            record path to state/last
        │
   doc-overlay-bin: read file → themed window + native title bar
                    + WKWebView
        │
   template.html loads (vendored markdown-it)
        │  renderDoc(markdown, meta) ; applyTheme(theme)
        │
   you: scroll · ⌘± resize · t = jump-nav · click = copy code
        · esc / ✕ = close   (stays floating when you click away)
```

## Typography — the "Generous" scale

Stepped sizes so level is obvious at a glance. Font:
`JetBrainsMono Nerd Font` (matches the stack; body font is a one-line
CSS var if a proportional reading font is ever wanted — deferred).

| Element         | Size / weight        | Color (default)|
|-----------------|----------------------|----------------|
| eyebrow (kind)  | 12, 600, lowercase   | MAUVE c6a0f6   |
| h1 title        | 30, 800, lh 1.15     | TEXT cad3f5    |
| h2 section      | 21, 700              | BLUE 8aadf4    |
| h3 subsection   | 16.5, 600            | SAPPHIRE 7dc4e4|
| h4+             | 14, 600              | SUBTEXT a5adcb |
| body            | 15, lh 1.6           | SUBTEXT a5adcb |
| code block      | 13.5, lh 1.5         | GREEN a6da95   |
|                 |                      | on CRUST 181926|

`⌘+` / `⌘-` scales a single root multiplier, so the whole hierarchy
grows/shrinks together and the steps are preserved.

## Section nav (toggle TOC)

The doc reads **full width**. Pressing `t` (or a small `☰` in the
content header) reveals a jump-list built from the rendered `h1`–`h3`;
clicking a heading scrolls to it; `t` again hides it. Keeps the reading
column roomy while a long spec is still one keystroke from any section.

## Theming — palette-aware for free

The wrapper sources the active palette exactly like the wallpaper
wrapper, so the overlay re-tints on `swap-palette` with no extra work.
The env contract (named palette color → env var → CSS default):

| Env var       | Palette color | Default  |
|---------------|---------------|----------|
| `DOC_BG`      | BASE          | 24273a   |
| `DOC_PANEL`   | MANTLE        | 1e2030   |
| `DOC_CODE_BG` | CRUST         | 181926   |
| `DOC_BORDER`  | SURFACE0      | 363a4f   |
| `DOC_TEXT`    | TEXT          | cad3f5   |
| `DOC_BODY`    | SUBTEXT0      | a5adcb   |
| `DOC_H`       | BLUE          | 8aadf4   |
| `DOC_SUB`     | SAPPHIRE      | 7dc4e4   |
| `DOC_ACCENT`  | MAUVE         | c6a0f6   |
| `DOC_CODE`    | GREEN         | a6da95   |

Swift passes the collected `DOC_*` values to `applyTheme(theme)`, which
sets the matching CSS custom properties; the `:root` Macchiato defaults
cover any missing var.

## Trigger integration

`doc-overlay` installs to `~/.local/bin` (on PATH globally), so it runs
from any repo. The trigger is an instruction added to your **global
Claude instructions** so any session pops the overlay:

> When you finish writing a spec, an implementation plan, or a
> standalone explainer the user will read, run `doc-overlay <file>` to
> open it in the floating reader.

Because the global instructions are OMC-managed (an `omc update` could
overwrite them), the exact snippet is **also kept in this repo**
(`docs/keymap.md`) so it is trivial to re-apply. A one-line pointer also
goes in `dotfiles/CLAUDE.md`.

## Keybind

`doc-overlay --last` re-opens the most recently shown doc. Bind it in
`aerospace/aerospace.toml` to a currently-unbound key (intended:
`alt-r`, "read"; the exact key is confirmed against the live config at
implementation time). Sits alongside `alt-t` (palette) and `⌥W`
(wallpaper).

## Edge cases / safety

- **Missing / unreadable file** — themed error card, clean exit, no
  crash.
- **Raw HTML in the doc** — not executed (`html: false`); no script
  injection from generated content.
- **Long code lines** — block scrolls horizontally; **copy** still
  yields the full text.
- **No palette / `swap-palette` absent** — wrapper falls back to
  `macchiato` (same guard as the wallpaper wrapper).
- **`swiftc` absent** — `install.sh` skips the compile with a warning,
  exactly like the wallpaper picker; the command is simply unavailable
  until a machine with `swiftc` runs install.
- **Empty file** — renders an "(empty)" placeholder.
- **Multiple invocations** — each opens its own window (acceptable v1
  clutter; single-instance is deferred).

## Verification

Run against this very spec once built:

1. `doc-overlay docs/superpowers/specs/2026-06-05-doc-overlay-design.md`
   → floating card; native title bar shows the filename + `✕`.
2. Headings step visibly h1→h2→h3; body and code distinct; colors match
   the current palette.
3. `t` → TOC lists this spec's headings; click one → scrolls to it; `t`
   → hides.
4. Hover a code block → **copy** button; click → snippet on the
   clipboard (confirm with `pbpaste`).
5. `⌘+` / `⌘-` → text scales live, steps preserved; `esc` and `✕` both
   close.
6. Click to another app → card stays floating on top; re-focus works.
7. `swap-palette mocha` then re-run → overlay re-tints to Mocha;
   `swap-palette macchiato` to restore.
8. `doc-overlay /nope.md` → themed error card, clean exit.
9. `doc-overlay --last` → re-opens the most recent doc; `alt-r` does the
   same globally.
10. Fresh `./install.sh` → compiles `doc-overlay-bin`, symlinks
    `doc-overlay` (mirrors the wallpaper-picker block).

## Deferred enhancements

- **Hand off to nvim** — a key that opens the real `.md` in the
  render-markdown setup for close reading/editing.
- **Local images** — resolve image links relative to the doc's
  directory.
- **Single-instance** — re-use one window (replace contents) instead of
  stacking windows.
- **Proportional body font** — a reading-optimized body face (the scale
  already isolates this behind one CSS var).
- **Remember size/scroll** — restore last position on re-open.

## BACKLOG note

On completion, add a line to `BACKLOG.md` recording the doc-overlay
reader (shipped), pointing at `bin/doc-overlay` + this spec, alongside
the other native themed overlays (wallpaper picker, workspace overview).
