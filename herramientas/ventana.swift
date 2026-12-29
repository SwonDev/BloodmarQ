// Pone la ventana de otro programa en el estado que se quiere medir.  ventana delante|detras|tapa|oculta|fuera <pid> | mira <pid>
// «detras» y «tapa» se quedan en marcha hasta que se les mata: son ellos los que están delante.
import AppKit
let a = CommandLine.arguments, que = a[1], pid = Int32(a[2])!
let suya = NSRunningApplication(processIdentifier: pid)
func marco() -> CGRect? {
    let l = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
    return l.filter { $0[kCGWindowOwnerPID as String] as? Int32 == pid && $0[kCGWindowLayer as String] as? Int == 0 }
        .compactMap { CGRect(dictionaryRepresentation: $0[kCGWindowBounds as String] as! CFDictionary) }.max { $0.width * $0.height < $1.width * $1.height }
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
switch que {
case "delante": suya?.unhide(); suya?.activate(options: [.activateAllWindows]); usleep(300_000)
    print(NSWorkspace.shared.frontmostApplication?.processIdentifier == pid ? "si" : "no")
case "oculta": suya?.hide(); usleep(200_000); print(suya?.isHidden == true ? "si" : "no")
case "mira": print(NSWorkspace.shared.frontmostApplication?.processIdentifier == pid ? "delante" : suya?.isHidden == true ? "oculta" : "detras")
default:
    suya?.unhide()
    let alto = NSScreen.screens[0].frame.height, m = marco() ?? CGRect(x: 0, y: 0, width: 1200, height: 800)
    let r = que == "tapa" ? CGRect(x: m.minX - 30, y: alto - m.maxY - 30, width: m.width + 60, height: m.height + 60) : CGRect(x: 0, y: 0, width: 60, height: 60)
    let w = NSWindow(contentRect: r, styleMask: .borderless, backing: .buffered, defer: false)
    w.backgroundColor = .darkGray; w.isOpaque = true; w.level = que == "tapa" ? .floating : .normal
    w.orderFrontRegardless(); app.activate(ignoringOtherApps: true)
    app.run()
}
