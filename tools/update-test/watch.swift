// Measure one scratch launch through Launch Services, without activating the app.
import AppKit

let args = CommandLine.arguments
guard args.count == 3, ["without", "with"].contains(args[2]) else { exit(1) }
let root = URL(filePath: args[1])
guard root.deletingLastPathComponent().path == "/private/tmp", root.lastPathComponent.hasPrefix("zonu-proof-") else { exit(1) }
let path = root.appending(path: args[2] + "/Zonu.app")
guard Bundle(url: path)?.bundleIdentifier?.hasPrefix("nu.zo.proof") == true else { exit(1) }
let config = NSWorkspace.OpenConfiguration()
config.activates = false
config.createsNewApplicationInstance = true
config.environment = ["ZONU_HOME": root.path + "/stable", "ZONU_NIGHTLY_HOME": root.path + "/nightly"]
let launched = DispatchSemaphore(value: 0)
nonisolated(unsafe) var result: NSRunningApplication?
func now() -> Double { Double(DispatchTime.now().uptimeNanoseconds) / 1e6 }
let start = now()
NSWorkspace.shared.openApplication(at: path, configuration: config) { app, _ in result = app; launched.signal() }
guard launched.wait(timeout: .now() + 8) == .success, let app = result else { exit(2) }
let pid = app.processIdentifier
var shown = -1.0
while now() - start < 8000 {
    let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] ?? []
    if windows.contains(where: { ($0["kCGWindowOwnerPID"] as? pid_t) == pid &&
        (($0["kCGWindowBounds"] as? [String: Any])?["Width"] as? Double ?? 0) > 400 }) {
        shown = now() - start
        break
    }
    usleep(500)
}
usleep(120000)
let end = now()
guard app.terminate() else { exit(3) }
while kill(pid, 0) == 0 && now() - end < 8000 { usleep(500) }
guard shown > 0, kill(pid, 0) != 0 else { exit(4) }
print(shown, now() - end)
