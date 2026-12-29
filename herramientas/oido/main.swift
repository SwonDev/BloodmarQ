// Lo único de BloodmarQ que por fuerza es Swift: SpeechAnalyzer, el reconocimiento de voz de macOS 26, no existe para Objective-C ni para C.
// Aquí no se decide nada: apps/bloodmarq-habla elige el idioma, lee el audio y cuenta lo que se dice; esto solo lo pasa de un lado a otro.
//
// El uso de SpeechAnalyzer parte del de macml-blood (https://github.com/pottekkat/macml-blood), MIT, © 2026 Navendu Pottekkat.
import AVFoundation
import Speech

public typealias Abrir = @convention(c) (AnyObject, AVAudioFormat) -> Bool
public typealias Trozo = @convention(c) (AnyObject, UnsafeMutablePointer<CMTime>) -> Unmanaged<AVAudioPCMBuffer>?
public typealias Frase = @convention(c) (AnyObject, Double, Double, NSString, Double) -> Void

private func esperar(_ haz: @escaping () async -> NSString?) -> Unmanaged<NSString>? {
    let hecho = DispatchSemaphore(value: 0)
    var r: NSString?
    Task(priority: .background) { r = await haz(); hecho.signal() }
    hecho.wait()
    return r.map { Unmanaged.passRetained($0).autorelease() }
}

@_cdecl("oido_puede") public func puede() -> Bool { if #available(macOS 26, *) { SpeechTranscriber.isAvailable } else { false } }

/// El idioma de los que sabe que equivale a ese nombre; nada si no hay ninguno.
@available(macOS 26, *)
@_cdecl("oido_idioma") public func idioma(_ nombre: NSString) -> Unmanaged<NSString>? {
    esperar { await SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: nombre as String))?.identifier(.bcp47) as NSString? }
}

/// Escucha hasta que `trozo` no da más, y no vuelve antes. Contesta con el fallo o con nada.
@available(macOS 26, *)
@_cdecl("oido_escucha") public func escucha(_ nombre: NSString, _ quien: AnyObject, _ abrir: @escaping Abrir, _ trozo: @escaping Trozo, _ frase: @escaping Frase) -> Unmanaged<NSString>? {
    esperar {
        do {
            guard let l = await SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: nombre as String)) else { return "idioma" }
            let oido = SpeechTranscriber(locale: l, transcriptionOptions: [], reportingOptions: [], attributeOptions: [.audioTimeRange, .transcriptionConfidence])
            // El modelo de cada idioma es de macOS y se comparte entre aplicaciones; si falta, lo baja él.
            let reservados = await AssetInventory.reservedLocales
            if !reservados.contains(l), reservados.count >= AssetInventory.maximumReservedLocales, let sobra = reservados.first { _ = await AssetInventory.release(reservedLocale: sobra) }
            try await AssetInventory.assetInstallationRequest(supporting: [oido])?.downloadAndInstall()
            guard let formato = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [oido]), abrir(quien, formato) else { return "formato" }
            let analista = SpeechAnalyzer(modules: [oido], options: .init(priority: .background, modelRetention: .whileInUse))
            let frases = Task(priority: .background) {
                for try await r in oido.results {
                    let fe = r.text.runs.compactMap(\.transcriptionConfidence)
                    frase(quien, r.range.start.seconds, r.range.end.seconds, String(r.text.characters) as NSString, fe.isEmpty ? 0 : fe.reduce(0, +) / Double(fe.count))
                }
            }
            // Se le pide audio solo cuando el reconocimiento lo quiere: el archivo nunca está entero en la memoria.
            let audio = AsyncStream<AnalyzerInput>(unfolding: {
                var cuando = CMTime.invalid
                return trozo(quien, &cuando).map { AnalyzerInput(buffer: $0.takeRetainedValue(), bufferStartTime: cuando) }
            })
            guard let fin = try await analista.analyzeSequence(audio) else { return nil }
            try await analista.finalizeAndFinish(through: fin)
            try await frases.value
            return nil
        } catch { return "\(error)" as NSString }
    }
}
