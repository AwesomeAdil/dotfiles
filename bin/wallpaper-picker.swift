import SwiftUI
import AppKit
import Combine
import ImageIO

// ---- shell helpers -------------------------------------------------------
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

// ---- thumbnails ----------------------------------------------------------
// Decode a downscaled thumbnail via ImageIO rather than loading full-res
// wallpapers (often 4-6K) just to draw 150pt tiles. Cached + loaded off the
// main thread so the grid paints instantly and scrolls smoothly.
let thumbCache = NSCache<NSString, NSImage>()
func loadThumb(_ path: String, maxPx: Int = 320) -> NSImage? {
  if let c = thumbCache.object(forKey: path as NSString) { return c }
  let url = URL(fileURLWithPath: path) as CFURL
  guard let src = CGImageSourceCreateWithURL(url, nil),
        let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, [
          kCGImageSourceCreateThumbnailFromImageAlways: true,
          kCGImageSourceCreateThumbnailWithTransform: true,
          kCGImageSourceThumbnailMaxPixelSize: maxPx,
        ] as CFDictionary)
  else { return nil }
  let img = NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
  thumbCache.setObject(img, forKey: path as NSString)
  return img
}

// ---- model ---------------------------------------------------------------
struct Wall: Identifiable { let id = UUID(); let path: String; let palette: String
  var name: String { (path as NSString).lastPathComponent } }

final class Model: ObservableObject {
  @Published var items: [Wall] = []
  @Published var sel: Int = 0
  let bg: Color, selColor: Color, accent: Color
  private(set) var isClosing = false

  init() {
    bg = hexColor(ProcessInfo.processInfo.environment["WP_BG"] ?? "24273a",
                  Color(red:0.14,green:0.15,blue:0.23))
    selColor = hexColor(ProcessInfo.processInfo.environment["WP_SEL"] ?? "363a4f",
                        Color(red:0.21,green:0.23,blue:0.31))
    accent = hexColor(ProcessInfo.processInfo.environment["WP_ACCENT"] ?? "c6a0f6",
                      Color.purple)

    // Scan the palette folders directly (FileManager, not 8 `--list` shells)
    // so the window can appear immediately. Current palette first.
    let cur = sh(["swap-palette", "--current"])
    let order = ["latte","frappe","macchiato","mocha","tokyo-night","gruvbox","rose-pine","nord"]
    let sorted = order.sorted { (cur == $0 ? 0:1, $0) < (cur == $1 ? 0:1, $1) }
    let base = (NSHomeDirectory() as NSString).appendingPathComponent("Pictures/Wallpapers")
    let exts: Set<String> = ["jpg","jpeg","png","heic"]
    var all: [Wall] = []
    for slug in sorted {
      let dir = (base as NSString).appendingPathComponent(slug)
      let files = (try? FileManager.default.contentsOfDirectory(atPath: dir)) ?? []
      for f in files.sorted() where exts.contains((f as NSString).pathExtension.lowercased()) {
        all.append(Wall(path: (dir as NSString).appendingPathComponent(f), palette: slug))
      }
    }
    items = all
  }

  // Browsing only moves the highlight — the desktop is left untouched until a
  // deliberate ⏎. No subprocess churn, no flicker.
  func move(_ d: Int) {
    guard !items.isEmpty else { return }
    sel = max(0, min(items.count - 1, sel + d))
  }

  func beginClosing() { isClosing = true }
  // esc / focus-loss: nothing was applied while browsing, so just close.
  func cancel() { guard !isClosing else { return }; isClosing = true; NSApp.terminate(nil) }
}

// ---- focus handling ------------------------------------------------------
// The key handler below is a *local* monitor, so it only fires while the panel
// is the key window. The moment focus leaves the overlay (click-away, Space
// switch, a notification) the keyboard goes dead and the borderless panel is
// stranded on screen with no way to dismiss it — the "hang". Treat losing
// focus like esc: close. Arm only after the panel has actually become key/
// active so a flicker during launch can't close it prematurely.
final class FocusWatcher: NSObject, NSWindowDelegate {
  let model: Model
  private var armed = false
  init(_ m: Model) {
    model = m
    super.init()
    let nc = NotificationCenter.default
    nc.addObserver(self, selector: #selector(appActive),
                   name: NSApplication.didBecomeActiveNotification, object: nil)
    nc.addObserver(self, selector: #selector(appResigned),
                   name: NSApplication.didResignActiveNotification, object: nil)
  }
  @objc private func appActive()   { armed = true }
  @objc private func appResigned() { if armed { model.cancel() } }
  func windowDidBecomeKey(_ n: Notification) { armed = true }
  func windowDidResignKey(_ n: Notification) { if armed { model.cancel() } }
}

// ---- views ---------------------------------------------------------------
struct Cell: View {
  let wall: Wall; let selected: Bool; let accent: Color
  @State private var img: NSImage?
  var body: some View {
    VStack(spacing: 4) {
      ZStack {
        Rectangle().fill(.white.opacity(0.05))
        if let img {
          Image(nsImage: img).resizable().aspectRatio(contentMode: .fill)
        }
      }
      .frame(width: 150, height: 90).clipped().cornerRadius(8)
      .overlay(RoundedRectangle(cornerRadius: 8)
        .stroke(selected ? accent : .clear, lineWidth: 3))
      Text(wall.name).font(.system(size: 10)).lineLimit(1)
        .foregroundColor(.white.opacity(selected ? 1 : 0.6))
    }
    .frame(width: 158)
    .task(id: wall.path) {
      let p = wall.path
      let loaded = await Task.detached(priority: .userInitiated) { loadThumb(p) }.value
      if !Task.isCancelled { img = loaded }
    }
  }
}

struct ContentView: View {
  @ObservedObject var m: Model
  let cols = Array(repeating: GridItem(.fixed(158), spacing: 12), count: 4)
  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text("wallpaper").font(.system(size: 16, weight: .semibold))
        .foregroundColor(m.accent)
      if m.items.isEmpty {
        Text("No wallpapers yet — drop images into ~/Pictures/Wallpapers/<palette>/")
          .foregroundColor(.white.opacity(0.7)).padding(.vertical, 30)
      } else {
        ScrollView {
          LazyVGrid(columns: cols, spacing: 12) {
            ForEach(Array(m.items.enumerated()), id: \.element.id) { i, w in
              Cell(wall: w, selected: i == m.sel, accent: m.accent)
            }
          }
        }.frame(maxHeight: 460)
      }
      Text("← → ↑ ↓ browse · ⏎ apply · esc close")
        .font(.system(size: 11)).foregroundColor(.white.opacity(0.5))
    }
    .padding(20)
    .frame(width: 720)
    .background(m.bg)
    .cornerRadius(14)
  }
}

// Crossfade played when a wallpaper is applied, hosted in a window pinned at
// the desktop layer (below app windows, above the real wallpaper). The new
// image fades in over the still-current desktop, so the change happens subtly
// in the background — no windows are covered or disturbed. Only once the fade
// has fully landed do we set the real desktop and close, revealing an identical
// result.
struct WallpaperFade: View {
  let toPath: String
  let done: () -> Void
  @State private var show = false
  var body: some View {
    ZStack {
      if let t = NSImage(contentsOfFile: toPath) {
        Image(nsImage: t).resizable().aspectRatio(contentMode: .fill)
          .opacity(show ? 1 : 0)
      }
    }
    .ignoresSafeArea()
    .onAppear {
      withAnimation(.easeInOut(duration: 1.0)) { show = true }
      DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
        // Fade has landed; our opaque new image now covers the desktop. Set the
        // real wallpaper underneath, then hold briefly so WallpaperAgent has
        // finished *rendering* it before we close — `set picture` returns before
        // the desktop pixels update, so closing immediately flashes the old one.
        DispatchQueue.global(qos: .userInitiated).async {
          sh(["set-wallpaper", toPath])
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { done() }
        }
      }
    }
  }
}

// ---- app -----------------------------------------------------------------
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let model = Model()

let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 720, height: 560),
                    styleMask: [.borderless, .nonactivatingPanel],
                    backing: .buffered, defer: false)
panel.level = .floating
panel.isOpaque = false
panel.backgroundColor = .clear
panel.hasShadow = true
panel.contentView = NSHostingView(rootView: ContentView(m: model))
panel.center()
let focus = FocusWatcher(model)
panel.delegate = focus
panel.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)

// ⏎: dismiss the picker, then crossfade to the selected wallpaper in a window
// pinned at the desktop layer so the change happens behind the user's windows.
var fadeWindow: NSWindow?
func commitSelection() {
  guard !model.isClosing, !model.items.isEmpty else { return }
  model.beginClosing()
  let toPath = model.items[model.sel].path
  let screen = panel.screen ?? NSScreen.main ?? NSScreen.screens.first!
  panel.orderOut(nil)   // remove the picker so the fade shows behind the windows

  let w = NSWindow(contentRect: screen.frame, styleMask: [.borderless],
                   backing: .buffered, defer: false)
  // Just below the desktop icons — above the wallpaper, below every app window.
  w.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) - 1)
  w.isOpaque = false
  w.backgroundColor = .clear
  w.hasShadow = false
  w.ignoresMouseEvents = true
  w.collectionBehavior = [.canJoinAllSpaces, .stationary]
  w.contentView = NSHostingView(rootView:
    WallpaperFade(toPath: toPath) { NSApp.terminate(nil) })
  w.setFrame(screen.frame, display: true)
  w.orderFront(nil)
  fadeWindow = w
}

NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in
  switch e.keyCode {
  case 123: model.move(-1)            // ←
  case 124: model.move(1)             // →
  case 126: model.move(-4)            // ↑
  case 125: model.move(4)             // ↓
  case 36, 76: commitSelection()      // return / enter
  case 53: model.cancel()             // esc
  default: break
  }
  return nil
}

app.run()
