import SwiftUI
import AppKit
import Combine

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

// ---- model ---------------------------------------------------------------
struct Wall: Identifiable { let id = UUID(); let path: String; let palette: String
  var name: String { (path as NSString).lastPathComponent } }

final class Model: ObservableObject {
  @Published var items: [Wall] = []
  @Published var sel: Int = 0
  let original: String
  let bg: Color, selColor: Color, accent: Color
  private var work: DispatchWorkItem?

  init() {
    bg = hexColor(ProcessInfo.processInfo.environment["WP_BG"] ?? "24273a",
                  Color(red:0.14,green:0.15,blue:0.23))
    selColor = hexColor(ProcessInfo.processInfo.environment["WP_SEL"] ?? "363a4f",
                        Color(red:0.21,green:0.23,blue:0.31))
    accent = hexColor(ProcessInfo.processInfo.environment["WP_ACCENT"] ?? "c6a0f6",
                      Color.purple)
    original = sh(["set-wallpaper", "--current"])

    let cur = sh(["swap-palette", "--current"])
    let order = ["latte","frappe","macchiato","mocha","tokyo-night","gruvbox","rose-pine","nord"]
    let sorted = order.sorted { (cur == $0 ? 0:1, $0) < (cur == $1 ? 0:1, $1) }
    var all: [Wall] = []
    for slug in sorted {
      let out = sh(["set-wallpaper", "--list", slug])
      for line in out.split(separator: "\n") where !line.isEmpty {
        all.append(Wall(path: String(line), palette: slug))
      }
    }
    items = all
  }

  func move(_ d: Int) {
    guard !items.isEmpty else { return }
    sel = max(0, min(items.count - 1, sel + d))
    preview()
  }

  private func preview() {  // debounced live-apply
    work?.cancel()
    let path = items[sel].path
    let w = DispatchWorkItem { sh(["set-wallpaper", path]) }
    work = w
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: w)
  }

  func commit() { work?.cancel(); if !items.isEmpty { sh(["set-wallpaper", items[sel].path]) }; quit() }
  func cancel() { work?.cancel(); if !original.isEmpty { sh(["set-wallpaper", original]) }; quit() }
  private func quit() { NSApp.terminate(nil) }
}

// ---- view ----------------------------------------------------------------
struct Cell: View {
  let wall: Wall; let selected: Bool; let accent: Color
  var body: some View {
    let img = NSImage(contentsOfFile: wall.path) ?? NSImage()
    return VStack(spacing: 4) {
      Image(nsImage: img).resizable().aspectRatio(contentMode: .fill)
        .frame(width: 150, height: 90).clipped().cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8)
          .stroke(selected ? accent : .clear, lineWidth: 3))
      Text(wall.name).font(.system(size: 10)).lineLimit(1)
        .foregroundColor(.white.opacity(selected ? 1 : 0.6))
    }.frame(width: 158)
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
      Text("← → ↑ ↓ browse · ⏎ keep · esc restore")
        .font(.system(size: 11)).foregroundColor(.white.opacity(0.5))
    }
    .padding(20)
    .frame(width: 720)
    .background(m.bg)
    .cornerRadius(14)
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
panel.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)

NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in
  switch e.keyCode {
  case 123: model.move(-1)            // ←
  case 124: model.move(1)             // →
  case 126: model.move(-4)            // ↑
  case 125: model.move(4)             // ↓
  case 36, 76: model.commit()         // return / enter
  case 53: model.cancel()             // esc
  default: break
  }
  return nil
}

app.run()
