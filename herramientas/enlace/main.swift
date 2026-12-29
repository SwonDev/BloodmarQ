// El cable entre los Mac de una misma persona. Encuentra a los demás en la red local, se asegura de que son ellos y lleva mensajes y archivos cifrados.
// No sabe qué dicen: de eso se ocupa la app, que lo pone en marcha solo si hay algún Mac emparejado o se está emparejando uno.
//
//   bloodmarq-enlace <nombre de este Mac> [clave-nueva | pasa <programa nuevo> | recibe <buzón>]
//
// El Llavero solo deja leer la clave al programa exacto que la guardó, así que cada versión guarda la suya. La app conserva una copia del último que la leyó:
// si llega otra versión, al actualizar o al reinstalar a mano, esa copia se la «pasa» si la firmó el mismo certificado y no es más antigua. Si a uno nuevo no
// se la han pasado, lo dice; con «clave-nueva» la cambia por otra, y hay que volver a emparejar.
//
// Habla con la app por líneas JSON. Le llega:
//   {"orden":"macs","huellas":[…]}             con quién se puede hablar; ninguno, deja de escuchar
//   {"orden":"ensenar"}                        enseña un código para que otro Mac lo escriba
//   {"orden":"escribir","codigo":"…"}          el código que enseña el otro
//   {"orden":"dejar"}                          deja de emparejar
//   {"orden":"di","mac":"…","texto":"…"}
//   {"orden":"espera","id":1,"ruta":"…","bytes":9,"tope":9}      dónde dejar un archivo que se ha pedido; sigue por donde se quedara
//   {"orden":"manda","mac":"…","id":1,"ruta":"…","desde":0}
//   {"orden":"corta","mac":"…"}
// Y contesta con «yo», «codigo», «emparejado», «sin_pareja», «conectado», «desconectado», «dice», «llegado», «roto», «mandado», «permiso» y «fallo».
//
// Cada Mac tiene su certificado, con la clave en el Llavero, y solo habla con los que tienen una huella conocida, por TLS 1.3 en los dos sentidos. Al
// emparejar aún no se conoce ninguna: cada lado demuestra que sabe el código sobre las dos huellas que ha visto. Quien se ponga en medio enseña otra
// huella, y la prueba no le sale a nadie.
//
// Con BLOODMARQ_RED="4101,4102" no toca la red: escucha en 127.0.0.1:4101 y busca a otro en el 4102. Es para probar.
import CommonCrypto
import CryptoKit
import Foundation
import Network
import Security

let cola = DispatchQueue(label: "enlace")
let salida = DispatchQueue(label: "salida")
signal(SIGPIPE, SIG_IGN)

func di(_ o: [String: Any]) {
    guard let d = try? JSONSerialization.data(withJSONObject: o, options: [.withoutEscapingSlashes]) else { return }
    salida.async { do { try FileHandle.standardOutput.write(contentsOf: d + Data("\n".utf8)) } catch { exit(0) } }
}

/// Muere con la app.
let padre = DispatchSource.makeProcessSource(identifier: getppid(), eventMask: .exit, queue: .global())
padre.setEventHandler { exit(0) }
padre.resume()
if getppid() == 1 { exit(0) }

func hex(_ d: some Sequence<UInt8>) -> String { d.map { String(format: "%02x", $0) }.joined() }

// Quién es este Mac

struct Identidad { let secreta: SecIdentity, huella: String }

/// Un certificado firmado por sí mismo. Solo sirve para llevar la clave: lo que se comprueba es su huella.
func certificado(_ k: P256.Signing.PrivateKey) throws -> Data {
    func der(_ tipo: UInt8, _ partes: Data...) -> Data {
        let c = partes.reduce(Data(), +)
        let n = c.count
        let largo: [UInt8] = n < 128 ? [UInt8(n)] : n < 256 ? [0x81, UInt8(n)] : [0x82, UInt8(n >> 8), UInt8(n & 255)]
        return Data([tipo] + largo) + c
    }
    let algoritmo = der(0x30, Data([0x06, 0x08, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x04, 0x03, 0x02]))
    let nombre = der(0x30, der(0x31, der(0x30, Data([0x06, 0x03, 0x55, 0x04, 0x03]), der(0x0c, Data("BloodmarQ".utf8)))))
    let fechas = der(0x30, der(0x17, Data("200101000000Z".utf8)), der(0x17, Data("491231235959Z".utf8)))
    var serie = Data((0..<16).map { _ in UInt8.random(in: 0...255) })
    serie[0] = serie[0] & 0x7f | 0x40
    let cuerpo = der(0x30, der(0xa0, der(0x02, Data([2]))), der(0x02, serie), algoritmo, nombre, fechas, nombre, k.publicKey.derRepresentation)
    return der(0x30, cuerpo, algoritmo, der(0x03, Data([0]), try k.signature(for: cuerpo).derRepresentation))
}

/// Este mismo programa, tal como lo ve macOS, y su huella exacta.
let mio: (codigo: SecStaticCode, huella: String, adhoc: Bool, version: String) = {
    var c: SecCode?, s: SecStaticCode?, i: CFDictionary?
    guard SecCodeCopySelf([], &c) == errSecSuccess, let c, SecCodeCopyStaticCode(c, [], &s) == errSecSuccess, let s,
          SecCodeCopySigningInformation(s, SecCSFlags(rawValue: kSecCSSigningInformation), &i) == errSecSuccess, let i = i as? [String: Any], let h = i[kSecCodeInfoUnique as String] as? Data else { exit(1) }
    return (s, hex(h), (i[kSecCodeInfoCertificates as String] as? [Any] ?? []).isEmpty, (i[kSecCodeInfoPList as String] as? [String: Any])?["CFBundleVersion"] as? String ?? "")
}()

let deTodas: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecAttrService: "es.bloodmarq.enlace"]
func de(_ cuenta: String) -> [CFString: Any] { deTodas.merging([kSecAttrAccount: cuenta]) { $1 } }

func leer() -> (OSStatus, Data?) {
    var hay: CFTypeRef?
    let r = SecItemCopyMatching(de(mio.huella).merging([kSecReturnData: true]) { $1 } as CFDictionary, &hay)
    return (r, hay as? Data)
}

/// La huella del certificado va a la vista, que es pública: así se sabe si la de otra versión es la misma sin poder leerla.
func guardar(_ clave: Data) -> OSStatus {
    SecItemAdd(de(mio.huella).merging([kSecValueData: clave, kSecAttrLabel: "BloodmarQ: la clave de este Mac", kSecAttrComment: huellaDe(clave), kSecAttrSynchronizable: false]) { $1 } as CFDictionary, nil)
}
func huellaDe(_ clave: Data) -> String { hex(SHA256.hash(data: clave.dropFirst(32))) }

/// Las claves que han dejado otras versiones de este programa, y la huella que dicen tener. Se ve que están, no lo que guardan.
func deOtras() -> [(cuenta: String, huella: String)] {
    var hay: CFTypeRef?
    SecItemCopyMatching(deTodas.merging([kSecReturnAttributes: true, kSecMatchLimit: kSecMatchLimitAll]) { $1 } as CFDictionary, &hay)
    return ((hay as? [[String: Any]]) ?? []).compactMap { x in (x[kSecAttrAccount as String] as? String).map { ($0, x[kSecAttrComment as String] as? String ?? "") } }.filter { $0.0 != mio.huella }
}

func quitar(_ cuentas: [String]) { for c in cuentas { SecItemDelete(de(c) as CFDictionary) } }

/// La clave y su certificado, si casan.
func claveDe(_ g: Data) -> (P256.Signing.PrivateKey, SecCertificate)? {
    guard g.count > 32, g.count < 2000, let k = try? P256.Signing.PrivateKey(rawRepresentation: g.prefix(32)), let c = SecCertificateCreateWithData(nil, Data(g.dropFirst(32)) as CFData),
          let p = SecCertificateCopyKey(c), SecKeyCopyExternalRepresentation(p, nil) as Data? == k.publicKey.x963Representation else { return nil }
    return (k, c)
}

// La entrega de la clave a la versión nueva
//
// Va por mensajes de Mach, como XPC, y no por una tubería ni un socket: ahí, quien abra el canal puede dejárselo a otro y convertirse después, con exec, en
// el programa bueno, y al preguntar quién hay al otro lado macOS contesta por el bueno. En un mensaje de Mach el sistema pone quién lo mandó en ese momento,
// y el derecho a recibir la contestación no lo hereda nadie ni sobrevive a un exec: solo la puede leer quien se ha comprobado.

@_silgen_name("bootstrap_register") func bootstrap_register(_ b: mach_port_t, _ n: UnsafePointer<CChar>, _ p: mach_port_t) -> kern_return_t
@_silgen_name("bootstrap_look_up") func bootstrap_look_up(_ b: mach_port_t, _ n: UnsafePointer<CChar>, _ p: UnsafeMutablePointer<mach_port_t>) -> kern_return_t

/// Lo que cabe: la clave y su certificado no llegan a quinientos bytes.
let cabe = 2048

func buzon() -> mach_port_t? {
    var p = mach_port_t()
    return mach_port_allocate(mach_task_self_, MACH_PORT_RIGHT_RECEIVE, &p) == KERN_SUCCESS ? p : nil
}

/// Manda `d` a `a`. Con `contesta`, deja que respondan ahí, una sola vez.
func echar(_ d: Data, a: mach_port_t, como: Int32, contesta: mach_port_t = 0) -> Bool {
    let cab = MemoryLayout<mach_msg_header_t>.size, m = UnsafeMutableRawPointer.allocate(byteCount: cab + 8 + cabe, alignment: 8)
    defer { memset_s(m, cab + 8 + cabe, 0, cab + 8 + cabe); m.deallocate() }
    memset(m, 0, cab + 8 + cabe)
    let h = m.assumingMemoryBound(to: mach_msg_header_t.self), largo = cab + 8 + (d.count + 3) & ~3
    guard d.count <= cabe else { return false }
    h.pointee.msgh_bits = UInt32(como) | (contesta == 0 ? 0 : UInt32(MACH_MSG_TYPE_MAKE_SEND_ONCE) << 8)
    h.pointee.msgh_size = UInt32(largo)
    h.pointee.msgh_remote_port = a
    h.pointee.msgh_local_port = contesta
    m.storeBytes(of: UInt32(d.count), toByteOffset: cab, as: UInt32.self)
    d.withUnsafeBytes { if let b = $0.baseAddress { memcpy(m + cab + 8, b, d.count) } }
    return mach_msg(h, MACH_SEND_MSG | MACH_SEND_TIMEOUT, UInt32(largo), 0, 0, 3000, 0) == KERN_SUCCESS
}

/// Espera un mensaje de quien cumpla `exige`, y tira los de los demás. Devuelve lo que dice y dónde contestarle.
func esperarCarta(en: mach_port_t, de exige: SecRequirement, hasta: Date) -> (Data, mach_port_t)? {
    let cab = MemoryLayout<mach_msg_header_t>.size, todo = cab + 8 + cabe + 256, m = UnsafeMutableRawPointer.allocate(byteCount: todo, alignment: 8)
    defer { memset_s(m, todo, 0, todo); m.deallocate() }
    // El sistema añade detrás de cada mensaje quién lo mandó.
    let pide = MACH_RCV_MSG | MACH_RCV_TIMEOUT | Int32(MACH_RCV_TRAILER_AUDIT) << 24
    while hasta > Date() {
        let h = m.assumingMemoryBound(to: mach_msg_header_t.self)
        guard mach_msg(h, pide, 0, UInt32(todo), en, UInt32(max(1, hasta.timeIntervalSinceNow * 1000)), 0) == KERN_SUCCESS else { return nil }
        let largo = Int(h.pointee.msgh_size), quien = (m + (largo + 3) & ~3).assumingMemoryBound(to: mach_msg_audit_trailer_t.self).pointee, contesta = h.pointee.msgh_remote_port
        let mide = largo >= cab + 8 ? Int(m.load(fromByteOffset: cab, as: UInt32.self)) : Int.max
        var token = quien.msgh_audit, codigo: SecCode?
        if h.pointee.msgh_bits & MACH_MSGH_BITS_COMPLEX == 0, mide <= largo - cab - 8, quien.msgh_trailer_size >= UInt32(MemoryLayout<mach_msg_audit_trailer_t>.size),
           SecCodeCopyGuestWithAttributes(nil, [kSecGuestAttributeAudit: Data(bytes: &token, count: MemoryLayout<audit_token_t>.size)] as CFDictionary, [], &codigo) == errSecSuccess,
           let codigo, SecCodeCheckValidity(codigo, [], exige) == errSecSuccess { return (Data(bytes: m + cab + 8, count: mide), contesta) }
        mach_msg_destroy(h)
    }
    return nil
}

/// Lo que macOS exige a este programa, que es su identificador y su certificado. Uno firmado en local no puede probar de quién es: ni da ni recibe. Con
/// `version`, además no puede ser más antiguo que este.
func exigencia(version: Bool) -> SecRequirement? {
    var r: SecRequirement?, t: CFString?
    guard !mio.adhoc, !mio.version.isEmpty, mio.version.allSatisfy({ $0.isNumber || $0 == "." }), SecCodeCopyDesignatedRequirement(mio.codigo, [], &r) == errSecSuccess, let r,
          SecRequirementCopyString(r, [], &t) == errSecSuccess, let t else { return nil }
    if !version { return r }
    var con: SecRequirement?
    return SecRequirementCreateWithString("(\(t)) and info[CFBundleVersion] >= \"\(mio.version)\"" as CFString, [], &con) == errSecSuccess ? con : nil
}

/// Pone en marcha el programa de la versión nueva y le da la clave cuando la pide. Una sola vez y en diez segundos.
func pasar(a ruta: String) -> Bool {
    guard case let (_, clave?) = leer(), claveDe(clave) != nil, let exige = exigencia(version: true), let b = buzon() else { return false }
    let nombre = "es.bloodmarq.entrega.\(UUID().uuidString)"
    guard mach_port_insert_right(mach_task_self_, b, b, mach_msg_type_name_t(MACH_MSG_TYPE_MAKE_SEND)) == KERN_SUCCESS, bootstrap_register(bootstrap_port, nombre, b) == KERN_SUCCESS else { return false }
    let nuevo = Process()
    nuevo.executableURL = URL(fileURLWithPath: ruta)
    nuevo.arguments = ["", "recibe", nombre]
    nuevo.environment = ["HOME": ProcessInfo.processInfo.environment["HOME"] ?? ""]
    nuevo.standardInput = FileHandle.nullDevice
    nuevo.standardOutput = FileHandle.nullDevice
    nuevo.standardError = FileHandle.nullDevice
    guard (try? nuevo.run()) != nil else { return false }
    let plazo = Date().addingTimeInterval(10)
    var dada = false
    while !dada, plazo > Date() {
        let sigue = nuevo.isRunning
        if let (_, alli) = esperarCarta(en: b, de: exige, hasta: Date().addingTimeInterval(0.2)) { dada = echar(clave, a: alli, como: MACH_MSG_TYPE_MOVE_SEND_ONCE); break }
        if !sigue { break }
    }
    // Se cierra el buzón: a quien llegue después no se le contesta.
    mach_port_mod_refs(mach_task_self_, b, MACH_PORT_RIGHT_RECEIVE, -1)
    while nuevo.isRunning, plazo > Date() { usleep(20_000) }
    if nuevo.isRunning { nuevo.terminate(); return false }
    return dada && nuevo.terminationStatus == 0
}

/// Pide la clave al ayudante instalado y la guarda como suya. Solo vale si quien contesta es él, y si después se lee la misma.
func recibir(de nombre: String) -> Bool {
    var alli = mach_port_t()
    guard let exige = exigencia(version: false), let b = buzon(), bootstrap_look_up(bootstrap_port, nombre, &alli) == KERN_SUCCESS, echar(Data(), a: alli, como: MACH_MSG_TYPE_COPY_SEND, contesta: b),
          let (clave, _) = esperarCarta(en: b, de: exige, hasta: Date().addingTimeInterval(8)), claveDe(clave) != nil else { return false }
    // Puede haber una de otra vez. Si no es esta, sobra.
    if leer().1 != clave { quitar([mio.huella]); guard guardar(clave) == errSecSuccess else { return false } }
    return leer().1 == clave
}

func identidad() -> Identidad {
    // Un proceso que trabaja de fondo no pone ventanas a pedir la contraseña del Llavero.
    SecKeychainSetUserInteractionAllowed(false)
    let pide = Array(CommandLine.arguments.dropFirst(2))
    if pide.first == "pasa", pide.count == 2 { exit(pasar(a: pide[1]) ? 0 : 1) }
    if pide.first == "recibe" { exit(pide.count == 2 && recibir(de: pide[1]) ? 0 : 1) }
    let nueva = pide.first == "clave-nueva"
    if nueva { quitar(deOtras().map(\.cuenta) + [mio.huella]) }
    var (r, guardado) = leer()
    let otras = deOtras()
    // La de un programa que estaba en otra carpeta no se deja borrar: con una nueva pedida, no estorba.
    if r == errSecItemNotFound && (otras.isEmpty || nueva) {
        let k = P256.Signing.PrivateKey()
        guard let c = try? certificado(k) else { di(["fallo": "llavero"]); salida.sync {}; exit(1) }
        guardado = k.rawRepresentation + c
        r = guardar(guardado!)
        if r != errSecSuccess { guardado = nil }
    }
    guard let g = guardado, let (k, c) = claveDe(g), let s = SecKeyCreateWithData(k.x963Representation as CFData, [kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeyClass: kSecAttrKeyClassPrivate] as CFDictionary, nil), let i = SecIdentityCreate(nil, c, s)
    else { di(["fallo": "llavero", "estado": Int(r)]); salida.sync {}; exit(1) }
    // Ya se ha visto que esta sirve: las de otras versiones que son la misma sobran.
    quitar(otras.filter { $0.huella == huellaDe(g) }.map(\.cuenta))
    return Identidad(secreta: i, huella: huellaDe(g))
}

let yo = identidad()
let nombre = CommandLine.arguments.count > 1 ? String(CommandLine.arguments[1].prefix(80)) : "Mac"
func mac(_ huella: String) -> String { String(huella.prefix(16)) }

// La conexión

/// La huella que ha enseñado el otro lado. La apunta la comprobación de TLS, que va antes de que se pueda decir nada.
final class Visto { var huella = "" }

let probando = (ProcessInfo.processInfo.environment["BLOODMARQ_RED"] ?? "").split(separator: ",").compactMap { UInt16($0) }

func parametros(_ visto: Visto?, vale: @escaping (String) -> Bool) -> NWParameters {
    let t = NWProtocolTLS.Options(), o = t.securityProtocolOptions
    sec_protocol_options_set_local_identity(o, sec_identity_create(yo.secreta)!)
    sec_protocol_options_set_min_tls_protocol_version(o, .TLSv13)
    sec_protocol_options_set_peer_authentication_required(o, true)
    sec_protocol_options_set_tls_tickets_enabled(o, false)
    sec_protocol_options_set_tls_resumption_enabled(o, false)
    sec_protocol_options_set_verify_block(o, { _, confianza, sigue in
        guard let cadena = SecTrustCopyCertificateChain(sec_trust_copy_ref(confianza).takeRetainedValue()) as? [SecCertificate], let c = cadena.first else { return sigue(false) }
        let h = hex(SHA256.hash(data: SecCertificateCopyData(c) as Data))
        visto?.huella = h
        sigue(vale(h))
    }, cola)
    let tcp = NWProtocolTCP.Options()
    tcp.noDelay = true
    tcp.connectionTimeout = 10
    // Un Mac que se duerme no avisa: así se nota en un par de minutos sin despertar a nadie a cada rato.
    tcp.enableKeepalive = true
    tcp.keepaliveIdle = 60
    tcp.keepaliveInterval = 15
    tcp.keepaliveCount = 4
    let p = NWParameters(tls: t, tcp: tcp)
    if !probando.isEmpty { p.requiredInterfaceType = .loopback }
    return p
}

/// La huella de quien está al otro lado de una conexión ya hecha.
func huella(de c: NWConnection) -> String {
    guard let m = c.metadata(definition: NWProtocolTLS.definition) as? NWProtocolTLS.Metadata else { return "" }
    var h = ""
    sec_protocol_metadata_access_peer_certificate_chain(m.securityProtocolMetadata) { cert in if h.isEmpty { h = hex(SHA256.hash(data: SecCertificateCopyData(sec_certificate_copy_ref(cert).takeRetainedValue()) as Data)) } }
    return h
}

/// Lo que puede ocupar un mensaje: una página de cambios con el texto más largo que se admite.
let maxTexto = 40_000_000
let trozo = 262_144

enum Tipo: UInt8 { case texto = 1, archivo, trozo, fin, no }

/// Una conexión partida en mensajes: qué es, cuánto ocupa y lo que dice.
final class Hilo {
    let c: NWConnection
    let mia: Bool
    let desde = Date()
    var recibe: (Tipo, Data) -> Void = { _, _ in }
    var acaba: () -> Void = {}
    private var acabado = false, lista = false
    init(_ c: NWConnection, mia: Bool) { self.c = c; self.mia = mia }

    func empieza(alAbrir: @escaping () -> Void) {
        c.stateUpdateHandler = { [weak self] e in
            switch e {
            case .ready: self?.lista = true; alAbrir(); self?.lee()
            // Al otro lado no hay nadie o no nos conoce: ya se volverá a probar.
            case .waiting, .failed, .cancelled: self?.cierra()
            default: break
            }
        }
        c.start(queue: cola)
    }
    /// A la que no llegó a presentarse se la corta en seco. Y se suelta todo lo que la nombra: mientras algo lo haga, macOS la conserva abierta.
    func cierra() { if acabado { return }; acabado = true; c.stateUpdateHandler = nil; if lista { c.cancel() } else { c.forceCancel() }; acaba(); recibe = { _, _ in }; acaba = {} }
    func manda(_ t: Tipo, _ d: Data, luego: @escaping () -> Void = {}) {
        var cabeza = Data([t.rawValue])
        withUnsafeBytes(of: UInt32(d.count).bigEndian) { cabeza.append(contentsOf: $0) }
        c.send(content: cabeza + d, completion: .contentProcessed { [weak self] e in if e != nil { self?.cierra() } else { luego() } })
    }
    private func lee() {
        c.receive(minimumIncompleteLength: 5, maximumLength: 5) { [weak self] d, _, _, e in
            guard let self, e == nil, let d, d.count == 5, let t = Tipo(rawValue: d[d.startIndex]) else { self?.cierra(); return }
            let n = d.dropFirst().reduce(0) { $0 << 8 | Int($1) }
            guard n <= (t == .texto ? maxTexto : trozo + 64) else { self.cierra(); return }
            if n == 0 { self.recibe(t, Data()); self.sigue(t); return }
            self.c.receive(minimumIncompleteLength: n, maximumLength: n) { d, _, _, e in
                guard e == nil, let d, d.count == n else { self.cierra(); return }
                self.recibe(t, d)
                self.sigue(t)
            }
        }
    }
    /// Lo siguiente no se lee de la red hasta que la app ha recogido esto, o el disco lo ha guardado: si no, un Mac que mande sin parar llenaría la memoria.
    private func sigue(_ t: Tipo) {
        if t == .texto { salida.async { cola.async { if !self.acabado { self.lee() } } } } else if !acabado { lee() }
    }
}

func json(_ o: [String: Any]) -> Data { (try? JSONSerialization.data(withJSONObject: o)) ?? Data() }
func objeto(_ d: Data) -> [String: Any] { (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] ?? [:] }

func oyente(_ p: NWParameters, _ servicio: String, _ tipo: String, _ puerto: Int, cae: @escaping () -> Void = {}, _ llega: @escaping (NWConnection) -> Void) -> NWListener? {
    if !probando.isEmpty { p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: probando[0] + UInt16(puerto))!); p.allowLocalEndpointReuse = true }
    guard let l = try? NWListener(using: p) else { return nil }
    // El nombre que se anuncia no dice de quién es: lo ve cualquiera que esté en la red.
    if probando.isEmpty { l.service = .init(name: servicio, type: tipo) }
    l.newConnectionHandler = llega
    l.stateUpdateHandler = { if case .failed = $0 { l.cancel(); cae() } }
    l.start(queue: cola)
    return l
}

func buscador(_ tipo: String, _ halla: @escaping ([NWEndpoint]) -> Void) -> NWBrowser {
    let p = NWParameters()
    p.includePeerToPeer = false
    let b = NWBrowser(for: .bonjour(type: tipo, domain: nil), using: p)
    b.browseResultsChangedHandler = { r, _ in halla(r.map(\.endpoint)) }
    b.stateUpdateHandler = { e in
        switch e {
        case .ready: di(["permiso": "si"])
        // -65570: macOS no deja mirar la red local, porque la persona ha dicho que no o aún no ha contestado.
        case .waiting(.dns(-65570)), .failed(.dns(-65570)): di(["permiso": "no"])
        default: break
        }
    }
    b.start(queue: cola)
    return b
}

// Hablar con los que ya se conocen

var conocidas: Set<String> = []
var hilos: [String: Hilo] = [:]
var intentando: Set<String> = []
var alrededor: [String: NWEndpoint] = [:]
var escucha: NWListener?
var mira: NWBrowser?
let cada = DispatchSource.makeTimerSource(queue: cola)

/// Las que han entrado y aún no han demostrado de quién son.
var callados: [Hilo] = []

func acoger(_ c: NWConnection, mia: Bool, con: String?) {
    // Cualquiera de la red puede llamar y no decir nada: pocos a la vez y poco rato. Si no caben más se suelta al que más lleva callado, que uno de los que
    // se conocen se presenta en un momento.
    if !mia, callados.count >= 8 { callados[0].cierra() }
    let h = Hilo(c, mia: mia)
    if !mia { callados.append(h); cola.asyncAfter(deadline: .now() + 15) { [weak h] in if let h, callados.contains(where: { $0 === h }) { h.cierra() } } }
    var suyo = con ?? ""
    h.acaba = {
        callados.removeAll { $0 === h }
        if let con { intentando.remove(con) }
        if hilos[suyo] === h { hilos[suyo] = nil; di(["desconectado": suyo]) }
    }
    h.recibe = { t, d in atender(suyo, h, t, d) }
    h.empieza {
        callados.removeAll { $0 === h }
        let f = huella(de: c)
        guard conocidas.contains(f), con == nil || con == mac(f) else { h.cierra(); return }
        suyo = mac(f)
        intentando.remove(suyo)
        if let otro = hilos[suyo] {
            // Los dos han llamado a la vez: vale la del nombre menor. Si la otra lleva un rato, es que se quedó colgada.
            let buena = mia == (mac(yo.huella) < suyo)
            if !buena, Date().timeIntervalSince(otro.desde) < 10 { h.cierra(); return }
            hilos[suyo] = nil
            otro.cierra()
            di(["desconectado": suyo])
        }
        hilos[suyo] = h
        di(["conectado": suyo])
    }
}

func llamar() {
    for f in conocidas {
        let m = mac(f)
        if hilos[m] != nil || intentando.contains(m) { continue }
        let sitios: [NWEndpoint] = probando.isEmpty ? alrededor[m].map { [$0] } ?? [] : probando.dropFirst().map { .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: $0)!) }
        // Llama primero el de nombre menor; el otro, solo si pasa un rato y nadie ha llamado, por si un cortafuegos no deja entrar.
        if mac(yo.huella) > m, espera[m, default: Date()] > Date().addingTimeInterval(-12) { espera[m] = espera[m] ?? Date(); continue }
        espera[m] = nil
        for s in sitios { if probando.isEmpty { intentando.insert(m) }; acoger(NWConnection(to: s, using: parametros(nil) { $0 == f }), mia: true, con: m) }
    }
}
var espera: [String: Date] = [:]
cada.setEventHandler { escuchar(); llamar() }
cada.resume()

/// Escucha a los que ya se conocen. Si macOS deja caer la escucha, la vuelve a abrir el siguiente repaso.
func escuchar() {
    if escucha == nil, !conocidas.isEmpty { escucha = oyente(parametros(nil) { conocidas.contains($0) }, mac(yo.huella), "_bloodmarq._tcp", 0, cae: { escucha = nil }) { acoger($0, mia: false, con: nil) } }
}

func ponerMacs(_ huellas: [String]) {
    conocidas = Set(huellas.filter { $0.count == 64 })
    for (m, h) in hilos where !conocidas.contains(where: { mac($0) == m }) { h.cierra() }
    if conocidas.isEmpty {
        escucha?.cancel(); escucha = nil
        mira?.cancel(); mira = nil
        alrededor = [:]
        cada.schedule(deadline: .distantFuture)
        return
    }
    escuchar()
    if mira == nil, probando.isEmpty {
        mira = buscador("_bloodmarq._tcp") { sitios in
            alrededor = [:]
            for s in sitios { if case let .service(n, _, _, _) = s { alrededor[n] = s } }
            llamar()
        }
    }
    cada.schedule(deadline: .now(), repeating: probando.isEmpty ? 15 : 1, leeway: .seconds(probando.isEmpty ? 5 : 0))
}

func atender(_ m: String, _ h: Hilo, _ t: Tipo, _ d: Data) {
    guard hilos[m] === h else { return }
    switch t {
    case .texto: di(["dice": m, "texto": String(decoding: d, as: UTF8.self)])
    default: recibirArchivo(m, t, d)
    }
}

// Archivos

final class Llegada {
    let ruta: String, bytes: Int, tope: Int, de: String
    var f: FileHandle?, van = 0, total = 0, suma = ""
    init(_ ruta: String, _ bytes: Int, _ tope: Int, _ de: String) { self.ruta = ruta; self.bytes = bytes; self.tope = tope; self.de = de }
}
var llegadas: [Int: Llegada] = [:]
let disco = DispatchQueue(label: "disco", qos: .utility)

func sumar(_ ruta: String) -> String? {
    guard let f = FileHandle(forReadingAtPath: ruta) else { return nil }
    defer { try? f.close() }
    var s = SHA256()
    while true {
        guard let d = try? autoreleasepool(invoking: { try f.read(upToCount: 4_194_304) ?? Data() }) else { return nil }
        if d.isEmpty { break }
        s.update(data: d)
    }
    return hex(s.finalize())
}
func mide(_ ruta: String) -> Int { ((try? FileManager.default.attributesOfItem(atPath: ruta))?[.size] as? Int) ?? 0 }

/// Si caben `bytes` en el disco donde se va a dejar. Si no se sabe, no: entonces no se escribe.
func cabe(_ bytes: Int, _ ruta: String) -> Bool {
    let u = URL(fileURLWithPath: ruta).deletingLastPathComponent()
    if let hay = (try? u.resourceValues(forKeys: [.volumeAvailableCapacityKey]))?.volumeAvailableCapacity, hay - holgura > bytes { return true }
    // Lo que macOS puede hacer sitio borrando lo que vuelve a traer. Calcularlo tarda: con miles de imágenes, solo si hace falta.
    let v = try? u.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
    return Int(v?.volumeAvailableCapacityForImportantUsage ?? 0) - holgura > bytes
}
/// Siempre queda esto sin tocar, para que el Mac no se resienta.
let holgura = 1_000_000_000

/// Solo entra lo que se ha pedido, del Mac al que se le pidió, con el tamaño que dijo o, si no lo dijo, sin pasar de lo que mide algo así.
func recibirArchivo(_ m: String, _ t: Tipo, _ d: Data) {
    guard d.count >= 4 else { return }
    let id = d.prefix(4).reduce(0) { $0 << 8 | Int($1) }, resto = d.dropFirst(4)
    guard let l = llegadas[id], l.de == m else { return }
    func romper(_ borra: Bool) { try? l.f?.close(); llegadas[id] = nil; if borra { try? FileManager.default.removeItem(atPath: l.ruta) }; di(["roto": id]) }
    switch t {
    case .archivo:
        let o = objeto(Data(resto))
        guard let desde = o["desde"] as? Int, let bytes = o["bytes"] as? Int, let suma = o["suma"] as? String, l.bytes > 0 ? bytes == l.bytes : bytes <= l.tope, desde >= 0, desde == mide(l.ruta), desde <= bytes else { return romper(true) }
        guard cabe(bytes - desde, l.ruta) else { return romper(false) }
        if desde == 0 { FileManager.default.createFile(atPath: l.ruta, contents: nil) }
        guard let f = FileHandle(forWritingAtPath: l.ruta), (try? f.seekToEnd()) != nil else { return romper(false) }
        l.f = f; l.van = desde; l.suma = suma; l.total = bytes
    case .trozo:
        guard let f = l.f, l.van + resto.count <= l.total else { return romper(true) }
        do { try f.write(contentsOf: resto) } catch { return romper(false) }
        l.van += resto.count
    case .fin:
        guard let f = l.f, l.van == l.total else { return romper(true) }
        try? f.synchronize(); try? f.close()
        llegadas[id] = nil
        disco.async { let s = sumar(l.ruta); cola.async { if s == l.suma { di(["llegado": id, "suma": s!, "bytes": l.total]) } else { try? FileManager.default.removeItem(atPath: l.ruta); di(["roto": id]) } } }
    default: llegadas[id] = nil; di(["roto": id, "no": true])
    }
}

/// El número de un encargo, en cuatro bytes. Los que no caben no pasan de `obedecer`.
func cuatro(_ n: Int) -> Data { withUnsafeBytes(of: UInt32(truncatingIfNeeded: n).bigEndian) { Data($0) } }

func mandar(_ m: String, _ id: Int, _ ruta: String, _ desde: Int) {
    guard let h = hilos[m] else { return }
    disco.async {
        let bytes = mide(ruta)
        guard bytes > 0, desde >= 0, desde <= bytes, let suma = sumar(ruta), let f = FileHandle(forReadingAtPath: ruta), (try? f.seek(toOffset: UInt64(desde))) != nil else { cola.async { h.manda(.no, cuatro(id)) }; return }
        func sigue() {
            disco.async {
                // Cada trozo espera a que haya salido el anterior: nunca hay más de uno en la memoria.
                let d = (try? f.read(upToCount: trozo)) ?? Data()
                cola.async {
                    if d.isEmpty { try? f.close(); h.manda(.fin, cuatro(id)) { di(["mandado": id]) } } else { h.manda(.trozo, cuatro(id) + d) { sigue() } }
                }
            }
        }
        cola.async { h.manda(.archivo, cuatro(id) + json(["desde": desde, "bytes": bytes, "suma": suma])) { sigue() } }
    }
}

// Emparejar

/// Sin letras ni cifras que se confundan: ni la I ni el 1, ni la O ni el 0. Doce son sesenta bits.
let letras = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
let dura = 120.0
let maxIntentos = 5

final class Pareja {
    let clave: SymmetricKey
    var oye: NWListener?, busca: NWBrowser?, hilos: [Hilo] = [], fallos = 0, hecho = false, hallados: Set<String> = [], mal = false
    let caduca = DispatchSource.makeTimerSource(queue: cola)
    init(_ codigo: String, _ plazo: Double, _ fin: @escaping () -> Void) {
        // Cuesta calcularla a propósito: adivinar el código a partir de lo que se vea pasar llevaría mucho más de lo que dura.
        var k = [UInt8](repeating: 0, count: 32)
        let sal = Array("bloodmarq-emparejar-1".utf8)
        CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), codigo, codigo.utf8.count, sal, sal.count, CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), 400_000, &k, 32)
        clave = SymmetricKey(data: k)
        caduca.schedule(deadline: .now() + plazo)
        caduca.setEventHandler(handler: fin)
        caduca.resume()
    }
    func prueba(_ lado: String, _ quienEscribe: String, _ quienEnsena: String, _ n: String) -> Data { Data(HMAC<SHA256>.authenticationCode(for: Data("\(lado)|\(quienEscribe)|\(quienEnsena)|\(n)".utf8), using: clave)) }
    func vale(_ p: Any?, _ lado: String, _ a: String, _ b: String, _ n: String) -> Bool {
        guard let s = p as? String, let d = Data(base64Encoded: s) else { return false }
        return HMAC<SHA256>.isValidAuthenticationCode(d, authenticating: Data("\(lado)|\(a)|\(b)|\(n)".utf8), using: clave)
    }
    func deja() { hecho = true; caduca.cancel(); oye?.cancel(); busca?.cancel(); hilos.forEach { $0.cierra() }; hilos = [] }
}
var pareja: Pareja?

func acabarPareja(_ motivo: String?) { guard let p = pareja else { return }; pareja = nil; p.deja(); if let motivo { di(["sin_pareja": motivo]) } }
func azar() -> String { Data((0..<16).map { _ in UInt8.random(in: 0...255) }).base64EncodedString() }
func limpio(_ s: Any?) -> String { String((s as? String ?? "Mac").unicodeScalars.filter { !CharacterSet.controlCharacters.contains($0) }.prefix(80).map(Character.init)) }

func ensenar() {
    acabarPareja(nil)
    var g = SystemRandomNumberGenerator()
    let codigo = String((0..<12).map { _ in letras[Int(g.next() % 32)] })
    let p = Pareja(codigo, dura) { acabarPareja("caducado") }
    pareja = p
    p.oye = oyente(parametros(nil) { $0 != yo.huella }, azar().prefix(8).filter(\.isLetter) + "-par", "_bloodmarq-par._tcp", 1000) { c in
        guard !p.hecho, p.hilos.count < 4 else { c.cancel(); return }
        let h = Hilo(c, mia: false), reto = azar()
        p.hilos.append(h)
        h.acaba = { p.hilos.removeAll { $0 === h } }
        cola.asyncAfter(deadline: .now() + 15) { [weak h] in if !p.hecho { h?.cierra() } }
        var suya = "", probado = false
        h.recibe = { t, d in
            guard t == .texto, !p.hecho, d.count < 4096 else { return h.cierra() }
            let o = objeto(d)
            if probado {
                // El otro también ha quedado conforme: ya se conocen.
                if o["listo"] as? Bool == true { di(["emparejado": mac(suya), "huella": suya, "nombre": limpio(o["nombre"])]); acabarPareja(nil) } else { h.cierra() }
                return
            }
            suya = huella(de: c)
            let n = reto + "|" + (o["reto"] as? String ?? "")
            guard p.vale(o["prueba"], "escribe", suya, yo.huella, n) else {
                p.fallos += 1
                h.manda(.texto, json(["no": true])) { h.cierra() }
                if p.fallos >= maxIntentos { acabarPareja("intentos") }
                return
            }
            probado = true
            h.manda(.texto, json(["prueba": p.prueba("ensena", suya, yo.huella, n).base64EncodedString(), "nombre": nombre]))
        }
        h.empieza { h.manda(.texto, json(["reto": reto])) }
    }
    di(["codigo": "\(codigo.prefix(4))-\(codigo.dropFirst(4).prefix(4))-\(codigo.suffix(4))", "segundos": Int(dura)])
}

func escribir(_ escrito: String) {
    acabarPareja(nil)
    let codigo = String(escrito.uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) })
    guard codigo.count == 12, codigo.allSatisfy({ letras.contains($0) }) else { di(["sin_pareja": "mal escrito"]); return }
    let p = Pareja(codigo, 25) { acabarPareja(pareja?.mal == true ? "codigo" : "nadie") }
    pareja = p
    func probar(_ sitio: NWEndpoint) {
        guard !p.hecho, p.hallados.insert("\(sitio)").inserted else { return }
        let c = NWConnection(to: sitio, using: parametros(nil) { $0 != yo.huella }), h = Hilo(c, mia: true), reto = azar()
        p.hilos.append(h)
        h.acaba = { p.hilos.removeAll { $0 === h }; if !probando.isEmpty { p.hallados.remove("\(sitio)"); if !p.mal { cola.asyncAfter(deadline: .now() + 1) { probar(sitio) } } } }
        var n = ""
        h.recibe = { t, d in
            guard t == .texto, !p.hecho, d.count < 4096 else { return h.cierra() }
            let o = objeto(d), suya = huella(de: c)
            if n.isEmpty, let suyo = o["reto"] as? String {
                n = suyo + "|" + reto
                return h.manda(.texto, json(["reto": reto, "prueba": p.prueba("escribe", yo.huella, suya, n).base64EncodedString()]))
            }
            guard p.vale(o["prueba"], "ensena", yo.huella, suya, n) else {
                p.mal = true
                h.cierra()
                // Con uno solo a la vista no hay más que esperar.
                if p.hilos.isEmpty { cola.asyncAfter(deadline: .now() + 0.5) { if p.hilos.isEmpty, !p.hecho { acabarPareja("codigo") } } }
                return
            }
            // El nombre de este Mac solo se dice a quien ya ha demostrado que es él.
            h.manda(.texto, json(["listo": true, "nombre": nombre])) { di(["emparejado": mac(suya), "huella": suya, "nombre": limpio(o["nombre"])]); cola.asyncAfter(deadline: .now() + 0.3) { if pareja === p { acabarPareja(nil) } } }
        }
        h.empieza {}
    }
    if probando.isEmpty { p.busca = buscador("_bloodmarq-par._tcp") { $0.forEach(probar) } }
    else { for x in probando.dropFirst() { probar(.hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: x + 1000)!)) } }
}

// Lo que pide la app

di(["yo": mac(yo.huella), "huella": yo.huella])

DispatchQueue(label: "entrada").async {
    var resto = Data()
    while true {
        let d = FileHandle.standardInput.availableData
        if d.isEmpty { exit(0) }
        // Un mensaje largo llega en muchos trozos: solo se mira el nuevo.
        var va = d[...]
        while let i = va.firstIndex(of: 10) {
            resto.append(va[va.startIndex..<i])
            let linea = resto
            resto = Data()
            va = va[(i + 1)...]
            cola.async { obedecer(objeto(linea)) }
        }
        resto.append(va)
    }
}

func obedecer(_ o: [String: Any]) {
    let m = o["mac"] as? String ?? "", id = o["id"] as? Int ?? 0, ruta = o["ruta"] as? String ?? "", vale = UInt32(exactly: id) != nil && id > 0
    switch o["orden"] as? String ?? "" {
    case "macs": ponerMacs(o["huellas"] as? [String] ?? [])
    case "ensenar": ensenar()
    case "escribir": escribir(o["codigo"] as? String ?? "")
    case "dejar": acabarPareja(nil)
    case "di": if let h = hilos[m] { h.manda(.texto, Data((o["texto"] as? String ?? "").utf8)) }
    case "espera" where vale: llegadas[id] = Llegada(ruta, o["bytes"] as? Int ?? 0, o["tope"] as? Int ?? 0, m)
    case "manda" where vale: mandar(m, id, ruta, o["desde"] as? Int ?? 0)
    case "corta": hilos[m]?.cierra()
    default: break
    }
}

dispatchMain()
