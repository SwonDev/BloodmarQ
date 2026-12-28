// El oído de BloodmarQ: pasa a texto lo que se dice en un archivo de audio o vídeo, sin que salga de este Mac, o lee la transcripción que
// enseña una página de YouTube. Va en un proceso aparte, con prioridad de fondo, para que la app no cargue ni con la memoria ni con el trabajo.
//
//   bloodmarq-habla puede                                       «si» o «no»: si este macOS trae el reconocimiento de voz
//   bloodmarq-habla archivo <ruta> <desde_s> <tope_s> <idioma>  empieza en ese segundo; <idioma> es el que dice la página, o «-»
//   bloodmarq-habla youtube <dirección>
//
// Contesta con un objeto JSON por línea: {"idioma"}, {"dura"}, {"de","a","dice"} por cada frase, y al final {"fin"} o {"fallo"}.
// Por la entrada recibe lo que se sabe del enlace (título y descripción), para acertar con el idioma. Si se cierra la app, se acaba.
//
// El uso de SpeechAnalyzer parte del de macml-blood (https://github.com/pottekkat/macml-blood), MIT, © 2026 Navendu Pottekkat.
import AVFoundation
import AppKit
import NaturalLanguage
import Speech
import WebKit

func di(_ o: [String: Any]) {
    guard let d = try? JSONSerialization.data(withJSONObject: o) else { return }
    // Si ya no hay nadie al otro lado no queda nada que hacer.
    do { try FileHandle.standardOutput.write(contentsOf: d + Data("\n".utf8)) } catch { exit(0) }
}

func acabar(_ fallo: String? = nil) -> Never {
    di(fallo.map { ["fallo": $0] } ?? ["fin": true])
    exit(fallo == nil ? 0 : 1)
}

let args = CommandLine.arguments
signal(SIGPIPE, SIG_IGN)

/// Muere con la app: si su proceso desaparece, macOS avisa.
let padre = DispatchSource.makeProcessSource(identifier: getppid(), eventMask: .exit, queue: .global())
padre.setEventHandler { exit(0) }
padre.resume()
if getppid() == 1 { exit(0) }

switch args.count > 1 ? args[1] : "" {
case "puede":
    if #available(macOS 26, *) { print(SpeechTranscriber.isAvailable ? "si" : "no") } else { print("no") }
case "archivo" where args.count == 6:
    guard #available(macOS 26, *) else { acabar("sistema") }
    // Con el ahorro de batería puesto o el Mac caliente, otro día será.
    if ProcessInfo.processInfo.isLowPowerModeEnabled || ProcessInfo.processInfo.thermalState.rawValue >= ProcessInfo.ThermalState.serious.rawValue { acabar("espera") }
    setpriority(PRIO_DARWIN_PROCESS, 0, PRIO_DARWIN_BG)
    let pista = String(decoding: FileHandle.standardInput.readDataToEndOfFile(), as: UTF8.self)
    Task(priority: .background) {
        do { try await transcribir(URL(fileURLWithPath: args[2]), desde: Double(args[3]) ?? 0, tope: Double(args[4]) ?? 0, dicho: args[5], pista: pista) } catch { acabar("\(error)") }
    }
    dispatchMain()
case "youtube" where args.count == 3:
    leerYouTube(args[2])
default:
    acabar("uso")
}

// Voz

/// Los idiomas por los que probar, del más al menos probable: el del título y la descripción si está claro, el que dice la página y el de este Mac.
@available(macOS 26, *)
func idiomas(_ dicho: String, _ pista: String) async -> [Locale] {
    let r = NLLanguageRecognizer()
    r.processString(pista)
    var nombres: [String] = []
    if let (l, p) = r.languageHypotheses(withMaximum: 1).first, p > 0.7 { nombres.append(l.rawValue) }
    if dicho != "-" { nombres.append(dicho) }
    nombres.append(contentsOf: Locale.preferredLanguages)
    // «es» a secas podría dar cualquier país: se prefiere el de este Mac.
    nombres = nombres.map { n in n.contains("-") ? n : Locale.preferredLanguages.first { $0.hasPrefix(n + "-") } ?? n }
    var hay: [Locale] = []
    for n in nombres { if let l = await SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: n)), !hay.contains(l) { hay.append(l) } }
    return hay
}

@available(macOS 26, *)
func transcribir(_ archivo: URL, desde: Double, tope: Double, dicho: String, pista: String) async throws {
    // Viene de internet: no puede hacer referencia a otros archivos de este Mac.
    let medio = AVURLAsset(url: archivo, options: [AVURLAssetReferenceRestrictionsKey: AVAssetReferenceRestrictions.forbidAll.rawValue])
    guard let canal = try? await medio.loadTracks(withMediaType: .audio).first else { acabar("formato") }
    if (try? await medio.load(.hasProtectedContent)) == true { acabar("protegido") }
    let dura = try await medio.load(.duration).seconds
    guard dura.isFinite, dura > 0 else { acabar("formato") }
    di(["dura": dura])
    if tope > 0, dura > tope { acabar("largo") }
    if desde >= dura - 1 { acabar() }
    guard let idioma = await idiomas(dicho, pista).first else { acabar("idioma") }
    let oido = SpeechTranscriber(locale: idioma, transcriptionOptions: [], reportingOptions: [], attributeOptions: [.audioTimeRange, .transcriptionConfidence])
    try await instalar(oido, idioma)
    di(["idioma": idioma.identifier(.bcp47)])

    guard let formato = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [oido]) else { acabar("formato") }
    let lector = try AVAssetReader(asset: medio)
    lector.timeRange = CMTimeRange(start: CMTime(seconds: desde, preferredTimescale: 600), end: .positiveInfinity)
    let salida = AVAssetReaderTrackOutput(track: canal, outputSettings: formato.settings.merging([AVLinearPCMIsNonInterleaved: false]) { $1 })
    lector.add(salida)
    guard lector.startReading() else { acabar("formato") }

    let analista = SpeechAnalyzer(modules: [oido], options: .init(priority: .background, modelRetention: .whileInUse))
    let frases = Task(priority: .background) {
        for try await r in oido.results {
            // A veces el punto de una frase cae en la siguiente.
            let t = String(r.text.characters).trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: ".,。，")))
            let fe = r.text.runs.compactMap(\.transcriptionConfidence)
            if !t.isEmpty { di(["de": r.range.start.seconds, "a": r.range.end.seconds, "dice": t, "fe": fe.isEmpty ? 0 : fe.reduce(0, +) / Double(fe.count)]) }
        }
    }
    let fin = try await analista.analyzeSequence(Audio(lector: lector, salida: salida, formato: formato))
    if lector.status == .failed { acabar("formato") }
    guard let fin else { acabar() }
    try await analista.finalizeAndFinish(through: fin)
    try await frases.value
    acabar()
}

/// El modelo de cada idioma es de macOS y se comparte entre aplicaciones; si falta, lo baja él.
@available(macOS 26, *)
func instalar(_ oido: SpeechTranscriber, _ idioma: Locale) async throws {
    let reservados = await AssetInventory.reservedLocales
    if !reservados.contains(idioma), reservados.count >= AssetInventory.maximumReservedLocales, let sobra = reservados.first { _ = await AssetInventory.release(reservedLocale: sobra) }
    if let p = try await AssetInventory.assetInstallationRequest(supporting: [oido]) { try await p.downloadAndInstall() }
}

/// El audio, trozo a trozo y solo cuando el reconocimiento lo pide: el archivo nunca está entero en la memoria.
@available(macOS 26, *)
struct Audio: AsyncSequence, @unchecked Sendable {
    let lector: AVAssetReader, salida: AVAssetReaderTrackOutput, formato: AVAudioFormat
    struct AsyncIterator: AsyncIteratorProtocol {
        let a: Audio
        mutating func next() async throws -> AnalyzerInput? {
            while let m = a.salida.copyNextSampleBuffer() {
                let n = AVAudioFrameCount(CMSampleBufferGetNumSamples(m))
                guard n > 0, let b = AVAudioPCMBuffer(pcmFormat: a.formato, frameCapacity: n) else { continue }
                b.frameLength = n
                guard CMSampleBufferCopyPCMDataIntoAudioBufferList(m, at: 0, frameCount: Int32(n), into: b.mutableAudioBufferList) == noErr else { continue }
                return AnalyzerInput(buffer: b, bufferStartTime: CMSampleBufferGetPresentationTimeStamp(m))
            }
            return nil
        }
    }
    func makeAsyncIterator() -> AsyncIterator { AsyncIterator(a: self) }
}

// YouTube

/// Hace lo que haría una persona sin cuenta: abre la página, pulsa «Mostrar transcripción» y lee lo que sale. El vídeo no se reproduce ni se baja.
func leerYouTube(_ direccion: String) -> Never {
    guard let u = URL(string: direccion), u.scheme == "https", u.host() == "www.youtube.com" else { acabar("uso") }
    let mirar = """
    (function(){
      var s = document.querySelectorAll('ytd-transcript-segment-renderer, transcript-segment-view-model');
      if (!s.length) { var b = document.querySelector('ytd-video-description-transcript-section-renderer button'); if (b) b.click(); return []; }
      return [].map.call(s, function(e){
        var m = (e.innerText || '').match(/\\d{1,2}(:\\d\\d){1,2}/), t = e.querySelector('yt-formatted-string.segment-text, .segment-text, span.yt-core-attributed-string, .ytAttributedStringHost');
        return [m ? m[0] : '', (t ? t.innerText : '').replace(/\\s+/g, ' ').trim()];
      }).filter(function(x){ return x[0] && x[1]; });
    })()
    """
    MainActor.assumeIsolated {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let c = WKWebViewConfiguration()
        c.websiteDataStore = .nonPersistent()
        c.mediaTypesRequiringUserActionForPlayback = .all
        let w = WKWebView(frame: NSRect(x: 0, y: 0, width: 1100, height: 800), configuration: c)
        w.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"
        // Sin una ventana, aunque no se enseñe, la página no llega a pintar la lista.
        let ventana = NSWindow(contentRect: w.frame, styleMask: [], backing: .buffered, defer: false)
        ventana.contentView = w
        w.load(URLRequest(url: u))
        var vueltas = 0, antes = 0
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            vueltas += 1
            MainActor.assumeIsolated {
                w.evaluateJavaScript(mirar) { r, _ in
                    let filas = r as? [[String]] ?? []
                    // Crece mientras se pinta: vale cuando dos miradas seguidas dan lo mismo.
                    if !filas.isEmpty, filas.count == antes {
                        for f in filas { if let s = segundos(f[0]) { di(["de": s, "dice": f[1]]) } }
                        acabar()
                    }
                    antes = filas.count
                    if vueltas > 30 { acabar("sin transcripción") }
                }
            }
        }
        NSApplication.shared.run()
    }
    exit(0)
}

/// «1:02:03» en segundos.
func segundos(_ t: String) -> Double? {
    let n = t.split(separator: ":").map { Double($0) }
    return n.isEmpty || n.contains(nil) ? nil : n.reduce(0) { $0 * 60 + $1! }
}
