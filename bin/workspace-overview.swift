import SwiftUI
import AppKit

// Workspace overview overlay — a Mission-Control-style 3x3 grid of all 9
// AeroSpace workspaces, each tile painted with the real app icons running
// there. alt-up opens it (see aerospace.toml). Arrows move, 1-9 / enter / click
// jump (`aerospace workspace N`), esc cancels. Themed from the live palette via
// env vars set by the bin/workspace-overview wrapper. Mirrors the structure of
// bin/wallpaper-picker.swift.
//
// Thumbnail seam: if ~/.cache/workspace-overview/<N>.png exists it's drawn as
// the tile background instead of the icon cluster — so the deferred
// capture-on-switch feature lights up tiles with no change here.

// ---- shell helper --------------------------------------------------------
@discardableResult
func sh(_ args: [String]) -> String {
  let p = Process()
  p.executableURL = URL(fileURLWithPath: "/usr/bin/env")
  p.arguments = args
  let pipe = Pipe(); p.standardOutput = pipe; p.standardError = Pipe()
  do { try p.run() } catch { return "" }
  let d = pipe.fileHandleForReading.readDataToEndOfFile()
  p.waitUntilExit()
  return String(data: d, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
}

func hexColor(_ hex: String, _ fallback: Color) -> Color {
  let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
  guard s.count == 6, let v = Int(s, radix: 16) else { return fallback }
  return Color(red: Double((v >> 16) & 0xff)/255.0,
               green: Double((v >> 8) & 0xff)/255.0,
               blue: Double(v & 0xff)/255.0)
}

// Assigned once the panel exists; lets Model.jump hide the overlay instantly.
var overlayPanel: NSPanel?

// ---- model ---------------------------------------------------------------
final class Model: ObservableObject {
  @Published var sel: Int          // 1..9, the highlighted tile
  let focused: Int                 // currently-active workspace
  let apps: [Int: [String]]        // workspace -> deduped bundle-ids
  let names: [Int: String]         // workspace -> custom title
  let thumbs: [Int: NSImage]       // workspace -> cached screenshot (if any)
  private var iconCache: [String: NSImage] = [:]
  let bg, sel_c, accent, fg, dim: Color

  init() {
    let env = ProcessInfo.processInfo.environment
    bg     = hexColor(env["WO_BG"]     ?? "24273a", Color(red:0.14,green:0.15,blue:0.23))
    sel_c  = hexColor(env["WO_SEL"]    ?? "363a4f", Color(red:0.21,green:0.23,blue:0.31))
    accent = hexColor(env["WO_ACCENT"] ?? "c6a0f6", Color.purple)
    fg     = hexColor(env["WO_FG"]     ?? "cad3f5", Color.white)
    dim    = hexColor(env["WO_DIM"]    ?? "6e738d", Color.gray)

    let f = Int(sh(["aerospace", "list-workspaces", "--focused"])) ?? 1
    focused = f
    sel = f

    // One pass over every window, grouped by workspace, deduped by bundle-id.
    var grouped: [Int: [String]] = [:]
    let raw = sh(["aerospace", "list-windows", "--all", "--format", "%{workspace}|%{app-bundle-id}"])
    for line in raw.split(separator: "\n") {
      let parts = line.split(separator: "|", maxSplits: 1, omittingEmptySubsequences: false)
      guard parts.count == 2, let ws = Int(parts[0].trimmingCharacters(in: .whitespaces)) else { continue }
      let bid = parts[1].trimmingCharacters(in: .whitespaces)
      guard !bid.isEmpty else { continue }
      var list = grouped[ws] ?? []
      if !list.contains(bid) { list.append(bid) }
      grouped[ws] = list
    }
    apps = grouped

    // Workspace titles, same file the bar + alt-shift-t use (N|Name per line).
    var nm: [Int: String] = [:]
    let namesPath = env["WO_NAMES"] ?? "\(NSHomeDirectory())/dotfiles/sketchybar/workspace_names"
    if let txt = try? String(contentsOfFile: namesPath, encoding: .utf8) {
      for line in txt.split(separator: "\n") {
        let parts = line.split(separator: "|", maxSplits: 1, omittingEmptySubsequences: false)
        if parts.count == 2, let n = Int(parts[0].trimmingCharacters(in: .whitespaces)) {
          nm[n] = parts[1].trimmingCharacters(in: .whitespaces)
        }
      }
    }
    names = nm

    // Thumbnail seam: load any cached per-workspace screenshots.
    var th: [Int: NSImage] = [:]
    let cache = "\(NSHomeDirectory())/.cache/workspace-overview"
    for n in 1...9 {
      let path = "\(cache)/\(n).png"
      if FileManager.default.fileExists(atPath: path), let img = NSImage(contentsOfFile: path) {
        th[n] = img
      }
    }
    thumbs = th
  }

  // Resolve a bundle-id to its app icon, memoized.
  func icon(_ bundleID: String) -> NSImage? {
    if let c = iconCache[bundleID] { return c }
    let ws = NSWorkspace.shared
    var img: NSImage?
    if let url = ws.urlForApplication(withBundleIdentifier: bundleID) {
      img = ws.icon(forFile: url.path)
    }
    let resolved = img ?? NSImage(named: NSImage.applicationIconName)
    if let r = resolved { iconCache[bundleID] = r }
    return resolved
  }

  func title(_ n: Int) -> String { names[n] ?? "Workspace \(n)" }

  // Grid navigation across the fixed 3x3 (cols/rows clamp at edges).
  func move(dx: Int, dy: Int) {
    var i = sel - 1
    let row = i / 3, col = i % 3
    if dx < 0, col > 0 { i -= 1 }
    if dx > 0, col < 2 { i += 1 }
    if dy < 0, row > 0 { i -= 3 }
    if dy > 0, row < 2 { i += 3 }
    sel = i + 1
  }

  func jump(_ n: Int) {
    // Vanish instantly, then switch off the main thread — the synchronous
    // aerospace call otherwise freezes the overlay on screen until it returns.
    overlayPanel?.orderOut(nil)
    DispatchQueue.global().async {
      sh(["aerospace", "workspace", "\(n)"])
      DispatchQueue.main.async { NSApp.terminate(nil) }
    }
  }
  func commit() { jump(sel) }
  func cancel() { NSApp.terminate(nil) }
}

// ---- views ---------------------------------------------------------------
struct Tile: View {
  let n: Int
  @ObservedObject var m: Model
  var selected: Bool { m.sel == n }
  var isFocused: Bool { m.focused == n }
  var bundles: [String] { m.apps[n] ?? [] }
  var empty: Bool { bundles.isEmpty }

  var body: some View {
    let labeled = m.thumbs[n] != nil || !empty   // scrim+name band only when there's content
    return ZStack(alignment: .topLeading) {
      RoundedRectangle(cornerRadius: 12)
        .fill(empty ? m.bg.opacity(0.35) : m.sel_c.opacity(selected ? 1 : 0.55))
      // Thumbnail if cached, else the app-icon cluster (held above the name band).
      if let thumb = m.thumbs[n] {
        Image(nsImage: thumb).resizable().aspectRatio(contentMode: .fill)
          .frame(width: 220, height: 148).clipped().cornerRadius(12)
      } else if !empty {
        HStack(spacing: 8) {
          ForEach(Array(bundles.prefix(4).enumerated()), id: \.offset) { _, b in
            if let ic = m.icon(b) {
              Image(nsImage: ic).resizable().frame(width: 42, height: 42)
            }
          }
          if bundles.count > 4 {
            Text("+\(bundles.count - 4)").font(.system(size: 15, weight: .semibold))
              .foregroundColor(m.fg.opacity(0.85))
          }
        }.frame(maxWidth: .infinity, maxHeight: .infinity).padding(.bottom, 34)
      }
      // Gentle dim on unselected occupied tiles so the selection clearly pops.
      if labeled && !selected {
        RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.24))
      }
      // Name band — prominent, with a dark scrim + shadow so it reads over any preview.
      VStack(spacing: 0) { Spacer()
        ZStack(alignment: .bottom) {
          if labeled {
            LinearGradient(colors: [.clear, .black.opacity(0.85)],
                           startPoint: .top, endPoint: .bottom).frame(height: 58)
          }
          Text(m.title(n))
            .font(.system(size: 15, weight: selected ? .bold : .semibold))
            .foregroundColor(empty ? m.dim : (selected ? m.accent : .white))
            .lineLimit(1).truncationMode(.tail)
            .shadow(color: .black.opacity(0.7), radius: 2, y: 1)
            .padding(.horizontal, 10).padding(.bottom, 10).frame(maxWidth: .infinity)
        }
      }
      // Number chip (top-left) — always legible on busy previews; accent when selected.
      Text("\(n)")
        .font(.system(size: 13, weight: .heavy))
        .foregroundColor(selected ? m.bg : (empty ? m.dim : .white))
        .padding(.horizontal, 7).padding(.vertical, 2)
        .background(RoundedRectangle(cornerRadius: 6)
          .fill(selected ? m.accent : Color.black.opacity(0.5)))
        .padding(8)
    }
    .frame(width: 220, height: 148)
    .overlay(RoundedRectangle(cornerRadius: 12)
      .stroke(selected ? m.accent : (isFocused ? m.accent.opacity(0.5) : Color.white.opacity(0.07)),
              lineWidth: selected ? 4 : 2))
    .shadow(color: selected ? m.accent.opacity(0.65) : .clear, radius: selected ? 11 : 0)
    .contentShape(Rectangle())
    .onTapGesture { m.jump(n) }
  }
}

struct ContentView: View {
  @ObservedObject var m: Model
  let cols = Array(repeating: GridItem(.fixed(220), spacing: 14), count: 3)
  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      Text("workspaces").font(.system(size: 18, weight: .semibold)).foregroundColor(m.accent)
      LazyVGrid(columns: cols, spacing: 14) {
        ForEach(1...9, id: \.self) { Tile(n: $0, m: m) }
      }
      Text("← → ↑ ↓ move · 1-9 jump · ⏎ go · esc")
        .font(.system(size: 12)).foregroundColor(m.fg.opacity(0.5))
        .frame(maxWidth: .infinity, alignment: .center)
    }
    .padding(24)
    .background(m.bg)
    .cornerRadius(18)
  }
}

// ---- app -----------------------------------------------------------------
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let model = Model()

let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 736, height: 600),
                    styleMask: [.borderless, .nonactivatingPanel],
                    backing: .buffered, defer: false)
panel.level = .floating
panel.isOpaque = false
panel.backgroundColor = .clear
panel.hasShadow = true
panel.contentView = NSHostingView(rootView: ContentView(m: model))
// Center horizontally; sit a touch below vertical center (NSWindow.center()
// biases high). Uses visibleFrame so the menu bar / dock are accounted for.
if let scr = NSScreen.main {
  let vf = scr.visibleFrame
  let x = vf.minX + (vf.width  - panel.frame.width)  / 2
  let y = vf.minY + (vf.height - panel.frame.height) / 2 - 18
  panel.setFrameOrigin(NSPoint(x: x, y: y))
} else {
  panel.center()
}
overlayPanel = panel
panel.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)

// Auto-dismiss when focus leaves the overlay (click another window / switch
// apps). A borderless panel usually never becomes the "key window", so
// didResignKey won't fire — instead watch app deactivation plus any global
// mouse-down outside us. Deferred a tick so the initial activation doesn't trip it.
DispatchQueue.main.async {
  NotificationCenter.default.addObserver(forName: NSApplication.didResignActiveNotification,
                                         object: nil, queue: .main) { _ in NSApp.terminate(nil) }
  NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { _ in
    NSApp.terminate(nil)
  }
}

// number-row keycodes -> workspace
let numKey: [UInt16: Int] = [18:1, 19:2, 20:3, 21:4, 23:5, 22:6, 26:7, 28:8, 25:9]

NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in
  switch e.keyCode {
  case 123: model.move(dx: -1, dy: 0)   // ←
  case 124: model.move(dx:  1, dy: 0)   // →
  case 126: model.move(dx: 0, dy: -1)   // ↑
  case 125: model.move(dx: 0, dy:  1)   // ↓
  case 36, 76: model.commit()           // return / enter
  case 53: model.cancel()               // esc
  default:
    if let n = numKey[e.keyCode] { model.jump(n) }
  }
  return nil
}

app.run()
