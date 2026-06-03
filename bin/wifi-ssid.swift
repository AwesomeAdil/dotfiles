// wifi-ssid — prints the current Wi-Fi network name (SSID) to stdout, or nothing.
//
// WHY THIS EXISTS: macOS 14+ redacts the SSID from every plain CLI tool
// (networksetup / ipconfig / system_profiler all return "<redacted>") unless the
// requesting process holds Location Services permission. This is the only way to
// read the real name. It must run from a SIGNED .app BUNDLE with a location usage
// description (TCC tracks the grant per bundle id, not per loose binary) — see
// bin/build-wifi-ssid, which packages + signs it.
//
// SAFETY: prints nothing on denied/unavailable, and bails after 4s so a status-
// bar poll can never hang. wifi.sh treats empty output as "no name" and shows
// the plain connected icon — so if a future macOS breaks this, the bar still
// works; just delete ~/.local/share/WifiSSID.app or revert wifi.sh.

import Foundation
import CoreWLAN
import CoreLocation

func printSSIDAndExit() {
    let ssid = CWWiFiClient.shared().interface()?.ssid() ?? ""
    // Write to a cache file. This helper is launched by a LaunchAgent so it is its
    // own TCC "responsible process" — the only context where macOS unredacts the
    // SSID (a child of sketchybar/shell gets "<redacted>"). wifi.sh reads the cache.
    let cache = (NSHomeDirectory() as NSString).appendingPathComponent(".cache/wifi-ssid")
    try? FileManager.default.createDirectory(
        atPath: (cache as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
    try? ssid.write(toFile: cache, atomically: true, encoding: .utf8)
    if !ssid.isEmpty { print(ssid) }
    exit(0)
}

final class Gate: NSObject, CLLocationManagerDelegate {
    let manager = CLLocationManager()

    func start() {
        manager.delegate = self
        handle(manager.authorizationStatus)
    }

    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        handle(m.authorizationStatus)
    }

    func handle(_ status: CLAuthorizationStatus) {
        switch status {
        case .authorizedAlways:
            printSSIDAndExit()
        case .notDetermined:
            manager.requestAlwaysAuthorization()   // shows the one-time prompt
        case .denied, .restricted:
            exit(0)
        default:
            printSSIDAndExit()                     // .authorized (legacy) / future
        }
    }
}

let gate = Gate()
gate.start()
// Never hang a status-bar poll.
DispatchQueue.main.asyncAfter(deadline: .now() + 4) { exit(0) }
RunLoop.main.run()
