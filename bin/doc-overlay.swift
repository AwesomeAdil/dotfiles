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
                     styleMask: [.borderless, .titled, .fullSizeContentView, .resizable],
                     backing: .buffered, defer: false)
panel.titleVisibility = .hidden
panel.titlebarAppearsTransparent = true
panel.styleMask.remove(.titled)         // keep borderless look, drop the system bar
panel.level = .floating
panel.isOpaque = false
panel.backgroundColor = .clear
panel.hasShadow = true
// Persistent reader: stay on screen when you click away to your editor.
// NSPanel hides itself on app deactivation by default — opt out so the doc
// keeps floating until esc/✕ (the whole point of this overlay).
panel.hidesOnDeactivate = false
// Allow dragging the window edges to resize; min size keeps it usable.
panel.minSize = NSSize(width: 420, height: 320)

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
