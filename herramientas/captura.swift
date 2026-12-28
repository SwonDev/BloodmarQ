// Captura la ventana principal de un proceso: captura <pid> <salida.png>
import CoreGraphics
import Foundation
let pid = Int32(CommandLine.arguments[1])!
let lista = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as! [[String: Any]]
let propias = lista.filter {
    ($0["kCGWindowOwnerPID"] as? Int32) == pid && (($0["kCGWindowLayer"] as? Int) ?? 0) < 26
        && ($0["kCGWindowIsOnscreen"] as? Bool) == true
}
func area(_ w: [String: Any]) -> Double {
    let b = w["kCGWindowBounds"] as! [String: Double]
    return b["Width"]! * b["Height"]!
}
guard let v = propias.max(by: { area($0) < area($1) }), let n = v["kCGWindowNumber"] as? Int else {
    print("sin ventana visible"); exit(1)
}
let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
p.arguments = ["-x", "-o", "-l\(n)", CommandLine.arguments[2]]
try p.run(); p.waitUntilExit()
exit(p.terminationStatus)
