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
 ("cosa ajena en otra página", "$('#raro').dispatchEvent(new Event('input',{bubbles:true}));history.pushState(0,'','/otra')", 0), ("escrito y otra página", "toca($('textarea'),'hola');history.pushState(0,'','/otra')", 1),
 ("input prellenado editado y vaciado", "toca($('#pre'),'hola');$('#pre').value=''", 0),
 ("textarea prellenado editado y vaciado", "toca($('textarea'),'hola');$('textarea').value=''", 0),
 ("contenteditable inicial editado y vaciado", "toca($('#ep'),'hola');$('#ep').textContent=''", 0),
 ("contenteditable rehecho mismo texto", "toca($('#e'),'hola');var n=document.createElement('div');n.id='e';n.contentEditable='true';n.textContent='hola';$('#e').replaceWith(n)", 1),
 ("contenteditable rehecho mismo texto sin id", "toca($('#e'),'hola');var n=document.createElement('div');n.contentEditable='true';n.textContent='hola';$('#e').replaceWith(n)", 1),
 ("contenteditable rehecho vacio", "toca($('#e'),'hola');var n=document.createElement('div');n.id='e';n.contentEditable='true';$('#e').replaceWith(n)", 0),
 ("textarea rehecho mismo texto", "var t=$('textarea');toca(t,'hola');var n=document.createElement('textarea');n.value='hola';t.replaceWith(n)", 1),
 ("input rehecho mismo texto", "var t=$('#vacio');toca(t,'hola');var n=document.createElement('input');n.id='vacio';n.value='hola';t.replaceWith(n)", 1),
 ("input rehecho mismo texto sin id", "var t=$('#vacio');toca(t,'hola');var n=document.createElement('input');n.value='hola';t.replaceWith(n)", 1),
 ("input rehecho vacio", "var t=$('#vacio');toca(t,'hola');var n=document.createElement('input');n.id='vacio';t.replaceWith(n)", 0),
 ("input escrito quitado", "var t=$('#vacio');toca(t,'hola');t.remove()", 0),
 ("iframe escribe", "var d=$('#f').contentDocument;var x=d.querySelector('textarea');x.focus();x.value='hola';x.dispatchEvent(new Event('input',{bubbles:true}))", 1),
 ("iframe anidado escribe", "var d=$('#f').contentDocument.querySelector('#h').contentDocument;var x=d.querySelector('textarea');x.focus();x.value='hola';x.dispatchEvent(new Event('input',{bubbles:true}))", 1),
 ("iframe contenteditable escribe", "var d=$('#f').contentDocument;var x=d.createElement('div');x.contentEditable='true';x.style.height='20px';d.body.appendChild(x);x.focus();x.textContent='hola';x.dispatchEvent(new Event('input',{bubbles:true}))", 1),
 ("iframe designMode escribe", "var d=$('#f').contentDocument;d.designMode='on';var x=d.body;x.focus();x.dispatchEvent(new Event('focusin',{bubbles:true}));x.textContent='hola';x.dispatchEvent(new Event('input',{bubbles:true}))", 1),
 ("cosa ajena en iframe", "var d=$('#f').contentDocument;var x=d.createElement('div');x.style.cssText='width:200px;height:60px';d.body.appendChild(x);x.dispatchEvent(new Event('input',{bubbles:true}))", 1),
 ("iframe quitado tras escribir", "var d=$('#f').contentDocument;var x=d.querySelector('textarea');x.focus();x.value='hola';x.dispatchEvent(new Event('input',{bubbles:true}));$('#f').remove()", 0),
 ("busca por name con guion", "toca($('[name=site-search]'),'hola')", 0),
 ("busca por placeholder", "toca($('[placeholder=Buscar]'),'hola')", 0),
 ("contenteditable solo imagen", "toca($('#e'),'');var i=document.createElement('img');i.src='data:image/gif;base64,R0lGODlhAQABAIAAAAAAAP///ywAAAAAAQABAAACAUwAOw==';$('#e').appendChild(i);$('#e').dispatchEvent(new Event('input',{bubbles:true}))", 1),
 ("busca por placeholder Buscar en la web", "toca($('#buscar-web'),'hola')", 0),
 ("busca por id search-box", "toca($('#search-box'),'hola')", 0),
 ("busca por role searchbox", "toca($('[role=searchbox]'),'hola')", 0),
 ("busca dentro de role search", "toca($('#en-marco-busqueda'),'hola')", 0),
 ("textarea de contacto con Your query", "toca($('#contacto'),'hola')", 1),
 ("editor con query-editor", "toca($('#query-editor'),'hola')", 1),
 ("input con re-search-plan", "toca($('#re-search-plan'),'hola')", 1),
 ("carta con placeholder largo", "toca($('#carta'),'hola')", 1),
 ("input con pista larga que pregunta", "toca($('#pregunta'),'hola')", 1),
 ("chat con caja rehecha vacia", "toca($('#chat'),'hola');var n=document.createElement('div');n.id='chat';n.contentEditable='true';$('#chat').replaceWith(n)", 0),
 ("editor vacio con icono svg", "toca($('#e'),'');var s=document.createElementNS('http://www.w3.org/2000/svg','svg');$('#e').appendChild(s);$('#e').dispatchEvent(new Event('input',{bubbles:true}))", 0),
 ("administracion con formulario a medio cargar", "toca($('#adm-nombre'),'hola');var f=$('#admin'),n=document.createElement('form');n.id='admin';n.innerHTML='<input id=adm-nombre><textarea id=adm-nota></textarea>';f.replaceWith(n)", 0),
 ("caja borrada tras enviarse", "toca($('#envio'),'hola');$('#envio').remove()", 0),
 ("google: textarea name=q en role=search", "toca($('#g'),'pan')", 0),
 ("bing: textarea name=q suelto", "toca($('#bg'),'pan')", 0),
 ("buscador contenteditable role=searchbox", "toca($('#cs'),'pan')", 0),
 ("textarea type busca aria-label Buscar", "toca($('#ta'),'pan')", 0),
 ("filtro de tabla", "toca($('#fil'),'pan')", 0),
 ("letra de una pagina (Buscar productos)", "toca($('#bp'),'pan')", 0),
 ("nombre de usuario medio escrito", "toca($('#usr'),'ana')", 1),
 ("codigo de un uso", "toca($('#otp'),'123456')", 1),
 ("sombra: escribe dentro de un componente", "var h=$('#raro'),r=h.attachShadow({mode:'open'});r.innerHTML='<textarea></textarea>';var x=r.querySelector('textarea');x.focus();x.value='hola';x.dispatchEvent(new Event('input',{bubbles:true,composed:true}))", 1),
 ("dos cajas a la vez rehechas", "toca($('#e'),'hola');toca($('#query-editor'),'adios');['e','query-editor'].forEach(function(q){var n=document.createElement('div');n.contentEditable='true';n.id=q;n.textContent=$('#'+q).textContent;$('#'+q).replaceWith(n)})", 1)]
let c = WKWebViewConfiguration(), v = { () -> WKWebView in c.userContentController.addUserScript(WKUserScript(source: g, injectionTime: .atDocumentStart, forMainFrameOnly: true)); return WKWebView(frame: .init(x: 0, y: 0, width: 600, height: 500), configuration: c) }()
var k = 0, mal = 0
class D: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
 func userContentController(_ u: WKUserContentController, didReceive m: WKScriptMessage) { let s = m.body as! String; guard s.hasPrefix("CIERRE") else { return }; let da = s.hasSuffix("1") ? 1 : 0; if da != casos[k].2 { mal += 1 }; print(da == casos[k].2 ? "bien " : "MAL  ", casos[k].0, da); k += 1; if k == casos.count { print("mal: \(mal)"); exit(Int32(mal)) }; carga() }
 func webView(_ w: WKWebView, didFinish n: WKNavigation!) { w.evaluateJavaScript(h + casos[k].1 + ";" + (g.contains("window.__vela") ? "window.__vela.cierra()" : "0")) { _, e in if let e { print(casos[k].0, e) } } } }
let d = D(); c.userContentController.add(d, name: "manos"); v.navigationDelegate = d
let html = """
<div id=e contenteditable style='height:40px'></div><div id=ep contenteditable style='height:40px'>Escribe…</div><textarea></textarea><input id=pre value="previo"><input id=vacio><input type=range><input type=checkbox><input type=search><input name=site-search><input placeholder="Buscar"><input id=buscar-web placeholder="Buscar en la web"><input id=search-box><input role=searchbox><div role=search><input id=en-marco-busqueda></div><select><option>a<option>b</select><div id=raro style='width:200px;height:60px'></div><iframe id=f srcdoc='<textarea></textarea><iframe id=h srcdoc="<textarea></textarea>"></iframe>' style='width:200px;height:100px'></iframe><textarea id=contacto placeholder="Your query"></textarea><div id=query-editor contenteditable style='height:40px'></div><input id=re-search-plan><textarea id=carta placeholder="¿Qué esperas al buscar trabajo…?"></textarea><input id=pregunta placeholder="¿Qué esperas al buscar trabajo…?"><div id=chat contenteditable style='height:40px'></div><form id=admin><input id=adm-nombre><textarea id=adm-nota></textarea></form><textarea id=envio></textarea><form role=search><textarea id=g name=q role=combobox aria-label="Buscar"></textarea></form><textarea id=bg name=q></textarea><div id=cs role=searchbox contenteditable style="height:30px"></div><textarea id=ta aria-label="Buscar"></textarea><input id=fil placeholder="Filtrar"><input id=bp placeholder="Buscar productos"><input id=usr autocomplete=username><input id=otp autocomplete=one-time-code>
"""
func carga() { v.loadHTMLString(html, baseURL: URL(string: "https://a.example/uno")) }
carga(); DispatchQueue.main.asyncAfter(deadline: .now() + 25) { print("sin acabar en", casos[k].0); exit(99) }; app.run()
