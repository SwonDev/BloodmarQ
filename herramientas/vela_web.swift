// Prueba en WebKit qué cuenta como «algo escrito sin enviar»: swiftc -o /tmp/vela herramientas/vela_web.swift && /tmp/vela apps/bloodmarq/guiones_web.blood
import WebKit
import AppKit
let app = NSApplication.shared; app.setActivationPolicy(.prohibited)
var g = try! String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8); g = String(g[g.range(of: "GUION_VELA: str = r##\"")!.upperBound...]); g = String(g[..<g.range(of: "\"##")!.lowerBound])
g = g.replacingOccurrences(of: "if (!e.isTrusted) return; ", with: "")
let h = "function toca(x,v,k){x.focus();x.dispatchEvent(new Event('focusin',{bubbles:true}));if(x.isContentEditable)x.textContent=v;else if(/check|radio/.test(x.type))x.checked=v;else if(x.tagName=='SELECT')x.selectedIndex=v;else x.value=v;x.dispatchEvent(new Event(k||'input',{bubbles:true}))};var $=function(q){return document.querySelector(q)};"
let casos: [(String, String, Int)] = [
 ("nada", "", 0), ("escrito", "toca($('#e'),'hola')", 1), ("textarea", "toca($('textarea'),'hola')", 1), ("escrito y borrado", "toca($('#e'),'hola');toca($('#e'),'')", 0),
 ("caja rehecha y vacía", "$('#e').textContent='\\u200b';$('#e').dispatchEvent(new Event('input',{bubbles:true}))", 0),
 ("volumen", "toca($('[type=range]'),'9')", 0), ("casilla", "toca($('[type=checkbox]'),true,'change')", 0), ("lista", "toca($('select'),1,'change')", 0), ("busca", "toca($('[type=search]'),'pan')", 0),
 ("cosa ajena a la vista", "$('#raro').dispatchEvent(new Event('input',{bubbles:true}))", 1), ("cosa ajena que se fue", "$('#raro').dispatchEvent(new Event('input',{bubbles:true}));$('#raro').remove()", 0),
 ("cosa ajena en otra página", "$('#raro').dispatchEvent(new Event('input',{bubbles:true}));history.pushState(0,'','/otra')", 0), ("escrito y otra página", "toca($('textarea'),'hola');history.pushState(0,'','/otra')", 1)]
let c = WKWebViewConfiguration(), v = { () -> WKWebView in c.userContentController.addUserScript(WKUserScript(source: g, injectionTime: .atDocumentStart, forMainFrameOnly: true)); return WKWebView(frame: .init(x: 0, y: 0, width: 600, height: 500), configuration: c) }()
var k = 0, mal = 0
class D: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
 func userContentController(_ u: WKUserContentController, didReceive m: WKScriptMessage) { let s = m.body as! String; guard s.hasPrefix("CIERRE") else { return }; let da = s.hasSuffix("1") ? 1 : 0; if da != casos[k].2 { mal += 1 }; print(da == casos[k].2 ? "bien " : "MAL  ", casos[k].0, da); k += 1; if k == casos.count { print("mal: \(mal)"); exit(Int32(mal)) }; carga() }
 func webView(_ w: WKWebView, didFinish n: WKNavigation!) { w.evaluateJavaScript(h + casos[k].1 + ";" + (g.contains("window.__vela") ? "window.__vela.cierra()" : "0")) { _, e in if let e { print(casos[k].0, e) } } } }
let d = D(); c.userContentController.add(d, name: "manos"); v.navigationDelegate = d
func carga() { v.loadHTMLString("<div id=e contenteditable style='height:40px'></div><textarea></textarea><input type=range><input type=checkbox><input type=search><select><option>a<option>b</select><div id=raro style='width:200px;height:60px'></div>", baseURL: URL(string: "https://a.example/uno")) }
carga(); DispatchQueue.main.asyncAfter(deadline: .now() + 25) { print("sin acabar en", casos[k].0); exit(99) }; app.run()
