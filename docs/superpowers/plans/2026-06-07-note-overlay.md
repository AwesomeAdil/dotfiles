# note-overlay Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build `note-overlay` — a floating, palette-tinted notes surface (`alt-n`) that opens to a list of recent Obsidian notes, lets you capture a new note into a chosen folder, and edit an existing note in place — all wearing the doc-overlay skin.

**Architecture:** A near-clone of the `doc-overlay` trio. A bash wrapper (`bin/note-overlay`) fixes PATH, points at the vault + folder list + web assets, and exports the active palette as `NOTE_*` env. A compiled Swift binary (`bin/note-overlay.swift` → `note-overlay-bin`) builds a borderless floating WKWebView card, scans the vault for `*.md`, and handles four JS→native `control` actions (`open`, `saveNew`, `saveEdit`, `cancel`) by reading/writing files directly. All UI (list / editor / folder views) lives in `bin/note-overlay-web/template.html` so visuals tweak without a recompile.

**Tech Stack:** bash, Swift (AppKit + WebKit, compiled with `swiftc`), HTML/CSS/JS, AeroSpace keybind, `bats` for the wrapper test. No new external dependencies; nothing vendored (no markdown renderer in v1).

**Spec:** `docs/superpowers/specs/2026-06-07-note-overlay-design.md`

**Reference originals (clone/adapt these):** `bin/doc-overlay`, `bin/doc-overlay.swift`, `bin/doc-overlay-web/template.html`, `install.sh` (doc-overlay block ~lines 93–105), `aerospace/aerospace.toml` (alt-g block), `docs/keymap.md`, `CHEATSHEET.md`, `test/swap-palette.bats` (bats style).

---

## Task 1: Seed the editable folder list

**Files:**
- Create: `note-overlay/folders`

- [ ] **Step 1: Create the destination list**

Create `note-overlay/folders` with exactly:

```
# Destinations for NEW notes — one vault-relative path per line.
# Missing folders are created on first save. Nested paths are fine
# (e.g. Projects/Dotfiles, Reading/SICP). Blank lines and #comments ignored.
Work
Projects
Reading
Misc
To-do
```

- [ ] **Step 2: Verify it parses to five entries**

Run:
```bash
grep -vE '^\s*(#|$)' note-overlay/folders | wc -l | tr -d ' '
```
Expected: `5`

- [ ] **Step 3: Commit**

```bash
git add note-overlay/folders
git commit -m "feat(note-overlay): seed editable destination folder list"
```

---

## Task 2: The wrapper `bin/note-overlay` (TDD with bats)

**Files:**
- Create: `bin/note-overlay`
- Test: `test/note-overlay.bats`

- [ ] **Step 1: Write the failing test**

Create `test/note-overlay.bats`:

```bash
#!/usr/bin/env bats

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  SUT="$REPO/bin/note-overlay"
}

# Stub note-overlay-bin (print NOTE_* env instead of launching the GUI) and
# swap-palette (force the macchiato branch) so the test is machine-independent.
make_stub() {
  STUB="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$STUB"
  cat > "$STUB/note-overlay-bin" <<'EOF'
#!/usr/bin/env bash
printf 'NOTE_BG=%s\n' "$NOTE_BG"
printf 'NOTE_ACCENT=%s\n' "$NOTE_ACCENT"
printf 'NOTE_SEL=%s\n' "$NOTE_SEL"
printf 'NOTE_PANEL=%s\n' "$NOTE_PANEL"
printf 'VAULT=%s\n' "$VAULT"
printf 'NOTE_ASSETS=%s\n' "$NOTE_ASSETS"
printf 'NOTE_FOLDERS_FILE=%s\n' "$NOTE_FOLDERS_FILE"
EOF
  cat > "$STUB/swap-palette" <<'EOF'
#!/usr/bin/env bash
echo macchiato
EOF
  chmod +x "$STUB/note-overlay-bin" "$STUB/swap-palette"
  export PATH="$STUB:$PATH"
}

@test "wrapper exports NOTE_* macchiato colours + asset/folder paths" {
  export DOTFILES="$BATS_TEST_TMPDIR/df"
  mkdir -p "$DOTFILES/palettes"
  cp "$REPO"/palettes/*.sh "$DOTFILES/palettes/"
  make_stub
  run "$SUT"
  [ "$status" -eq 0 ]
  [[ "$output" == *"NOTE_BG=24273a"* ]]
  [[ "$output" == *"NOTE_ACCENT=c6a0f6"* ]]
  [[ "$output" == *"NOTE_SEL=363a4f"* ]]
  [[ "$output" == *"NOTE_PANEL=1e2030"* ]]
  [[ "$output" == *"NOTE_ASSETS=$DOTFILES/bin/note-overlay-web"* ]]
  [[ "$output" == *"NOTE_FOLDERS_FILE=$DOTFILES/note-overlay/folders"* ]]
}

@test "wrapper defaults VAULT to the obsidian vault" {
  export DOTFILES="$BATS_TEST_TMPDIR/df"
  mkdir -p "$DOTFILES/palettes"
  cp "$REPO"/palettes/*.sh "$DOTFILES/palettes/"
  unset VAULT
  make_stub
  run "$SUT"
  [ "$status" -eq 0 ]
  [[ "$output" == *"VAULT=$HOME/Documents/obsidian"* ]]
}
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `bats test/note-overlay.bats`
Expected: FAIL — both tests error (`bin/note-overlay` does not exist / not executable).

- [ ] **Step 3: Write the wrapper**

Create `bin/note-overlay`:

```bash
#!/usr/bin/env bash
# note-overlay — a themed notes surface for the Obsidian vault (capture · find ·
# edit). Mirrors bin/doc-overlay: the launch env (AeroSpace) is minimal, so fix
# PATH, point at the vault + folder list + web assets, and pass the active
# palette's colours to the compiled overlay via NOTE_* env. No args.
set -euo pipefail

export PATH="${PATH:+$PATH:}$HOME/.local/bin:/opt/homebrew/bin"
DOTFILES="${DOTFILES:-$HOME/dotfiles}"
export VAULT="${VAULT:-$HOME/Documents/obsidian}"
export STATE="${NOTE_OVERLAY_STATE:-$HOME/.local/state/note-overlay}"
export NOTE_ASSETS="$DOTFILES/bin/note-overlay-web"
export NOTE_FOLDERS_FILE="$DOTFILES/note-overlay/folders"

# Theme from the active palette (fall back to the macchiato slug).
slug="$(swap-palette --current 2>/dev/null || echo macchiato)"
[ -n "$slug" ] || slug=macchiato
if [ -f "$DOTFILES/palettes/$slug.sh" ]; then
  # shellcheck disable=SC1090
  . "$DOTFILES/palettes/$slug.sh"
fi
strip() { printf '%s' "${1#0xff}"; }
export NOTE_BG="$(strip "${BASE:-}")"
export NOTE_PANEL="$(strip "${MANTLE:-}")"
export NOTE_BORDER="$(strip "${SURFACE0:-}")"
export NOTE_TEXT="$(strip "${TEXT:-}")"
export NOTE_BODY="$(strip "${SUBTEXT0:-}")"
export NOTE_ACCENT="$(strip "${MAUVE:-}")"
export NOTE_SEL="$(strip "${SURFACE0:-}")"

exec note-overlay-bin
```

- [ ] **Step 4: Make it executable and run the test**

Run:
```bash
chmod +x bin/note-overlay
bats test/note-overlay.bats
```
Expected: PASS — `2 tests, 0 failures`.

- [ ] **Step 5: Commit**

```bash
git add bin/note-overlay test/note-overlay.bats
git commit -m "feat(note-overlay): wrapper sets vault/palette env (bats-tested)"
```

---

## Task 3: The web template `bin/note-overlay-web/template.html`

**Files:**
- Create: `bin/note-overlay-web/template.html`

The template owns all three views (list / editor / folder), the theme contract, and keyboard handling. The Swift side only calls `applyTheme`, `initNotes`, `openForEdit`, `openError`, and receives the four `control` actions.

- [ ] **Step 1: Create the template**

Create `bin/note-overlay-web/template.html`:

```html
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<style>
  :root{
    --bg:#24273a; --panel:#1e2030; --border:#363a4f;
    --text:#cad3f5; --body:#a5adcb; --accent:#c6a0f6; --sel:#363a4f;
  }
  *{box-sizing:border-box;}
  html,body{margin:0; padding:0; height:100%;}
  body{
    background:var(--bg); color:var(--body);
    font-family:'JetBrainsMono Nerd Font','JetBrains Mono',ui-monospace,SFMono-Regular,monospace;
    -webkit-font-smoothing:antialiased;
  }
  .view{display:none; flex-direction:column; height:100vh; padding:14px 16px 12px;}
  .view.active{display:flex;}
  .eyebrow{color:var(--accent); font-size:12px; font-weight:600; letter-spacing:.06em;
    text-transform:lowercase; margin-bottom:10px; overflow:hidden; text-overflow:ellipsis; white-space:nowrap;}
  .hint{color:var(--body); opacity:.55; font-size:11px; margin-top:10px;}
  #filter,#folderFilter{
    width:100%; background:var(--panel); color:var(--text); border:1px solid var(--border);
    border-radius:8px; padding:8px 10px; font:inherit; font-size:14px; outline:none; margin-bottom:8px;
  }
  #rows,#folderRows{flex:1; overflow:auto;}
  .row{display:flex; align-items:center; justify-content:space-between; gap:10px;
    padding:7px 10px; border-radius:8px; cursor:pointer; font-size:13.5px;}
  .row .t{color:var(--body); overflow:hidden; text-overflow:ellipsis; white-space:nowrap;}
  .row .time{font-size:11px; opacity:.55; flex:none;}
  .row.sel{background:var(--sel);}
  .row.sel .t{color:var(--text);}
  .row.new .t{color:var(--accent); font-weight:600;}
  #editorText{
    flex:1; width:100%; resize:none; background:var(--panel); color:var(--text);
    border:1px solid var(--border); border-radius:10px; padding:12px 13px; font:inherit;
    font-size:15px; line-height:1.55; outline:none;
  }
  #editorText::placeholder{color:var(--body); opacity:.5;}
</style>
</head>
<body>
  <div id="list" class="view">
    <div class="eyebrow">notes</div>
    <input id="filter" placeholder="filter notes…" autocomplete="off" spellcheck="false">
    <div id="rows"></div>
    <div class="hint">↑↓ move · ⏎ open · esc close</div>
  </div>
  <div id="editor" class="view">
    <div class="eyebrow" id="editorEye">new note</div>
    <textarea id="editorText" placeholder="jot a note… (first line becomes the title)"></textarea>
    <div class="hint" id="editorHint">⌘⏎ file · esc cancel</div>
  </div>
  <div id="folder" class="view">
    <div class="eyebrow">file to…</div>
    <input id="folderFilter" placeholder="filter folders…" autocomplete="off" spellcheck="false">
    <div id="folderRows"></div>
    <div class="hint">↑↓ move · ⏎ save · esc back</div>
  </div>
<script>
  let NOTES=[], FOLDERS=[], LAST='', view='list';
  let editingPath=null, dirty=false, escArmed=false;
  let listItems=[], listSel=0, folderItems=[], folderSel=0;

  function post(m){ try{ window.webkit.messageHandlers.control.postMessage(m); }catch(e){} }
  function applyTheme(t){ const r=document.documentElement.style; for(const k in t) r.setProperty('--'+k,t[k]); }

  function setView(v){
    view=v; escArmed=false;
    for(const id of ['list','editor','folder'])
      document.getElementById(id).classList.toggle('active', id===v);
    if(v==='list') document.getElementById('filter').focus();
    else if(v==='editor') document.getElementById('editorText').focus();
    else if(v==='folder') document.getElementById('folderFilter').focus();
  }

  function relTime(ms){
    const s=Math.max(0,(Date.now()-ms)/1000);
    if(s<60) return 'now';
    if(s<3600) return Math.floor(s/60)+'m';
    if(s<86400) return Math.floor(s/3600)+'h';
    if(s<172800) return 'yesterday';
    if(s<2592000) return Math.floor(s/86400)+'d';
    const d=new Date(ms); return (d.getMonth()+1)+'/'+d.getDate();
  }

  // subsequence fuzzy match (order-preserving)
  function fuzzy(hay, needle){
    hay=hay.toLowerCase(); needle=needle.toLowerCase();
    if(!needle) return true;
    let i=0; for(const c of hay){ if(c===needle[i]) i++; if(i===needle.length) return true; }
    return false;
  }

  function renderList(){
    const q=document.getElementById('filter').value.trim();
    const matches=NOTES.filter(n=>fuzzy(n.title+' '+n.path, q));
    listItems=[{new:true,title:'+ New note'}].concat(matches);
    if(listSel>=listItems.length) listSel=listItems.length-1;
    if(listSel<0) listSel=0;
    const rows=document.getElementById('rows'); rows.innerHTML='';
    listItems.forEach((it,i)=>{
      const div=document.createElement('div');
      div.className='row'+(it.new?' new':'')+(i===listSel?' sel':'');
      const t=document.createElement('span'); t.className='t'; t.textContent=it.title; div.appendChild(t);
      if(!it.new){ const tm=document.createElement('span'); tm.className='time'; tm.textContent=relTime(it.mtime); div.appendChild(tm); }
      div.onclick=()=>{ listSel=i; chooseList(); };
      rows.appendChild(div);
    });
    const sel=rows.querySelector('.row.sel'); if(sel) sel.scrollIntoView({block:'nearest'});
  }

  function chooseList(){
    const it=listItems[listSel]; if(!it) return;
    if(it.new) openCompose(); else post({action:'open', path:it.path});
  }

  function openCompose(){
    editingPath=null; dirty=false;
    document.getElementById('editorEye').textContent='new note';
    document.getElementById('editorHint').textContent='⌘⏎ file · esc cancel';
    document.getElementById('editorText').value='';
    setView('editor');
  }
  function openForEdit(path, content){
    editingPath=path; dirty=false;
    document.getElementById('editorEye').textContent=path;
    document.getElementById('editorHint').textContent='⌘S save · esc cancel';
    document.getElementById('editorText').value=content;
    setView('editor');
  }
  function openError(msg){
    document.getElementById('filter').value=''; renderList(); setView('list');
  }

  function renderFolders(){
    const q=document.getElementById('folderFilter').value.trim();
    folderItems=FOLDERS.filter(f=>fuzzy(f,q));
    if(folderSel>=folderItems.length) folderSel=folderItems.length-1;
    if(folderSel<0) folderSel=0;
    const rows=document.getElementById('folderRows'); rows.innerHTML='';
    folderItems.forEach((f,i)=>{
      const div=document.createElement('div');
      div.className='row'+(i===folderSel?' sel':'');
      const t=document.createElement('span'); t.className='t'; t.textContent=f; div.appendChild(t);
      div.onclick=()=>{ folderSel=i; saveNew(); };
      rows.appendChild(div);
    });
    const sel=rows.querySelector('.row.sel'); if(sel) sel.scrollIntoView({block:'nearest'});
  }

  function showFolders(){
    document.getElementById('folderFilter').value='';
    folderItems=FOLDERS.slice();
    const idx=FOLDERS.indexOf(LAST); folderSel=idx<0?0:idx;
    renderFolders(); setView('folder');
  }
  function saveNew(){
    const f=folderItems[folderSel]; if(!f) return;
    post({action:'saveNew', folder:f, text:document.getElementById('editorText').value});
  }
  function saveEdit(){
    post({action:'saveEdit', path:editingPath, content:document.getElementById('editorText').value});
  }

  function initNotes(d){
    NOTES=d.notes||[];
    FOLDERS=(d.folders && d.folders.length)?d.folders:['Misc'];
    LAST=d.lastFolder||'';
    applyTheme(d.theme||{});
    listSel=0; document.getElementById('filter').value='';
    renderList(); setView('list');
  }

  function backOrDiscard(){
    if(view==='editor'){
      if(dirty && !escArmed){ escArmed=true;
        document.getElementById('editorHint').textContent='press esc again to discard'; return; }
      document.getElementById('filter').value=''; renderList(); setView('list');
    } else if(view==='folder'){
      setView('editor');
    }
  }

  document.getElementById('filter').addEventListener('input', ()=>{ listSel=0; renderList(); });
  document.getElementById('folderFilter').addEventListener('input', ()=>{ folderSel=0; renderFolders(); });
  document.getElementById('editorText').addEventListener('input', ()=>{ dirty=true; escArmed=false; });

  document.addEventListener('keydown',(e)=>{
    if(view==='list'){
      if(e.key==='ArrowDown'){ e.preventDefault(); listSel=Math.min(listItems.length-1,listSel+1); renderList(); }
      else if(e.key==='ArrowUp'){ e.preventDefault(); listSel=Math.max(0,listSel-1); renderList(); }
      else if(e.key==='Enter'){ e.preventDefault(); chooseList(); }
      else if(e.key==='Escape'){ e.preventDefault(); post({action:'cancel'}); }
    } else if(view==='editor'){
      if(e.key==='Escape'){ e.preventDefault(); backOrDiscard(); }
      else if(e.metaKey && e.key==='Enter'){ e.preventDefault();
        if(editingPath===null) showFolders(); else saveEdit(); }
      else if(e.metaKey && (e.key==='s'||e.key==='S')){ e.preventDefault();
        if(editingPath===null) showFolders(); else saveEdit(); }
      else { escArmed=false; }
    } else if(view==='folder'){
      if(e.key==='ArrowDown'){ e.preventDefault(); folderSel=Math.min(folderItems.length-1,folderSel+1); renderFolders(); }
      else if(e.key==='ArrowUp'){ e.preventDefault(); folderSel=Math.max(0,folderSel-1); renderFolders(); }
      else if(e.key==='Enter'){ e.preventDefault(); saveNew(); }
      else if(e.key==='Escape'){ e.preventDefault(); setView('editor'); }
    }
  });
</script>
</body>
</html>
```

- [ ] **Step 2: Verify the required JS entrypoints exist**

Run:
```bash
for fn in "function applyTheme" "function initNotes" "function openForEdit" "function openError" "action:'open'" "action:'saveNew'" "action:'saveEdit'" "action:'cancel'"; do
  grep -q "$fn" bin/note-overlay-web/template.html && echo "ok: $fn" || echo "MISSING: $fn"
done
```
Expected: eight `ok:` lines, no `MISSING:`.

- [ ] **Step 3: Commit**

```bash
git add bin/note-overlay-web/template.html
git commit -m "feat(note-overlay): themed list/editor/folder web template"
```

---

## Task 4: The Swift binary `bin/note-overlay.swift`

**Files:**
- Create: `bin/note-overlay.swift`

Clones the window/WebView scaffolding from `bin/doc-overlay.swift`; replaces the markdown reader with a vault scan + four `control` actions + file read/write.

- [ ] **Step 1: Create the Swift source**

Create `bin/note-overlay.swift`:

```swift
import SwiftUI
import AppKit
import WebKit

// ---- helpers -------------------------------------------------------------
func env(_ k: String, _ d: String) -> String {
  let v = ProcessInfo.processInfo.environment[k] ?? ""
  return v.isEmpty ? d : v
}
func hexColor(_ hex: String, _ fb: NSColor) -> NSColor {
  let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
  guard s.count == 6, let v = Int(s, radix: 16) else { return fb }
  return NSColor(srgbRed: CGFloat((v >> 16) & 0xff)/255.0,
                 green: CGFloat((v >> 8) & 0xff)/255.0,
                 blue: CGFloat(v & 0xff)/255.0, alpha: 1)
}
// Encode a Swift String as a JS string literal (keeps the surrounding quotes).
func jsString(_ s: String) -> String {
  let data = (try? JSONSerialization.data(withJSONObject: [s])) ?? Data("[\"\"]".utf8)
  let arr = String(data: data, encoding: .utf8) ?? "[\"\"]"
  return String(arr.dropFirst().dropLast())
}
// Encode any JSON-serialisable value as a JS literal.
func jsJSON(_ obj: Any) -> String {
  let data = (try? JSONSerialization.data(withJSONObject: obj)) ?? Data("null".utf8)
  return String(data: data, encoding: .utf8) ?? "null"
}

// ---- theme (NOTE_* env → CSS vars, Macchiato defaults) -------------------
let THEME: [(String,String)] = [
  ("bg",     env("NOTE_BG", "24273a")),
  ("panel",  env("NOTE_PANEL", "1e2030")),
  ("border", env("NOTE_BORDER", "363a4f")),
  ("text",   env("NOTE_TEXT", "cad3f5")),
  ("body",   env("NOTE_BODY", "a5adcb")),
  ("accent", env("NOTE_ACCENT", "c6a0f6")),
  ("sel",    env("NOTE_SEL", "363a4f")),
]
func themeObjectLiteral() -> String {
  let pairs = THEME.map { "'\($0.0)':'#\($0.1)'" }.joined(separator: ",")
  return "{\(pairs)}"
}
let bgColor = hexColor(env("NOTE_BG","24273a"), NSColor(srgbRed:0.14,green:0.15,blue:0.23,alpha:1))
let panelColor = hexColor(env("NOTE_PANEL","1e2030"), NSColor.darkGray)
let accentColor = hexColor(env("NOTE_ACCENT","c6a0f6"), NSColor.purple)
let bodyColor = hexColor(env("NOTE_BODY","a5adcb"), NSColor.lightGray)

// ---- paths ---------------------------------------------------------------
let vaultPath = env("VAULT",
  (NSHomeDirectory() as NSString).appendingPathComponent("Documents/obsidian"))
let vaultURL = URL(fileURLWithPath: vaultPath, isDirectory: true)
let foldersFile = env("NOTE_FOLDERS_FILE",
  (NSHomeDirectory() as NSString).appendingPathComponent("dotfiles/note-overlay/folders"))
let stateDir = env("STATE",
  (NSHomeDirectory() as NSString).appendingPathComponent(".local/state/note-overlay"))
let lastFolderFile = (stateDir as NSString).appendingPathComponent("last")
let assetsDir = env("NOTE_ASSETS",
  (NSHomeDirectory() as NSString).appendingPathComponent("dotfiles/bin/note-overlay-web"))
let templateURL = URL(fileURLWithPath: (assetsDir as NSString).appendingPathComponent("template.html"))

// ---- vault / folder / state IO -------------------------------------------
let excludedDirs: Set<String> = [".obsidian", ".omc", ".trash", "attachments"]

func scanNotes() -> [[String: Any]] {
  let fm = FileManager.default
  var out: [[String: Any]] = []
  let keys: Set<URLResourceKey> = [.contentModificationDateKey, .isDirectoryKey]
  guard let en = fm.enumerator(at: vaultURL, includingPropertiesForKeys: Array(keys),
                               options: [], errorHandler: nil) else { return out }
  let base = vaultURL.path.hasSuffix("/") ? vaultURL.path : vaultURL.path + "/"
  for case let url as URL in en {
    let rv = try? url.resourceValues(forKeys: keys)
    let name = url.lastPathComponent
    if rv?.isDirectory == true {
      if name.hasPrefix(".") || excludedDirs.contains(name) { en.skipDescendants() }
      continue
    }
    guard url.pathExtension.lowercased() == "md" else { continue }
    let mtime = rv?.contentModificationDate?.timeIntervalSince1970 ?? 0
    var rel = url.path
    if rel.hasPrefix(base) { rel = String(rel.dropFirst(base.count)) }
    out.append(["path": rel,
                "title": url.deletingPathExtension().lastPathComponent,
                "mtime": Int(mtime * 1000)])
  }
  out.sort { ($0["mtime"] as! Int) > ($1["mtime"] as! Int) }
  return out
}

func readFolders() -> [String] {
  guard let raw = try? String(contentsOfFile: foldersFile, encoding: .utf8) else { return ["Misc"] }
  let list = raw.split(separator: "\n", omittingEmptySubsequences: true)
    .map { $0.trimmingCharacters(in: .whitespaces) }
    .filter { !$0.isEmpty && !$0.hasPrefix("#") }
  return list.isEmpty ? ["Misc"] : list
}

func readLastFolder() -> String {
  (try? String(contentsOfFile: lastFolderFile, encoding: .utf8))?
    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
}
func saveLastFolder(_ f: String) {
  try? FileManager.default.createDirectory(atPath: stateDir, withIntermediateDirectories: true)
  try? f.write(toFile: lastFolderFile, atomically: true, encoding: .utf8)
}

func nowStamp() -> String {
  let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd HH:mm"; return f.string(from: Date())
}
func nowFileStamp() -> String {
  let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd HHmm"; return f.string(from: Date())
}
func sanitizeName(_ s: String) -> String {
  var t = s.trimmingCharacters(in: .whitespacesAndNewlines)
  for ch in ["/", ":"] { t = t.replacingOccurrences(of: ch, with: " ") }
  return t.trimmingCharacters(in: .whitespaces)
}
func firstLine(_ text: String) -> String {
  for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
    let t = line.trimmingCharacters(in: .whitespaces)
    if !t.isEmpty { return t }
  }
  return ""
}

@discardableResult
func writeNewNote(folder: String, text: String) -> Bool {
  let fm = FileManager.default
  let title = firstLine(text)
  let baseName = title.isEmpty ? "Note \(nowFileStamp())" : sanitizeName(title)
  let dir = (vaultPath as NSString).appendingPathComponent(folder)
  try? fm.createDirectory(atPath: dir, withIntermediateDirectories: true)
  var dest = (dir as NSString).appendingPathComponent("\(baseName).md")
  var n = 1
  while fm.fileExists(atPath: dest) {
    dest = (dir as NSString).appendingPathComponent("\(baseName) \(n).md"); n += 1
  }
  let body = "---\ncreated: \(nowStamp())\n---\n\(text)\n"
  do { try body.write(toFile: dest, atomically: true, encoding: .utf8) } catch { return false }
  saveLastFolder(folder)
  return true
}
@discardableResult
func saveEditNote(path: String, content: String) -> Bool {
  let abs = (vaultPath as NSString).appendingPathComponent(path)
  do { try content.write(toFile: abs, atomically: true, encoding: .utf8); return true }
  catch { return false }
}
func readNote(path: String) -> String? {
  let abs = (vaultPath as NSString).appendingPathComponent(path)
  return try? String(contentsOfFile: abs, encoding: .utf8)
}

// ---- key-accepting borderless panel --------------------------------------
final class KeyPanel: NSPanel {
  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { true }
}
// ---- draggable native title bar ------------------------------------------
final class DragBar: NSView {
  override func mouseDown(with e: NSEvent) { window?.performDrag(with: e) }
  override var mouseDownCanMoveWindow: Bool { false }
}

// global webview (assigned during setup; referenced by the bridge/nav at runtime)
var web: WKWebView!

// ---- JS → native bridge (open / saveNew / saveEdit / cancel) -------------
final class Bridge: NSObject, WKScriptMessageHandler {
  func userContentController(_ u: WKUserContentController, didReceive m: WKScriptMessage) {
    guard let d = m.body as? [String:Any], let action = d["action"] as? String else { return }
    switch action {
    case "open":
      if let p = d["path"] as? String, let content = readNote(path: p) {
        web.evaluateJavaScript("openForEdit(\(jsString(p)), \(jsString(content)))")
      } else {
        web.evaluateJavaScript("openError(\(jsString("Couldn't open note")))")
      }
    case "saveNew":
      if let folder = d["folder"] as? String, let text = d["text"] as? String,
         !firstLine(text).isEmpty {
        writeNewNote(folder: folder, text: text)
      }
      NSApp.terminate(nil)
    case "saveEdit":
      if let p = d["path"] as? String, let content = d["content"] as? String {
        saveEditNote(path: p, content: content)
      }
      NSApp.terminate(nil)
    case "cancel":
      NSApp.terminate(nil)
    default: break
    }
  }
}

// ---- render on load ------------------------------------------------------
final class Nav: NSObject, WKNavigationDelegate {
  func webView(_ w: WKWebView, didFinish n: WKNavigation!) {
    let notes = scanNotes()
    let folders = readFolders()
    let call = "initNotes({notes:\(jsJSON(notes)),folders:\(jsJSON(folders)),"
             + "theme:\(themeObjectLiteral()),lastFolder:\(jsString(readLastFolder()))})"
    w.evaluateJavaScript(call)
  }
}

// ---- app -----------------------------------------------------------------
let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let screen = NSScreen.main ?? NSScreen.screens.first!
let winW: CGFloat = 600
let winH: CGFloat = min(screen.visibleFrame.height * 0.72, 760)
let barH: CGFloat = 40

let panel = KeyPanel(contentRect: NSRect(x: 0, y: 0, width: winW, height: winH),
                     styleMask: [.borderless, .titled, .fullSizeContentView, .resizable],
                     backing: .buffered, defer: false)
panel.titleVisibility = .hidden
panel.titlebarAppearsTransparent = true
panel.styleMask.remove(.titled)
panel.level = .floating
panel.isOpaque = false
panel.backgroundColor = .clear
panel.hasShadow = true
panel.hidesOnDeactivate = false      // survive a glance away (matches doc-overlay)
panel.minSize = NSSize(width: 420, height: 320)

let container = NSView(frame: NSRect(x: 0, y: 0, width: winW, height: winH))
container.wantsLayer = true
container.layer?.backgroundColor = bgColor.cgColor
container.layer?.cornerRadius = 14
container.layer?.masksToBounds = true

let bar = DragBar(frame: NSRect(x: 0, y: winH - barH, width: winW, height: barH))
bar.wantsLayer = true
bar.layer?.backgroundColor = panelColor.cgColor
bar.autoresizingMask = [.width, .minYMargin]

let titleLabel = NSTextField(labelWithString: "notes")
titleLabel.frame = NSRect(x: 14, y: 10, width: winW - 60, height: 20)
titleLabel.font = NSFont.monospacedSystemFont(ofSize: 11.5, weight: .semibold)
titleLabel.textColor = accentColor
titleLabel.autoresizingMask = [.width]
titleLabel.lineBreakMode = .byTruncatingMiddle

let closeBtn = NSButton(frame: NSRect(x: winW - 32, y: 8, width: 24, height: 24))
closeBtn.title = "✕"; closeBtn.isBordered = false; closeBtn.contentTintColor = bodyColor
closeBtn.font = NSFont.systemFont(ofSize: 13)
closeBtn.autoresizingMask = [.minXMargin]

bar.addSubview(titleLabel); bar.addSubview(closeBtn)

let cfg = WKWebViewConfiguration()
let bridge = Bridge()
cfg.userContentController.add(bridge, name: "control")
web = WKWebView(frame: NSRect(x: 0, y: 0, width: winW, height: winH - barH), configuration: cfg)
web.autoresizingMask = [.width, .height]
web.setValue(false, forKey: "drawsBackground")
let nav = Nav()
web.navigationDelegate = nav

final class Actions: NSObject { @objc func close() { NSApp.terminate(nil) } }
let actions = Actions()
closeBtn.target = actions; closeBtn.action = #selector(Actions.close)

container.addSubview(web)
container.addSubview(bar)
panel.contentView = container

web.loadFileURL(templateURL, allowingReadAccessTo: URL(fileURLWithPath: assetsDir, isDirectory: true))

panel.center()
panel.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)
app.run()
```

- [ ] **Step 2: Compile to verify it builds**

Run:
```bash
swiftc -O bin/note-overlay.swift -o /tmp/note-overlay-bin && echo COMPILE_OK
```
Expected: `COMPILE_OK` with no errors. (If `swiftc` is absent, this task can't be verified on this machine — note it and continue; `install.sh` guards the same way.)

- [ ] **Step 3: Commit**

```bash
git add bin/note-overlay.swift
git commit -m "feat(note-overlay): swift binary — vault scan + control bridge + file IO"
```

---

## Task 5: Install wiring + first end-to-end run

**Files:**
- Modify: `install.sh` (add a `note-overlay` block after the doc-overlay block, ~line 105)

- [ ] **Step 1: Add the install block**

In `install.sh`, immediately after the doc-overlay block's closing `fi` (the line after `echo "⚠ swiftc not found — skipping doc-overlay reader"`), insert:

```bash

# Note overlay — a themed notes surface for the Obsidian vault (alt-n): a
# home list of recent notes + new-note capture (folder-routed) + edit-in-place.
# Engine is bash; the overlay is a WebKit binary compiled from
# bin/note-overlay.swift, with UI from bin/note-overlay-web/.
chmod +x "$DOTFILES/bin/note-overlay"
link "$DOTFILES/bin/note-overlay" "$HOME/.local/bin/note-overlay"
if command -v swiftc >/dev/null 2>&1; then
  swiftc -O "$DOTFILES/bin/note-overlay.swift" -o "$HOME/.local/bin/note-overlay-bin" \
    && echo "✓ compiled note-overlay-bin" \
    || echo "⚠ note-overlay compile failed (notes overlay disabled)"
else
  echo "⚠ swiftc not found — skipping note-overlay surface"
fi
```

- [ ] **Step 2: Run the installer**

Run: `./install.sh`
Expected output includes: `✓ compiled note-overlay-bin` and a `✓ linked` (or `✓ already linked`) line for `note-overlay`.

- [ ] **Step 3: End-to-end capture smoke test**

Run `note-overlay` from a shell. Then:
1. List opens with `+ New note` on top and recent notes below.
2. `⏎` on `+ New note` → editor; type `Plan smoke test note`.
3. `⌘⏎` → folder list; select `Misc`; `⏎`.

Verify the file landed:
```bash
cat "$HOME/Documents/obsidian/Misc/Plan smoke test note.md"
```
Expected: frontmatter `created:` line + the body `Plan smoke test note`.

- [ ] **Step 4: End-to-end edit smoke test**

Run `note-overlay` again. Filter `smoke`, `⏎` on the note → editor shows the raw file. Append ` — edited`, `⌘S`. Verify:
```bash
grep -c "edited" "$HOME/Documents/obsidian/Misc/Plan smoke test note.md"
```
Expected: `1`, and the file path is unchanged (no new file created).

- [ ] **Step 5: Clean up the smoke-test note and commit**

```bash
rm -f "$HOME/Documents/obsidian/Misc/Plan smoke test note.md"
git add install.sh
git commit -m "feat(note-overlay): compile + symlink in install.sh"
```

---

## Task 6: Keybind + docs

**Files:**
- Modify: `aerospace/aerospace.toml` (add `alt-n` near the other overlay binds, ~line 170)
- Modify: `docs/keymap.md` (add a row near the `alt-g` row, line 34)
- Modify: `CHEATSHEET.md` (add rows near lines 34 and 120)

- [ ] **Step 1: Add the AeroSpace binding**

In `aerospace/aerospace.toml`, after the `alt-g = ...` doc-overlay block, add:

```toml
# Notes overlay (alt-n) — themed Obsidian notes surface: recent-notes home
# list + new-note capture (folder-routed) + edit-in-place. See bin/note-overlay.
alt-n = 'exec-and-forget /Users/dillards/.local/bin/note-overlay'
```

- [ ] **Step 2: Verify alt-n is not already bound**

Run: `grep -c "^alt-n = " aerospace/aerospace.toml`
Expected: `1` (exactly the line you just added; no pre-existing collision).

- [ ] **Step 3: Add the keymap row**

In `docs/keymap.md`, directly after the `alt + g` row (line 34), add:

```
| Notes overlay (Obsidian) | `alt + n` | themed notes surface (`bin/note-overlay`): home list of recent vault notes, `+ New note` to capture into a folder, or open a note to edit in place; `↑↓` move, `⏎` open/save, `esc` back/close |
```

- [ ] **Step 4: Add the cheatsheet rows**

In `CHEATSHEET.md`, after the Doc-reader row (line 34) add:

```
| Notes (Obsidian) | ⌥N → filter/↑↓ · ⏎ open · +New note → ⌘⏎ folder · ⌘S edit |
```

And after the "Read a Claude spec/plan" row (line 120) add:

```
| Jot/edit an Obsidian note | ⌥N overlay (capture, find, edit in place) |
```

- [ ] **Step 5: Reload AeroSpace and confirm the bind fires**

Run: `aerospace reload-config && echo RELOADED`
Then press `alt-n` → the notes overlay appears. `esc` to close.

- [ ] **Step 6: Commit**

```bash
git add aerospace/aerospace.toml docs/keymap.md CHEATSHEET.md
git commit -m "feat(note-overlay): alt-n keybind + keymap/cheatsheet docs"
```

---

## Task 7: Full verification pass + BACKLOG update

**Files:**
- Modify: `BACKLOG.md` (entry F roadmap + Stage-4 item #4)

- [ ] **Step 1: Walk the spec's Verification checklist**

Run `note-overlay` and confirm each item from the spec's "Verification" section (`docs/superpowers/specs/2026-06-07-note-overlay-design.md`): list opens recent-first; fuzzy filter; capture into `Work`; recent note appears next launch; edit-in-place keeps the same path; duplicate-title ` 1` suffix; nested folder (`Reading/SICP` after adding to `note-overlay/folders`) is created; esc-twice discard; last-folder pre-highlight; `alt-n` global; palette re-tint (`swap-palette mocha`, re-run, then `swap-palette macchiato`); bogus `VAULT` → themed/clean exit. Note any failures and fix before continuing.

- [ ] **Step 2: Re-run the wrapper test**

Run: `bats test/note-overlay.bats`
Expected: `2 tests, 0 failures`.

- [ ] **Step 3: Update BACKLOG entry F and Stage-4 #4**

In `BACKLOG.md`, under entry F's roadmap, mark the "Personal notes → Obsidian" bullet as **shipped** (it grew into capture + find + edit), pointing at `bin/note-overlay` + the spec/plan; note doc-overlay callouts/Mermaid and "Claude summarizes notes" remain open threads. Under Stage 4, mark item #4 ("Notes → Obsidian") as satisfied by this standalone tool (launcher just needs a `CUSTOM` row when built). Concretely, replace the entry-F notes bullet text with:

```
      • **Personal notes → Obsidian** — ✓ SHIPPED 2026-06-07 as
        `bin/note-overlay` (alt-n): a themed notes surface — recent-notes
        home list + new-note capture (folder-routed via `note-overlay/folders`)
        + edit-in-place. Clones the doc-overlay shell; direct filesystem
        write (no obsidian://). Spec: docs/superpowers/specs/2026-06-07-note-overlay-design.md
        Plan: docs/superpowers/plans/2026-06-07-note-overlay.md
        Still open follow-ons: doc-overlay callouts/Mermaid; Claude
        summarizes notes; render preview / content search in the overlay.
```

And append to the Stage-4 launcher item #4 line:

```
      (SATISFIED 2026-06-07 by standalone bin/note-overlay; when the launcher
      ships it just needs a CUSTOM["Notes"] row pointing at it.)
```

- [ ] **Step 4: Commit**

```bash
git add BACKLOG.md
git commit -m "docs(note-overlay): mark backlog F notes item shipped"
```

---

## Self-Review (run by the plan author)

**1. Spec coverage** — every spec section maps to a task:
- Goal / home-list entry → Tasks 3 (views), 4 (initNotes), 5 (run).
- Capture (type → folder → write, title=filename, collision, frontmatter, last-folder) → Task 4 (`writeNewNote`, `saveLastFolder`), Task 3 (compose/folder views).
- Find/recent (scan, recent-first, fuzzy by name, excludes) → Task 4 (`scanNotes`), Task 3 (`renderList`/`fuzzy`).
- Edit in place (raw file, no rename, last-write-wins) → Task 4 (`readNote`/`saveEditNote`), Task 3 (`openForEdit`/`saveEdit`).
- Folder list config → Task 1; read in Task 4 (`readFolders`).
- Theming `NOTE_*` → Task 2 (wrapper export, bats-verified), Task 4 (`THEME`/`applyTheme`).
- Keybind `alt-n` + docs → Task 6. Install/compile → Task 5. Edge cases/Verification → Tasks 4/5/7. BACKLOG → Task 7.

**2. Placeholder scan** — no TBD/TODO; every code step shows full content; no "handle errors" hand-waves (errors return false / themed fallback explicitly).

**3. Type/name consistency** — JS entrypoints `applyTheme`, `initNotes({notes,folders,theme,lastFolder})`, `openForEdit(path,content)`, `openError(msg)` match the Swift `evaluateJavaScript` calls in Task 4. `control` actions `open`/`saveNew`/`saveEdit`/`cancel` posted by the template (Task 3) match the Swift `Bridge` switch (Task 4). Env vars `NOTE_BG/PANEL/BORDER/TEXT/BODY/ACCENT/SEL`, `VAULT`, `NOTE_ASSETS`, `NOTE_FOLDERS_FILE`, `STATE` are exported by the wrapper (Task 2) and read by the binary (Task 4).

**Risk note for the implementer:** text input focus in a borderless `KeyPanel` + `WKWebView`. `KeyPanel.canBecomeKey == true` plus `panel.makeKeyAndOrderFront` and the JS `.focus()` calls should make the `<textarea>`/filter inputs typable. If typing does not register at Task 5 Step 3, the fix is to ensure the panel becomes key and the web view is first responder (e.g. `panel.makeFirstResponder(web)` after load) before deferring anything.
