# Doc Overlay Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A native, palette-tinted floating reader that Claude pops via `doc-overlay <file>` to render the specs/plans/explainers it writes — stepped heading typography, toggle TOC, copy-able code, live ⌘± scaling, persistent until dismissed.

**Architecture:** Clone the wallpaper-picker trio (`bin/<name>` shell wrapper → compiled `~/.local/bin/<name>-bin` ← `bin/<name>.swift`). The wrapper sources the active palette and exports `DOC_*` colors (exactly like `bin/wallpaper-picker`). The Swift binary builds a borderless, focusable, persistent `NSPanel` with a native title bar and a `WKWebView`; all markdown rendering, TOC, copy, and font-scaling live in an editable HTML template (`bin/doc-overlay-web/template.html`) using a vendored `markdown-it`.

**Tech Stack:** bash, Swift (SwiftUI/AppKit/WebKit), vendored markdown-it (JS), bats (wrapper tests), AeroSpace TOML.

**Branch:** `feat/doc-overlay` (already created; the spec is committed here). Per the repo's shared-dirty-tree workflow, **stage only this feature's files** in every commit — never `git add -A`.

---

## File Structure

| File | Responsibility |
|---|---|
| `bin/doc-overlay-web/markdown-it.min.js` | Vendored offline markdown→HTML engine. |
| `bin/doc-overlay-web/template.html` | Theme CSS vars, Generous type scale, render/TOC/copy/scale JS, native-bridge calls. |
| `bin/doc-overlay.swift` | Borderless persistent panel + native title bar + WKWebView; injects theme + doc; bridges close/copy; opens links externally. |
| `bin/doc-overlay` | Shell wrapper: PATH, source palette → `DOC_*` env, record `--last`, `exec doc-overlay-bin`. |
| `test/doc-overlay.bats` | Tests the wrapper's env/dispatch/`--last` logic (the GUI is verified manually). |
| `install.sh` | chmod + symlink wrapper + `swiftc` compile (mirrors wallpaper block). |
| `aerospace/aerospace.toml` | `alt-g` → `doc-overlay --last`. |
| `docs/keymap.md`, `CHEATSHEET.md` | Document the keybind + command. |
| `CLAUDE.md` (repo) | Canonical trigger note for Claude. |
| `~/.claude-personal/CLAUDE.md` | Global trigger note (after the `OMC:END` marker). |
| `BACKLOG.md` | Mark the reader shipped. |

**Note:** `.superpowers/` is already in `.gitignore` (line 17) — no change needed there.

---

## Task 1: Vendor markdown-it

**Files:**
- Create: `bin/doc-overlay-web/markdown-it.min.js` (downloaded, pinned)

- [ ] **Step 1: Create the assets directory and fetch the pinned build**

Run:
```bash
cd ~/dotfiles
mkdir -p bin/doc-overlay-web
curl -fsSL https://cdn.jsdelivr.net/npm/markdown-it@14.1.0/dist/markdown-it.min.js \
  -o bin/doc-overlay-web/markdown-it.min.js
```

- [ ] **Step 2: Verify it downloaded and exposes the global**

Run:
```bash
test -s bin/doc-overlay-web/markdown-it.min.js && \
grep -q "markdownit" bin/doc-overlay-web/markdown-it.min.js && echo OK
```
Expected: `OK` (file is non-empty and defines the `markdownit` global).

- [ ] **Step 3: Commit**

```bash
git add bin/doc-overlay-web/markdown-it.min.js
git commit -m "feat(doc-overlay): vendor markdown-it 14.1.0"
```

---

## Task 2: The render template

**Files:**
- Create: `bin/doc-overlay-web/template.html`

- [ ] **Step 1: Create the template**

Write `bin/doc-overlay-web/template.html` with this exact content:

```html
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<style>
  :root{
    --bg:#24273a; --panel:#1e2030; --code-bg:#181926; --border:#363a4f;
    --text:#cad3f5; --body:#a5adcb; --h:#8aadf4; --sub:#7dc4e4;
    --accent:#c6a0f6; --code:#a6da95;
  }
  *{box-sizing:border-box;}
  html,body{margin:0;padding:0;}
  body{
    background:var(--bg); color:var(--body);
    font-family:'JetBrainsMono Nerd Font','JetBrains Mono',ui-monospace,SFMono-Regular,monospace;
    -webkit-font-smoothing:antialiased;
  }
  #doc{max-width:640px; margin:0 auto; padding:24px 30px 64px;}
  #eyebrow{
    color:var(--accent); font-size:12px; font-weight:600;
    text-transform:lowercase; letter-spacing:.06em; margin-bottom:14px;
  }
  #doc h1{color:var(--text); font-size:30px; font-weight:800; line-height:1.15; margin:0 0 10px;}
  #doc h2{color:var(--h); font-size:21px; font-weight:700; margin:26px 0 8px;}
  #doc h3{color:var(--sub); font-size:16.5px; font-weight:600; margin:20px 0 7px;}
  #doc h4,#doc h5,#doc h6{color:var(--body); font-size:14px; font-weight:600; margin:16px 0 6px;}
  #doc p,#doc li{font-size:15px; line-height:1.6; margin:0 0 11px;}
  #doc ul,#doc ol{padding-left:22px;}
  #doc a{color:var(--accent); text-decoration:none;}
  #doc a:hover{text-decoration:underline;}
  #doc code{background:var(--code-bg); color:var(--code); font-size:13.5px; padding:1px 5px; border-radius:5px;}
  #doc pre{position:relative; background:var(--code-bg); border-radius:8px; padding:12px 13px; overflow-x:auto; margin:0 0 14px;}
  #doc pre code{background:none; padding:0; color:var(--code); font-size:13.5px; line-height:1.5;}
  #doc blockquote{border-left:3px solid var(--accent); margin:0 0 12px; padding:2px 0 2px 13px; color:var(--body);}
  #doc table{border-collapse:collapse; margin:0 0 14px; font-size:13.5px;}
  #doc th,#doc td{border:1px solid var(--border); padding:6px 10px; text-align:left;}
  #doc th{color:var(--text); background:var(--panel);}
  #doc hr{border:none; border-top:1px solid var(--border); margin:20px 0;}
  #doc .empty{color:var(--body); opacity:.7; font-style:italic;}
  .copy{
    position:absolute; top:7px; right:8px; cursor:pointer;
    background:var(--panel); color:var(--body); border:1px solid var(--border);
    border-radius:5px; font:inherit; font-size:10px; padding:2px 7px; opacity:0; transition:opacity .12s;
  }
  #doc pre:hover .copy{opacity:1;}
  .copy:hover{color:var(--text);}
  #tocPanel{
    position:fixed; top:0; left:0; height:100%; width:62%; max-width:420px;
    background:var(--panel); border-right:1px solid var(--border);
    transform:translateX(-100%); transition:transform .18s ease;
    overflow:auto; padding:18px 16px; z-index:10;
  }
  #tocPanel.open{transform:translateX(0);}
  #tocPanel .toc-head{color:var(--accent); font-size:11px; text-transform:uppercase; letter-spacing:.1em; margin-bottom:10px;}
  #toc a{display:block; color:var(--body); text-decoration:none; font-size:13px; padding:5px 7px; border-radius:6px;}
  #toc a:hover{background:var(--code-bg); color:var(--text);}
  #toc a.lvl-h1{color:var(--text); font-weight:700; margin-top:6px;}
  #toc a.lvl-h2{padding-left:16px;}
  #toc a.lvl-h3{padding-left:28px; font-size:12px;}
</style>
</head>
<body>
  <div id="tocPanel"><div class="toc-head">contents</div><div id="toc"></div></div>
  <div id="eyebrow"></div>
  <div id="doc"></div>
  <script src="markdown-it.min.js"></script>
  <script>
    let md = null;
    let zoom = 1;

    function post(m){ try{ window.webkit.messageHandlers.control.postMessage(m); }catch(e){} }
    function setZoom(z){ zoom = Math.max(0.6, Math.min(2.5, z)); document.body.style.zoom = zoom; }

    function applyTheme(t){
      const r = document.documentElement.style;
      for(const k in t){ r.setProperty('--'+k, t[k]); }
    }

    function buildTOC(){
      const toc = document.getElementById('toc');
      toc.innerHTML = '';
      const hs = document.querySelectorAll('#doc h1,#doc h2,#doc h3');
      hs.forEach((h,i)=>{
        const id = 'h'+i; h.id = id;
        const a = document.createElement('a');
        a.href = '#'+id; a.textContent = h.textContent;
        a.className = 'lvl-'+h.tagName.toLowerCase();
        a.onclick = (e)=>{ e.preventDefault();
          document.getElementById(id).scrollIntoView({behavior:'smooth'}); toggleTOC(false); };
        toc.appendChild(a);
      });
    }

    function attachCopy(){
      document.querySelectorAll('#doc pre').forEach(pre=>{
        if(pre.querySelector('.copy')) return;
        const b = document.createElement('button');
        b.className = 'copy'; b.textContent = 'copy';
        b.onclick = ()=>{ post({action:'copy', text: pre.innerText.replace(/copy$/,'')});
          b.textContent = 'copied'; setTimeout(()=>b.textContent='copy', 1200); };
        pre.appendChild(b);
      });
    }

    function toggleTOC(force){
      const t = document.getElementById('tocPanel');
      const open = (force === undefined) ? !t.classList.contains('open') : force;
      t.classList.toggle('open', open);
    }

    function renderDoc(text, meta){
      if(!md) md = window.markdownit({html:false, linkify:true});
      document.getElementById('eyebrow').textContent =
        (meta.kind || 'doc') + ' · ' + (meta.name || '');
      const doc = document.getElementById('doc');
      const trimmed = (text || '').trim();
      doc.innerHTML = trimmed ? md.render(text) : '<p class="empty">(empty)</p>';
      buildTOC(); attachCopy(); setZoom(zoom);
    }

    function renderError(msg){
      document.getElementById('eyebrow').textContent = 'error';
      document.getElementById('doc').innerHTML =
        '<p class="empty">' + (msg || 'Could not read file') + '</p>';
    }

    document.addEventListener('keydown', (e)=>{
      if(e.key === 'Escape'){ post({action:'close'}); }
      else if(e.metaKey && (e.key === '=' || e.key === '+')){ e.preventDefault(); setZoom(zoom*1.1); }
      else if(e.metaKey && e.key === '-'){ e.preventDefault(); setZoom(zoom/1.1); }
      else if(e.metaKey && e.key === '0'){ e.preventDefault(); setZoom(1); }
      else if((e.key === 't' || e.key === 'T') && !e.metaKey){ toggleTOC(); }
    });
  </script>
</body>
</html>
```

- [ ] **Step 2: Smoke-test the template in a browser**

Run:
```bash
open bin/doc-overlay-web/template.html
```
Then in the browser's JS console, paste:
```js
applyTheme({bg:'#24273a',accent:'#c6a0f6',h:'#8aadf4',sub:'#7dc4e4',text:'#cad3f5',body:'#a5adcb',code:'#a6da95','code-bg':'#181926',panel:'#1e2030',border:'#363a4f'});
renderDoc("# Title\n\n## Section\n\nBody text.\n\n```\nopen -a Firefox\n```\n\n### Sub\n\n- one\n- two", {name:'demo.md', kind:'spec'});
```
Expected: title at 30px, "Section" in blue, "Sub" smaller in teal, a code block (hover → `copy` button). Press `t` → contents drawer slides in; click a heading → scrolls. ⌘+/⌘- resize.

- [ ] **Step 3: Commit**

```bash
git add bin/doc-overlay-web/template.html
git commit -m "feat(doc-overlay): add themed render template (type scale, TOC, copy, scale)"
```

---

## Task 3: The Swift binary

**Files:**
- Create: `bin/doc-overlay.swift`

- [ ] **Step 1: Create the Swift source**

Write `bin/doc-overlay.swift` with this exact content:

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

// JSON-encode a Swift string into a safe JS string literal ("...").
func jsString(_ s: String) -> String {
  let data = (try? JSONSerialization.data(withJSONObject: [s])) ?? Data("[\"\"]".utf8)
  let arr = String(data: data, encoding: .utf8) ?? "[\"\"]"
  return String(arr.dropFirst().dropLast())   // strip surrounding [ ]
}

// ---- theme (DOC_* env → CSS vars, Macchiato defaults) --------------------
let THEME: [(String,String)] = [
  ("bg",      env("DOC_BG", "24273a")),
  ("panel",   env("DOC_PANEL", "1e2030")),
  ("code-bg", env("DOC_CODE_BG", "181926")),
  ("border",  env("DOC_BORDER", "363a4f")),
  ("text",    env("DOC_TEXT", "cad3f5")),
  ("body",    env("DOC_BODY", "a5adcb")),
  ("h",       env("DOC_H", "8aadf4")),
  ("sub",     env("DOC_SUB", "7dc4e4")),
  ("accent",  env("DOC_ACCENT", "c6a0f6")),
  ("code",    env("DOC_CODE", "a6da95")),
]
func themeObjectLiteral() -> String {
  let pairs = THEME.map { "'\($0.0)':'#\($0.1)'" }.joined(separator: ",")
  return "{\(pairs)}"
}
let bgColor = hexColor(env("DOC_BG", "24273a"), NSColor(srgbRed:0.14,green:0.15,blue:0.23,alpha:1))
let panelColor = hexColor(env("DOC_PANEL", "1e2030"), NSColor.darkGray)
let accentColor = hexColor(env("DOC_ACCENT", "c6a0f6"), NSColor.purple)
let bodyColor = hexColor(env("DOC_BODY", "a5adcb"), NSColor.lightGray)

// ---- input ---------------------------------------------------------------
let args = CommandLine.arguments
guard args.count >= 2 else {
  FileHandle.standardError.write("usage: doc-overlay-bin <file>\n".data(using:.utf8)!)
  exit(2)
}
let path = args[1]
let fileURL = URL(fileURLWithPath: path)
let docName = fileURL.lastPathComponent
let markdown = try? String(contentsOf: fileURL, encoding: .utf8)
let lowerPath = path.lowercased()
let kind = (lowerPath.contains("/plans/") || lowerPath.contains("-plan")) ? "plan"
         : (lowerPath.contains("/specs/") || lowerPath.contains("spec")) ? "spec" : "doc"

let assetsDir = env("DOC_ASSETS",
  (NSHomeDirectory() as NSString).appendingPathComponent("dotfiles/bin/doc-overlay-web"))
let templateURL = URL(fileURLWithPath: (assetsDir as NSString).appendingPathComponent("template.html"))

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

// ---- JS → native bridge (close / copy) -----------------------------------
final class Bridge: NSObject, WKScriptMessageHandler {
  func userContentController(_ u: WKUserContentController, didReceive m: WKScriptMessage) {
    guard let d = m.body as? [String:Any], let action = d["action"] as? String else { return }
    switch action {
    case "close":
      NSApp.terminate(nil)
    case "copy":
      if let t = d["text"] as? String {
        let pb = NSPasteboard.general; pb.clearContents(); pb.setString(t, forType: .string)
      }
    default: break
    }
  }
}

// ---- open external links in the default browser, render on load ----------
final class Nav: NSObject, WKNavigationDelegate {
  func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction,
               decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
    if let url = a.request.url, let scheme = url.scheme,
       scheme == "http" || scheme == "https" {
      NSWorkspace.shared.open(url)
      decisionHandler(.cancel); return
    }
    decisionHandler(.allow)
  }
  func webView(_ w: WKWebView, didFinish n: WKNavigation!) {
    w.evaluateJavaScript("applyTheme(\(themeObjectLiteral()))")
    if let md = markdown {
      w.evaluateJavaScript("renderDoc(\(jsString(md)), {name:\(jsString(docName)), kind:\(jsString(kind))})")
    } else {
      w.evaluateJavaScript("renderError(\(jsString("Couldn't read \(path)")))")
    }
  }
}

// ---- app -----------------------------------------------------------------
let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let screen = NSScreen.main ?? NSScreen.screens.first!
let winW: CGFloat = 680
let winH: CGFloat = min(screen.visibleFrame.height * 0.82, 980)
let barH: CGFloat = 40

let panel = KeyPanel(contentRect: NSRect(x: 0, y: 0, width: winW, height: winH),
                     styleMask: [.borderless, .titled, .fullSizeContentView],
                     backing: .buffered, defer: false)
panel.titleVisibility = .hidden
panel.titlebarAppearsTransparent = true
panel.styleMask.remove(.titled)         // keep borderless look, drop the system bar
panel.level = .floating
panel.isOpaque = false
panel.backgroundColor = .clear
panel.hasShadow = true

let container = NSView(frame: NSRect(x: 0, y: 0, width: winW, height: winH))
container.wantsLayer = true
container.layer?.backgroundColor = bgColor.cgColor
container.layer?.cornerRadius = 14
container.layer?.masksToBounds = true

// title bar
let bar = DragBar(frame: NSRect(x: 0, y: winH - barH, width: winW, height: barH))
bar.wantsLayer = true
bar.layer?.backgroundColor = panelColor.cgColor
bar.autoresizingMask = [.width, .minYMargin]

let tocBtn = NSButton(frame: NSRect(x: 10, y: 8, width: 26, height: 24))
tocBtn.title = "☰"; tocBtn.isBordered = false; tocBtn.contentTintColor = bodyColor
tocBtn.font = NSFont.systemFont(ofSize: 14)

let titleLabel = NSTextField(labelWithString: "\(kind) · \(docName)")
titleLabel.frame = NSRect(x: 40, y: 10, width: winW - 90, height: 20)
titleLabel.font = NSFont.monospacedSystemFont(ofSize: 11.5, weight: .semibold)
titleLabel.textColor = accentColor
titleLabel.autoresizingMask = [.width]
titleLabel.lineBreakMode = .byTruncatingMiddle

let closeBtn = NSButton(frame: NSRect(x: winW - 32, y: 8, width: 24, height: 24))
closeBtn.title = "✕"; closeBtn.isBordered = false; closeBtn.contentTintColor = bodyColor
closeBtn.font = NSFont.systemFont(ofSize: 13)
closeBtn.autoresizingMask = [.minXMargin]

bar.addSubview(tocBtn); bar.addSubview(titleLabel); bar.addSubview(closeBtn)

// webview
let cfg = WKWebViewConfiguration()
let bridge = Bridge()
cfg.userContentController.add(bridge, name: "control")
let web = WKWebView(frame: NSRect(x: 0, y: 0, width: winW, height: winH - barH), configuration: cfg)
web.autoresizingMask = [.width, .height]
web.setValue(false, forKey: "drawsBackground")
let nav = Nav()
web.navigationDelegate = nav

// button actions (closures via a tiny target)
final class Actions: NSObject {
  @objc func close() { NSApp.terminate(nil) }
  @objc func toc()   { web.evaluateJavaScript("toggleTOC()") }
}
let actions = Actions()
closeBtn.target = actions; closeBtn.action = #selector(Actions.close)
tocBtn.target = actions;  tocBtn.action  = #selector(Actions.toc)

container.addSubview(web)
container.addSubview(bar)
panel.contentView = container

web.loadFileURL(templateURL, allowingReadAccessTo: URL(fileURLWithPath: assetsDir, isDirectory: true))

panel.center()
panel.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)
app.run()
```

- [ ] **Step 2: Compile it**

Run:
```bash
swiftc -O bin/doc-overlay.swift -o /tmp/doc-overlay-bin && echo COMPILED
```
Expected: `COMPILED` (no errors). If the compiler flags an unused-variable or API mismatch, fix inline and recompile.

- [ ] **Step 3: Manual smoke test against the real spec**

Run:
```bash
DOC_ASSETS="$PWD/bin/doc-overlay-web" \
/tmp/doc-overlay-bin docs/superpowers/specs/2026-06-05-doc-overlay-design.md
```
Expected: a floating Macchiato card; title bar shows `spec · 2026-06-05-doc-overlay-design.md` + `✕`; headings step h1→h2→h3; press `t` → contents drawer with this spec's headings; click one → scrolls; hover a code block → `copy`; ⌘+/⌘- resize; click another app → card stays floating; `esc` or `✕` closes.

- [ ] **Step 4: Manual error-path check**

Run:
```bash
DOC_ASSETS="$PWD/bin/doc-overlay-web" /tmp/doc-overlay-bin /nope/missing.md
```
Expected: card shows `error` eyebrow and "Couldn't read …" — no crash. Close it.

- [ ] **Step 5: Commit**

```bash
git add bin/doc-overlay.swift
git commit -m "feat(doc-overlay): add WKWebView panel binary (themed, persistent, bridged)"
```

---

## Task 4: The shell wrapper (TDD)

**Files:**
- Create: `bin/doc-overlay`
- Test: `test/doc-overlay.bats`

- [ ] **Step 1: Write the failing test**

Write `test/doc-overlay.bats` with this exact content:

```bash
#!/usr/bin/env bats

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  SUT="$REPO/bin/doc-overlay"
  export DOTFILES="$BATS_TEST_TMPDIR/df"
  export DOC_OVERLAY_STATE="$BATS_TEST_TMPDIR/state"
  mkdir -p "$DOTFILES/palettes" "$BATS_TEST_TMPDIR/bin"
  cp "$REPO"/palettes/macchiato.sh "$REPO"/palettes/mocha.sh "$DOTFILES/palettes/"
  # fake binary: prints the target + every DOC_* env var, then exits 0
  cat > "$BATS_TEST_TMPDIR/bin/doc-overlay-bin" <<'EOF'
#!/usr/bin/env bash
echo "TARGET=$1"
for v in DOC_BG DOC_PANEL DOC_CODE_BG DOC_BORDER DOC_TEXT DOC_BODY DOC_H DOC_SUB DOC_ACCENT DOC_CODE DOC_ASSETS; do
  echo "$v=${!v}"
done
EOF
  chmod +x "$BATS_TEST_TMPDIR/bin/doc-overlay-bin"
}

# fake `swap-palette --current` echoing $1, on PATH ahead of everything
stub_palette() {
  cat > "$BATS_TEST_TMPDIR/bin/swap-palette" <<EOF
#!/usr/bin/env bash
echo "$1"
EOF
  chmod +x "$BATS_TEST_TMPDIR/bin/swap-palette"
  export PATH="$BATS_TEST_TMPDIR/bin:$PATH"
}

@test "passes the target path through to the binary" {
  stub_palette macchiato
  echo "# doc" > "$BATS_TEST_TMPDIR/doc.md"
  run "$SUT" "$BATS_TEST_TMPDIR/doc.md"
  [ "$status" -eq 0 ]
  [[ "$output" == *"TARGET=$BATS_TEST_TMPDIR/doc.md"* ]]
}

@test "exports DOC_* colours sourced from the current palette" {
  stub_palette mocha
  echo "# doc" > "$BATS_TEST_TMPDIR/doc.md"
  run "$SUT" "$BATS_TEST_TMPDIR/doc.md"
  [ "$status" -eq 0 ]
  [[ "$output" == *"DOC_BG=1e1e2e"* ]]      # mocha BASE
  [[ "$output" == *"DOC_ACCENT=cba6f7"* ]]  # mocha MAUVE
}

@test "falls back to macchiato when swap-palette is unavailable" {
  export PATH="$BATS_TEST_TMPDIR/bin:$PATH"   # no swap-palette stub present
  echo "# doc" > "$BATS_TEST_TMPDIR/doc.md"
  run "$SUT" "$BATS_TEST_TMPDIR/doc.md"
  [ "$status" -eq 0 ]
  [[ "$output" == *"DOC_BG=24273a"* ]]        # macchiato BASE
}

@test "records the shown doc and reopens it with --last" {
  stub_palette macchiato
  echo "# doc" > "$BATS_TEST_TMPDIR/doc.md"
  run "$SUT" "$BATS_TEST_TMPDIR/doc.md"
  [ "$status" -eq 0 ]
  [ "$(cat "$DOC_OVERLAY_STATE/last")" = "$BATS_TEST_TMPDIR/doc.md" ]
  run "$SUT" --last
  [ "$status" -eq 0 ]
  [[ "$output" == *"TARGET=$BATS_TEST_TMPDIR/doc.md"* ]]
}

@test "--last with no history exits non-zero" {
  stub_palette macchiato
  run "$SUT" --last
  [ "$status" -ne 0 ]
}

@test "missing argument errors with usage" {
  stub_palette macchiato
  run "$SUT"
  [ "$status" -eq 2 ]
}
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `bats test/doc-overlay.bats`
Expected: FAIL (the SUT `bin/doc-overlay` does not exist yet). If `bats` is missing: `brew install bats-core`.

- [ ] **Step 3: Write the wrapper**

Write `bin/doc-overlay` with this exact content:

```bash
#!/usr/bin/env bash
# doc-overlay — open a markdown doc (spec/plan/explainer) in the floating
# themed reader. Mirrors bin/wallpaper-picker: the launch env (AeroSpace /
# a Claude hook) is minimal, so fix PATH, then pass the current palette's
# colours to the compiled overlay via DOC_* env. `--last` reopens the most
# recently shown doc.
set -euo pipefail

export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"
DOTFILES="${DOTFILES:-$HOME/dotfiles}"
STATE="${DOC_OVERLAY_STATE:-$HOME/.local/state/doc-overlay}"
LAST="$STATE/last"

# Resolve the target doc.
if [ "${1:-}" = "--last" ]; then
  target="$(cat "$LAST" 2>/dev/null || true)"
  if [ -z "$target" ]; then
    echo "doc-overlay: no recent doc to reopen" >&2
    exit 1
  fi
else
  target="${1:-}"
  if [ -z "$target" ]; then
    echo "usage: doc-overlay <file.md> | --last" >&2
    exit 2
  fi
fi

# Theme from the active palette (fall back to the macchiato slug).
slug="$(swap-palette --current 2>/dev/null || echo macchiato)"
[ -n "$slug" ] || slug=macchiato
if [ -f "$DOTFILES/palettes/$slug.sh" ]; then
  # shellcheck disable=SC1090
  . "$DOTFILES/palettes/$slug.sh"
fi
strip() { printf '%s' "${1#0xff}"; }
export DOC_BG="$(strip "${BASE:-}")"
export DOC_PANEL="$(strip "${MANTLE:-}")"
export DOC_CODE_BG="$(strip "${CRUST:-}")"
export DOC_BORDER="$(strip "${SURFACE0:-}")"
export DOC_TEXT="$(strip "${TEXT:-}")"
export DOC_BODY="$(strip "${SUBTEXT0:-}")"
export DOC_H="$(strip "${BLUE:-}")"
export DOC_SUB="$(strip "${SAPPHIRE:-}")"
export DOC_ACCENT="$(strip "${MAUVE:-}")"
export DOC_CODE="$(strip "${GREEN:-}")"
export DOC_ASSETS="$DOTFILES/bin/doc-overlay-web"

# Remember real files for `--last`.
if [ -f "$target" ]; then
  mkdir -p "$STATE"
  printf '%s' "$target" > "$LAST"
fi

exec doc-overlay-bin "$target"
```

- [ ] **Step 4: Make it executable and run the tests**

Run:
```bash
chmod +x bin/doc-overlay
bats test/doc-overlay.bats
```
Expected: all 6 tests PASS.

- [ ] **Step 5: Commit**

```bash
git add bin/doc-overlay test/doc-overlay.bats
git commit -m "feat(doc-overlay): add palette-sourcing wrapper + bats tests"
```

---

## Task 5: install.sh wiring

**Files:**
- Modify: `install.sh` (insert after the native-mission-control block, currently line 91, before the `# Claude workspace alerts` comment)

- [ ] **Step 1: Add the doc-overlay install block**

Insert these lines immediately after the `fi` that closes the `native-mission-control --off` block (line 91) and before `# Claude workspace alerts` (line 93):

```bash

# Doc overlay — a floating themed reader for the specs/plans/explainers Claude
# writes (bin/doc-overlay <file>; alt-g reopens the last one). Engine is bash;
# the overlay is a WebKit binary compiled from bin/doc-overlay.swift, rendering
# markdown from the vendored bin/doc-overlay-web/ assets.
chmod +x "$DOTFILES/bin/doc-overlay"
link "$DOTFILES/bin/doc-overlay" "$HOME/.local/bin/doc-overlay"
if command -v swiftc >/dev/null 2>&1; then
  swiftc -O "$DOTFILES/bin/doc-overlay.swift" -o "$HOME/.local/bin/doc-overlay-bin" \
    && echo "✓ compiled doc-overlay-bin" \
    || echo "⚠ doc-overlay compile failed (reader disabled)"
else
  echo "⚠ swiftc not found — skipping doc-overlay reader"
fi
```

- [ ] **Step 2: Run install and confirm the compile + symlink**

Run:
```bash
./install.sh 2>&1 | grep -E "doc-overlay"
```
Expected output includes:
```
✓ linked: /Users/dillards/.local/bin/doc-overlay → /Users/dillards/dotfiles/bin/doc-overlay
✓ compiled doc-overlay-bin
```

- [ ] **Step 3: Confirm the installed command works end-to-end**

Run:
```bash
doc-overlay docs/superpowers/specs/2026-06-05-doc-overlay-design.md
```
Expected: the reader opens via the PATH command (no env vars needed — the wrapper sets them). Close it.

- [ ] **Step 4: Commit**

```bash
git add install.sh
git commit -m "feat(doc-overlay): compile + symlink in install.sh"
```

---

## Task 6: AeroSpace keybind (⌥G)

**Files:**
- Modify: `aerospace/aerospace.toml` (insert after the wallpaper picker binding, line 165)

- [ ] **Step 1: Add the binding**

Insert after the `alt-w = ...` wallpaper binding (line 165) and before the `# Workspace overview overlay` comment (line 167):

```toml

# Doc overlay reader (alt-g, "glance") — reopen the most recent doc Claude
# wrote in the floating themed reader. Claude pops new docs itself via
# `doc-overlay <file>`; this re-summons the last one. See bin/doc-overlay.
alt-g = 'exec-and-forget /Users/dillards/.local/bin/doc-overlay --last'
```

- [ ] **Step 2: Reload AeroSpace and verify**

Run:
```bash
aerospace reload-config && echo RELOADED
```
Expected: `RELOADED` (no parse error). Then press **⌥G** — if a doc was shown earlier it reopens; if not, nothing happens (the wrapper exits 1 silently under `exec-and-forget`). Verify the happy path: `doc-overlay <some spec>` once, close it, then ⌥G reopens it.

- [ ] **Step 3: Commit**

```bash
git add aerospace/aerospace.toml
git commit -m "feat(doc-overlay): bind alt-g to reopen last doc"
```

---

## Task 7: Documentation + Claude trigger notes

**Files:**
- Modify: `docs/keymap.md` (add a row after the wallpaper/overview rows)
- Modify: `CHEATSHEET.md` (WM table + "This repo" table)
- Modify: `CLAUDE.md` (repo — canonical trigger note)
- Modify: `~/.claude-personal/CLAUDE.md` (global — after the `OMC:END` marker)
- Modify: `BACKLOG.md` (mark shipped)

- [ ] **Step 1: keymap.md — add the binding row**

In `docs/keymap.md`, add this row to the bindings table immediately after the "Open workspace overview" row (line 33):

```markdown
| Open last doc (Claude reader) | `alt + g` | reopens the most recent spec/plan/explainer Claude wrote in the floating themed reader (`bin/doc-overlay`); `t` jumps sections, `⌘+/⌘-` resize, `esc` closes |
```

- [ ] **Step 2: CHEATSHEET.md — add the WM row and repo row**

In `CHEATSHEET.md`, add to the "Window manager" table after the "Workspace overview" row (line 33):

```markdown
| Doc reader (last Claude doc) | ⌥G → scroll · t sections · ⌘+/− size · Esc close |
```

And add to the "This repo" table after the "Change wallpaper" row (line 118):

```markdown
| Read a Claude spec/plan | ⌥G (last doc), or `doc-overlay <file>` |
```

- [ ] **Step 3: Repo CLAUDE.md — add the canonical trigger note**

In `CLAUDE.md` (repo root), add this section immediately after the `## Reloading` section and before `## Active backlog`:

```markdown
## Showing me docs you write
When you finish writing a spec, an implementation plan, or a standalone
explainer I'll want to read, run `doc-overlay <file>` to pop it in the
floating themed reader instead of leaving it buried in the terminal. ⌥G
reopens the last one. This is the canonical copy of the trigger note; the
same instruction lives in my global Claude instructions.
```

- [ ] **Step 4: Global instructions — add the trigger note OUTSIDE the OMC block**

Append to `~/.claude-personal/CLAUDE.md`, **after** the final `<!-- OMC:END -->` line (so `omc update` won't clobber it):

```markdown

<!-- personal additions — kept outside the OMC block so `omc update` won't clobber them -->
## Doc overlay
When you finish writing a spec, an implementation plan, or a standalone
explainer the user will read, run `doc-overlay <file>` to open it in the
floating themed reader (a palette-tinted card; jump sections with `t`,
resize with ⌘+/⌘-, close with esc). The command is on PATH globally.
Canonical copy of this note lives in the dotfiles repo `CLAUDE.md`.
```

- [ ] **Step 5: BACKLOG.md — mark it shipped**

In `BACKLOG.md`, add this entry under "## Stage 6 …", after the "### E. Claude session alerts" block (ends line 125):

```markdown

### F. Claude doc-overlay reader  ✓ done 2026-06-05
- [x] A floating, palette-tinted **themed reader** for the specs / plans /
      explainers Claude writes: Claude runs `doc-overlay <file>` and a
      borderless WKWebView card floats on top — stepped heading typography,
      `t` to jump sections, copy-able code, ⌘+/⌘- live resize, persistent
      until esc/✕. ⌥G reopens the last doc. Palette-aware (re-tints on
      `swap-palette`). Clones the wallpaper-picker shell.
      Spec: docs/superpowers/specs/2026-06-05-doc-overlay-design.md
      Plan: docs/superpowers/plans/2026-06-05-doc-overlay.md
```

- [ ] **Step 6: Commit (repo files only — the global file is outside the repo)**

```bash
git add docs/keymap.md CHEATSHEET.md CLAUDE.md BACKLOG.md
git commit -m "docs(doc-overlay): document alt-g, trigger note, mark shipped"
```
(The `~/.claude-personal/CLAUDE.md` edit is not in this repo, so it is not staged — it takes effect immediately for future sessions.)

---

## Task 8: Full verification pass

**Files:** none (verification only)

- [ ] **Step 1: Run the wrapper test suite**

Run: `bats test/doc-overlay.bats`
Expected: 6 passing.

- [ ] **Step 2: Walk the spec's 10-step verification**

Run `doc-overlay docs/superpowers/specs/2026-06-05-doc-overlay-design.md` and confirm, in order:
1. Floating card; title bar shows the filename + ✕.
2. Headings step h1→h2→h3; body and code visually distinct; colors match the current palette.
3. `t` → TOC lists the headings; click → scrolls; `t` → hides.
4. Hover a code block → `copy`; click → `pbpaste` shows the snippet.
5. ⌘+ / ⌘- scale live (steps preserved); `esc` and `✕` both close.
6. Click to another app → card stays floating; refocus works.
7. `swap-palette mocha` → re-run → re-tinted to Mocha; `swap-palette macchiato` to restore.
8. `doc-overlay /nope.md` → themed error card, clean exit.
9. `doc-overlay --last` → reopens; `alt-g` does the same globally.
10. (Already covered by Task 5) fresh `./install.sh` compiled + symlinked it.

- [ ] **Step 3: Confirm the commit set is clean and scoped**

Run: `git log --oneline feat/doc-overlay ^main` and confirm only doc-overlay commits are present; `git status` shows no stray staged files from other features.

- [ ] **Step 4: Finish the branch**

Use the `superpowers:finishing-a-development-branch` skill to decide how to integrate (this repo is local-only; likely a merge to `main` + optional `tag-look`).

---

## Self-Review

**Spec coverage:** trigger (`doc-overlay`, Task 4/7) · WKWebView + vendored markdown-it (Tasks 1–3) · Generous type scale (Task 2 CSS) · persistent window + esc/✕ (Task 3) · toggle TOC (Task 2) · copy code (Task 2 + bridge Task 3) · ⌘± scaling (Task 2) · palette-aware `DOC_*` (Task 4 + Task 2/3 defaults) · `--last` + ⌥G (Task 4/6) · global+repo trigger note (Task 7) · edge cases: missing file (Task 3 Step 4), no-exec HTML (`html:false`, Task 2), no-swiftc (Task 5), no-palette fallback (Task 4 test) · install wiring (Task 5) · docs/keymap/cheatsheet/backlog (Task 7). All spec sections map to a task.

**Deviation from spec (intentional):** the spec named `docs/keymap.md` as the in-repo home for the trigger snippet; the plan instead keeps the canonical snippet in the repo `CLAUDE.md` (its natural home for "how Claude behaves here") and uses `keymap.md`/`CHEATSHEET.md` only for the ⌥G keybind. Same guarantee (re-appliable from the repo), better-placed.

**Placeholder scan:** no TBD/TODO; every code step contains complete file content; commands have expected output.

**Type/name consistency:** `DOC_BG/DOC_PANEL/DOC_CODE_BG/DOC_BORDER/DOC_TEXT/DOC_BODY/DOC_H/DOC_SUB/DOC_ACCENT/DOC_CODE/DOC_ASSETS` identical across wrapper (Task 4), Swift defaults (Task 3), and CSS var names (Task 2). JS bridge protocol `{action:'close'|'copy', text}` matches between `template.html` (`post(...)`) and Swift `Bridge`. `renderDoc/renderError/applyTheme/toggleTOC` defined in Task 2 and called from Task 3.
