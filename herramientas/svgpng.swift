// svgpng <entrada.svg> <salida.png> <lado>: dibuja un SVG con WebKit sobre transparente.
import WebKit
let a = CommandLine.arguments, n = Double(a[3])!
let app = NSApplication.shared; app.setActivationPolicy(.prohibited)
final class D: NSObject, WKNavigationDelegate { func webView(_ w: WKWebView, didFinish _: WKNavigation!) { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { let c = WKSnapshotConfiguration(); c.snapshotWidth = NSNumber(value: n / Double(NSScreen.main?.backingScaleFactor ?? 2)); w.takeSnapshot(with: c) { i, _ in
  let r = NSBitmapImageRep(cgImage: i!.cgImage(forProposedRect: nil, context: nil, hints: nil)!); try! r.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[2])); exit(0) } } } }
let w = WKWebView(frame: NSRect(x: 0, y: 0, width: 1024, height: 1024)); w.setValue(false, forKey: "drawsBackground"); let d = D(); w.navigationDelegate = d
let svg = try! String(contentsOfFile: a[1], encoding: .utf8)
w.loadHTMLString("<style>*{margin:0;background:transparent}svg{display:block}</style>" + svg, baseURL: nil); app.run()
