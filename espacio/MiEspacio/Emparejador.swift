import AVFoundation
import IDevice
import UIKit
import UserNotifications

/// Empareja el iPhone consigo mismo, sin PC: se anuncia como si fuera una computadora, tú la eliges en
/// Ajustes › Privacidad y seguridad › Modo de desarrollador y pones ahí el número que te enseña. Se hace una sola vez.
@MainActor
final class Emparejador: NSObject, NetServiceDelegate {
    static let shared = Emparejador()
    nonisolated static let tope: TimeInterval = 300

    private(set) var fase = "", codigo = "", error = ""
    private var anuncio: NetService?, musica: AVAudioPlayer?, para_: Bandera?, quien = 0

    final class Bandera: @unchecked Sendable {
        private let c = NSLock(); private var b = false
        var alto: Bool { get { c.lock(); defer { c.unlock() }; return b } set { c.lock(); b = newValue; c.unlock() } }
    }
    private final class Avisa { let f: @Sendable (String) -> Void; init(_ f: @escaping @Sendable (String) -> Void) { self.f = f } }

    func estado() -> [String: Any] { ["fase": fase, "codigo": codigo, "e": error] }

    func empieza() {
        guard para_ == nil else { return }
        fase = "abre"; codigo = ""; error = ""; quien += 1
        var h: OpaquePointer?, id: UnsafeMutablePointer<CChar>?, txt: UnsafeMutablePointer<UInt8>?, n: UInt = 0
        do {
            try Telefono.nombre.withCString { try Telefono.ve(pairable_host_prepare($0, nil, false, &h, &id, &txt, &n, nil)) }
            guard let h, let id, let txt else { throw Telefono.Falla(m: "no se pudo preparar") }
            defer { idevice_string_free(id); idevice_data_free(txt, n) }
            let (s, puerto) = try Self.escucha()
            let d = (try? PropertyListSerialization.propertyList(from: Data(bytes: txt, count: Int(n)), format: nil)) as? [String: String] ?? [:]
            let a = NetService(domain: "local.", type: "_remotepairing-pairable-host._tcp.", name: String(cString: id), port: Int32(puerto))
            a.setTXTRecord(NetService.data(fromTXTRecord: d.mapValues { Data($0.utf8) }))
            a.delegate = self
            anuncio = a
            a.publish()
            silencio(true)
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
            let b = Bandera(), yo = quien
            para_ = b
            nonisolated(unsafe) let hh = h
            DispatchQueue.global(qos: .userInitiated).async {
                let r = Self.espera(hh, s, b) { pin in Task { @MainActor in self.llego(pin, yo) } }
                pairable_host_free(hh)
                Task { @MainActor in self.acabo(r, yo) }
            }
        } catch {
            if let h { pairable_host_free(h) }
            fase = "mal"; self.error = (error as? Telefono.Falla)?.m ?? "\(error)"
        }
    }

    func para() { para_?.alto = true; if fase != "listo" { fase = "" }; codigo = "" }

    private func llego(_ pin: String, _ de: Int) {
        guard de == quien, para_ != nil else { return }
        codigo = pin; fase = "codigo"
        // estás en Ajustes, no aquí: el número te llega como aviso
        let c = UNMutableNotificationContent()
        c.title = pin; c.body = "Escribe este número en Ajustes"; c.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "p.codigo", content: c, trigger: nil))
    }

    private func acabo(_ r: Result<Data, Error>, _ de: Int) {
        guard de == quien else { return }
        let cancelado = para_?.alto == true
        anuncio?.stop(); anuncio = nil; para_ = nil; codigo = ""
        silencio(false)
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: ["p.codigo"])
        switch r {
        case let .success(d): Telefono.shared.pon(llave: d); fase = "listo"
        case let .failure(e):
            if fase == "mal" { break }      // ya se dijo por qué
            fase = cancelado ? "" : "mal"; error = cancelado ? "" : (e as? Telefono.Falla)?.m ?? "\(e)"
        }
    }

    func netServiceDidPublish(_ sender: NetService) { if fase == "abre" { fase = "busca" } }
    func netService(_ sender: NetService, didNotPublish errorDict: [String: NSNumber]) { error = "Activa Red local en Ajustes › Mi espacio"; para_?.alto = true; fase = "mal" }

    /// Mientras estás en Ajustes iOS dormiría la app: un sonido mudo la deja despierta, y se apaga al terminar
    private func silencio(_ si: Bool) {
        let s = AVAudioSession.sharedInstance()
        guard si else { musica?.stop(); musica = nil; try? s.setActive(false, options: .notifyOthersOnDeactivation); return }
        try? s.setCategory(.playback, options: .mixWithOthers)
        try? s.setActive(true)
        let n: UInt32 = 16000
        var w = Data("RIFF".utf8)
        func u32(_ x: UInt32) { withUnsafeBytes(of: x.littleEndian) { w.append(contentsOf: $0) } }
        func u16(_ x: UInt16) { withUnsafeBytes(of: x.littleEndian) { w.append(contentsOf: $0) } }
        u32(36 + n); w.append(Data("WAVEfmt ".utf8)); u32(16); u16(1); u16(1); u32(8000); u32(16000); u16(2); u16(16); w.append(Data("data".utf8)); u32(n); w.append(Data(count: Int(n)))
        musica = try? AVAudioPlayer(data: w)
        musica?.numberOfLoops = -1
        musica?.play()
    }

    // MARK: El otro lado de la plática

    private nonisolated static func escucha() throws -> (Int32, UInt16) {
        let s = socket(AF_INET6, SOCK_STREAM, 0)
        guard s >= 0 else { throw Telefono.Falla(m: "socket") }
        var no: Int32 = 0, a = sockaddr_in6(), n = socklen_t(MemoryLayout<sockaddr_in6>.size)
        setsockopt(s, IPPROTO_IPV6, IPV6_V6ONLY, &no, socklen_t(MemoryLayout<Int32>.size))
        a.sin6_family = sa_family_t(AF_INET6)
        a.sin6_len = UInt8(n)
        let ok = withUnsafeMutablePointer(to: &a) { p in p.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(s, $0, n) == 0 && listen(s, 4) == 0 && getsockname(s, $0, &n) == 0 } }
        guard ok else { close(s); throw Telefono.Falla(m: "puerto") }
        return (s, UInt16(bigEndian: a.sin6_port))
    }

    private nonisolated static func espera(_ h: OpaquePointer, _ s: Int32, _ b: Bandera, _ pin: @escaping @Sendable (String) -> Void) -> Result<Data, Error> {
        defer { close(s) }
        let fin = Date().addingTimeInterval(tope), ctx = Unmanaged.passRetained(Avisa(pin)), x = Conecta()
        defer { ctx.release() }
        var ult = Telefono.Falla(m: "Se acabó el tiempo")
        // si se cancela a media plática, se corta la conexión para que la llamada de abajo regrese
        DispatchQueue.global().async { while !x.fin { if b.alto || Date() > fin { x.corta(); return }; usleep(200_000) } }
        defer { x.fin = true }
        while !b.alto, Date() < fin {
            var p = pollfd(fd: s, events: Int16(POLLIN), revents: 0)
            guard poll(&p, 1, 300) > 0 else { continue }
            let c = accept(s, nil, nil)
            guard c >= 0 else { continue }
            var si: Int32 = 1
            setsockopt(c, SOL_SOCKET, SO_NOSIGPIPE, &si, socklen_t(MemoryLayout<Int32>.size))
            x.pon(c)
            defer { x.quita(); close(c) }
            var f: OpaquePointer?
            do {
                try Telefono.ve(pairable_host_accept_fd(h, c, { p, ctx in
                    guard let p, let ctx else { return }
                    Unmanaged<Avisa>.fromOpaque(ctx).takeUnretainedValue().f(String(cString: p))
                }, ctx.toOpaque(), nil, &f))
                guard let f else { throw Telefono.Falla(m: "sin llave") }
                defer { rp_pairing_file_free(f) }
                return .success(try Telefono.datos(f))
            } catch let e as Telefono.Falla { ult = e } catch { return .failure(error) }      // una visita que no era: seguir esperando
        }
        return .failure(ult)
    }

    private final class Conecta: @unchecked Sendable {
        private let l = NSLock(); private var c: Int32 = -1, ya = false
        var fin: Bool { get { l.lock(); defer { l.unlock() }; return ya } set { l.lock(); ya = newValue; l.unlock() } }
        func pon(_ x: Int32) { l.lock(); c = x; l.unlock() }
        func quita() { l.lock(); c = -1; l.unlock() }
        func corta() { l.lock(); if c >= 0 { shutdown(c, SHUT_RDWR) }; l.unlock() }
    }
}
