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
let excludeFile = env("NOTE_EXCLUDE_FILE",
  (NSHomeDirectory() as NSString).appendingPathComponent("dotfiles/note-overlay/exclude"))
let stateDir = env("STATE",
  (NSHomeDirectory() as NSString).appendingPathComponent(".local/state/note-overlay"))
let lastFolderFile = (stateDir as NSString).appendingPathComponent("last")
let assetsDir = env("NOTE_ASSETS",
  (NSHomeDirectory() as NSString).appendingPathComponent("dotfiles/bin/note-overlay-web"))
let templateURL = URL(fileURLWithPath: (assetsDir as NSString).appendingPathComponent("template.html"))

// ---- vault / folder / state IO -------------------------------------------
let excludedDirs: Set<String> = [".obsidian", ".omc", ".trash", "attachments"]

// User-configured folders to hide from the list (vault-relative paths, one per
// line, # comments; trailing slash tolerated). e.g. "Reading Dashboard".
func readExcludes() -> [String] {
  guard let raw = try? String(contentsOfFile: excludeFile, encoding: .utf8) else { return [] }
  return raw.split(separator: "\n", omittingEmptySubsequences: true)
    .map { $0.trimmingCharacters(in: .whitespaces) }
    .map { $0.hasSuffix("/") ? String($0.dropLast()) : $0 }
    .filter { !$0.isEmpty && !$0.hasPrefix("#") }
}

func scanNotes() -> [[String: Any]] {
  let fm = FileManager.default
  let excludes = readExcludes()
  var out: [[String: Any]] = []
  let keys: Set<URLResourceKey> = [.contentModificationDateKey, .isDirectoryKey]
  guard let en = fm.enumerator(at: vaultURL, includingPropertiesForKeys: Array(keys),
                               options: [], errorHandler: nil) else { return out }
  let base = vaultURL.path.hasSuffix("/") ? vaultURL.path : vaultURL.path + "/"
  func relPath(_ url: URL) -> String {
    let p = url.path
    return p.hasPrefix(base) ? String(p.dropFirst(base.count)) : p
  }
  for case let url as URL in en {
    let rv = try? url.resourceValues(forKeys: keys)
    let name = url.lastPathComponent
    if rv?.isDirectory == true {
      if name.hasPrefix(".") || excludedDirs.contains(name) { en.skipDescendants(); continue }
      let r = relPath(url)
      if excludes.contains(where: { r == $0 || r.hasPrefix($0 + "/") }) { en.skipDescendants() }
      continue
    }
    guard url.pathExtension.lowercased() == "md" else { continue }
    let mtime = rv?.contentModificationDate?.timeIntervalSince1970 ?? 0
    out.append(["path": relPath(url),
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
