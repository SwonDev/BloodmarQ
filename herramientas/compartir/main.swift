// «Compartir › BloodmarQ» en cualquier app. No guarda nada por su cuenta: le pasa lo compartido al servicio «Guardar en BloodmarQ» de la app, que la
// abre si hace falta y ya sabe qué hacer con una dirección, un texto o un archivo. Va en su caja, sin red ni acceso a nada más.
import Cocoa

@objc(Compartir) final class Compartir: NSViewController {
    override func loadView() { view = NSView(frame: NSRect(x: 0, y: 0, width: 1, height: 1)) }

    override func viewDidAppear() {
        super.viewDidAppear()
        let traido = (extensionContext?.inputItems as? [NSExtensionItem] ?? []).flatMap { $0.attachments ?? [] }
        Task { @MainActor in
            var cosas: [NSPasteboardWriting] = []
            for x in traido { if let c = await Self.leer(x) { cosas.append(c) } }
            let pizarra = NSPasteboard.withUniqueName()
            pizarra.clearContents()
            // macOS conoce el servicio por el nombre que enseña, que cambia con el idioma.
            let nombres = ["Guardar en BloodmarQ", "Save to BloodmarQ", "保存到 BloodmarQ"]
            let bien = !cosas.isEmpty && pizarra.writeObjects(cosas) && nombres.contains { NSPerformService($0, pizarra) }
            pizarra.releaseGlobally()
            if bien { extensionContext?.completeRequest(returningItems: nil) } else { extensionContext?.cancelRequest(withError: CocoaError(.featureUnsupported)) }
        }
    }

    /// Un archivo o una dirección van como tales; lo demás, como texto.
    private static func leer(_ x: NSItemProvider) async -> NSPasteboardWriting? {
        if x.canLoadObject(ofClass: URL.self) { return await withCheckedContinuation { c in _ = x.loadObject(ofClass: URL.self) { u, _ in c.resume(returning: u as NSURL?) } } }
        if x.canLoadObject(ofClass: String.self) { return await withCheckedContinuation { c in _ = x.loadObject(ofClass: String.self) { t, _ in c.resume(returning: t as NSString?) } } }
        return nil
    }
}
