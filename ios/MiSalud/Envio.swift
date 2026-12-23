import Foundation
import UIKit
import CoreLocation
import CoreMotion
import CryptoKit

/// Manda en vivo a tu PC tu ubicación y tus pasos, aunque la app esté en segundo plano o la pantalla bloqueada.
/// Va cifrado (AES-GCM) con el secreto que solo comparten tu PC y tu iPhone, por el mismo canal en vivo (MQTT) que usa la página.
final class Envio: NSObject {
    static let shared = Envio()

    private var clave: SymmetricKey?
    private var canal = ""
    private let cola = DispatchQueue(label: "misalud.envio")
    private let podometro = CMPedometer()
    private var puntos: [[Double]] = []          // [t ms, lat, lon, precisión, velocidad]
    private var ultimo: CLLocation?
    private var ultPasos = -1
    private var sueno: [String] = []            // desbloqueos, bloqueos y llamadas desde el último envío
    private var ultReg = Date.distantPast
    /* el último registro que sí llegó: si estuviste sin internet, el siguiente manda todo lo que faltó (hasta 12 h) */
    private var ultRegOk = (UserDefaults.standard.object(forKey: "envio-ultRegOk") as? Date) ?? Date.distantPast
    private var ultEnvio = Date.distantPast
    private var enviando = false
    private lazy var conexiones = ["wss://broker.hivemq.com:8884/mqtt", "wss://broker.emqx.io:8084/mqtt"].map { Conexion(servidor: $0) }

    private static let dia: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone.current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    override init() {
        super.init()
        if let s = UserDefaults.standard.string(forKey: "envio-secreto") { derivar(s) }
    }

    /// La página le pasa el secreto una vez; se queda guardado en la app
    func configurar(secreto: String) {
        guard derivar(secreto) else { return }
        UserDefaults.standard.set(secreto, forKey: "envio-secreto")
        cola.async { self.enviar(forzar: true) }
    }

    @discardableResult
    private func derivar(_ b64: String) -> Bool {
        var s = b64.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/").replacingOccurrences(of: "=", with: "")
        while s.count % 4 != 0 { s += "=" }
        guard let raw = Data(base64Encoded: s), raw.count >= 32 else { return false }
        let ikm = SymmetricKey(data: raw), sal = Data("mi-salud".utf8)
        let k = HKDF<SHA256>.deriveKey(inputKeyMaterial: ikm, salt: sal, info: Data("sync".utf8), outputByteCount: 32)
        let c = HKDF<SHA256>.deriveKey(inputKeyMaterial: ikm, salt: sal, info: Data("canal".utf8), outputByteCount: 16)
        let hex = c.withUnsafeBytes { Data($0) }.map { String(format: "%02x", $0) }.joined()
        cola.async { self.clave = k; self.canal = "misalud/" + hex }
        return true
    }

    /// Cada lectura buena del GPS
    func punto(_ l: CLLocation) {
        guard l.horizontalAccuracy > 0, l.horizontalAccuracy <= Control.actual.envioPrecision else { return }
        cola.async {
            if let u = self.ultimo, l.distance(from: u) < max(5, l.horizontalAccuracy / 2), l.timestamp.timeIntervalSince(u.timestamp) < 60 { return }
            self.ultimo = l
            self.puntos.append([(l.timestamp.timeIntervalSince1970 * 1000).rounded(), l.coordinate.latitude, l.coordinate.longitude,
                                l.horizontalAccuracy.rounded(), l.speed >= 0 ? (l.speed * 10).rounded() / 10 : -1])
            if self.puntos.count > 3000 { self.puntos.removeFirst(self.puntos.count - 3000) }
            self.enviar(forzar: false)
        }
    }

    /// Cada segundo desde el latido del rastreo: revisa si toca mandar
    func latido() { cola.async { self.enviar(forzar: false) } }

    /// Un desbloqueo, bloqueo o llamada: sale al momento (con esto la PC sabe cuándo duermes)
    func evento(_ linea: String) {
        cola.async { self.sueno.append(linea); if self.sueno.count > 500 { self.sueno.removeFirst(self.sueno.count - 500) }; self.ultReg = .distantPast; self.enviar(forzar: true) }
    }

    /// En movimiento cada segundo; quieto cada 30 s (la conexión se queda abierta, así cada envío tarda milisegundos)
    private func enviar(forzar: Bool) {
        let c = Control.actual
        guard c.envioNativo, let clave = clave, !enviando else { return }
        let ahora = Date(), moviendo = (ultimo.map { ahora.timeIntervalSince($0.timestamp) < 30 } ?? false)
        if !forzar && ahora.timeIntervalSince(ultEnvio) < (moviendo ? c.envioMovSeg : c.envioQuietoSeg) { return }
        enviando = true
        ultEnvio = ahora
        let hoy = Calendar.current.startOfDay(for: ahora)
        /* cada minuto (o al momento si hubo desbloqueo/bloqueo): el registro con tu sueño y tus pasos por bloques,
           el mismo que lee la página al abrir la app; así en la PC funcionan todas las pestañas aunque la app esté cerrada */
        let conReg = ahora.timeIntervalSince(ultReg) >= 60
        let sigue: (String?) -> Void = { reg in
            guard CMPedometer.isStepCountingAvailable() else { self.publicar(clave, pasos: nil, reg: reg, ahora: ahora); return }
            self.podometro.queryPedometerData(from: hoy, to: ahora) { [weak self] d, _ in
                guard let self = self else { return }
                self.cola.async {
                    var p: [Double]? = nil
                    if let d = d {
                        let n = d.numberOfSteps.intValue
                        if n != self.ultPasos { p = [(ahora.timeIntervalSince1970 * 1000).rounded(), Double(n), ((d.distance?.doubleValue ?? 0) * 10).rounded() / 10, Double(d.floorsAscended?.intValue ?? 0)] }
                    }
                    self.publicar(clave, pasos: p, reg: reg, ahora: ahora)
                }
            }
        }
        if !conReg { sigue(nil); return }
        let ev = sueno
        let desde = max(ahora.addingTimeInterval(-12 * 3600), min(ahora.addingTimeInterval(-1800), self.ultRegOk.addingTimeInterval(-300)))
        DispatchQueue.main.async {
            Rastreo.shared.pasosYActividad(desde: desde, hasta: ahora) { lineas in
                self.cola.async { sigue("##sueno\n" + ev.joined(separator: "\n") + "\n##sol\n" + lineas.joined(separator: "\n")) }
            }
        }
    }

    /// Lo que mande motor.js: {clave: [ms, "valor"]}, cifrado, por el mismo canal en vivo
    func publicarMotor(_ o: [String: Any], listo: @escaping (Bool) -> Void) {
        cola.async {
            guard let clave = self.clave, !o.isEmpty else { listo(false); return }
            let t = (Date().timeIntervalSince1970 * 1000).rounded()
            let msg: [String: Any] = ["id": UUID().uuidString, "de": "ip-motor", "t": t, "o": o]
            guard JSONSerialization.isValidJSONObject(msg), let json = try? JSONSerialization.data(withJSONObject: msg),
                  let sellado = try? AES.GCM.seal(json, using: clave).combined else { listo(false); return }
            let tema = self.canal + "/d", grupo = DispatchGroup()
            var ok = false
            for c in self.conexiones {
                grupo.enter()
                c.publicar(tema: tema, datos: sellado) { bien in self.cola.async { if bien { ok = true }; grupo.leave() } }
            }
            grupo.notify(queue: self.cola) { listo(ok) }
        }
    }

    private func publicar(_ clave: SymmetricKey, pasos: [Double]?, reg: String?, ahora: Date) {
        let lote = puntos, k = Envio.dia.string(from: ahora), t = (ahora.timeIntervalSince1970 * 1000).rounded()
        var o: [String: Any] = [:]
        func valor(_ v: [String: Any]) -> String? { (try? JSONSerialization.data(withJSONObject: v)).flatMap { String(data: $0, encoding: .utf8) } }
        let deHoy = lote.filter { Envio.dia.string(from: Date(timeIntervalSince1970: $0[0] / 1000)) == k }
        if !deHoy.isEmpty, let v = valor(["k": k, "p": deHoy]) { o["salud-ruta-vivo"] = [t, v] }
        if let p = pasos, let v = valor(["k": k, "s": [p]]) { o["salud-pasos-vivo"] = [t, v] }
        if let r = reg, let v = valor(["t": t, "txt": r]) { o["salud-registro"] = [t, v] }
        let enviados = reg != nil ? sueno.count : 0
        if o.isEmpty { enviando = false; return }
        let msg: [String: Any] = ["id": UUID().uuidString, "de": "ip-nativo", "t": t, "o": o]
        guard let json = try? JSONSerialization.data(withJSONObject: msg),
              let sellado = try? AES.GCM.seal(json, using: clave).combined else { enviando = false; return }
        let tema = canal + "/d"
        let tarea = UIApplication.shared.beginBackgroundTask(withName: "envio", expirationHandler: nil)
        let grupo = DispatchGroup(); var ok = false
        for c in conexiones {
            grupo.enter()
            c.publicar(tema: tema, datos: sellado) { bien in self.cola.async { if bien { ok = true }; grupo.leave() } }
        }
        grupo.notify(queue: cola) {
            if ok {
                self.puntos.removeFirst(min(lote.count, self.puntos.count))
                if let p = pasos { self.ultPasos = Int(p[1]) }
                if reg != nil { self.ultReg = ahora; self.ultRegOk = ahora; UserDefaults.standard.set(ahora, forKey: "envio-ultRegOk"); self.sueno.removeFirst(min(enviados, self.sueno.count)) }
            } else {
                self.ultEnvio = Date().addingTimeInterval(-28)   // reintenta en ~2 s
            }
            self.enviando = false
            UIApplication.shared.endBackgroundTask(tarea)
        }
    }
}

/// MQTT 3.1.1 mínimo sobre WebSocket, con la conexión abierta todo el tiempo (se reconecta sola)
final class Conexion: NSObject {
    private let servidor: URL
    private let cola = DispatchQueue(label: "misalud.mqtt")
    private var ws: URLSessionWebSocketTask?
    private var lista = false
    private var pendientes: [(Data, (Bool) -> Void)] = []
    private var latido: DispatchSourceTimer?

    init(servidor: String) { self.servidor = URL(string: servidor)! }

    private static func largo(_ n: Int) -> [UInt8] {
        var x = n, out: [UInt8] = []
        repeat { var b = UInt8(x % 128); x /= 128; if x > 0 { b |= 0x80 }; out.append(b) } while x > 0
        return out
    }
    private static func cadena(_ s: String) -> [UInt8] { let b = Array(s.utf8); return [UInt8(b.count >> 8), UInt8(b.count & 255)] + b }

    func publicar(tema: String, datos: Data, listo: @escaping (Bool) -> Void) {
        let cuerpo = Conexion.cadena(tema) + Array(datos)
        let pub = Data([0x30] + Conexion.largo(cuerpo.count) + cuerpo)
        cola.async {
            if self.lista, let ws = self.ws {
                ws.send(.data(pub)) { e in if e != nil { self.cola.async { self.caer() } }; listo(e == nil) }
            } else {
                if self.pendientes.count > 20 { self.pendientes.removeFirst().1(false) }
                self.pendientes.append((pub, listo))
                if self.ws == nil { self.conectar() }
            }
        }
    }

    private func conectar() {
        let ws = URLSession.shared.webSocketTask(with: servidor, protocols: ["mqtt"])
        self.ws = ws; lista = false
        ws.resume()
        let vh: [UInt8] = Conexion.cadena("MQTT") + [4, 0x02, 0, 60]
        let pl = Conexion.cadena("msn-" + String(UUID().uuidString.prefix(10)))
        ws.send(.data(Data([0x10] + Conexion.largo(vh.count + pl.count) + vh + pl))) { e in if e != nil { self.cola.async { self.caer() } } }
        recibir(ws)
        cola.asyncAfter(deadline: .now() + 12) { if self.ws === ws && !self.lista { self.caer() } }
    }

    private func recibir(_ ws: URLSessionWebSocketTask) {
        ws.receive { r in
            self.cola.async {
                guard self.ws === ws else { return }
                switch r {
                case .failure: self.caer()
                case .success(let m):
                    if case .data(let d) = m, d.count >= 4, d[d.startIndex] == 0x20 {
                        if d[d.startIndex + 3] == 0 { self.listo() } else { self.caer(); return }
                    }
                    self.recibir(ws)
                }
            }
        }
    }

    private func listo() {
        lista = true
        let p = pendientes; pendientes = []
        for (pub, fin) in p { ws?.send(.data(pub)) { e in fin(e == nil) } }
        /* ping cada 30 s para que el servidor no la cierre */
        latido?.cancel()
        let t = DispatchSource.makeTimerSource(queue: cola)
        t.schedule(deadline: .now() + 30, repeating: 30)
        t.setEventHandler { [weak self] in self?.ws?.send(.data(Data([0xC0, 0x00]))) { e in if e != nil { self?.cola.async { self?.caer() } } } }
        t.resume(); latido = t
    }

    private func caer() {
        latido?.cancel(); latido = nil
        ws?.cancel(with: .goingAway, reason: nil); ws = nil; lista = false
        let p = pendientes; pendientes = []
        for (_, fin) in p { fin(false) }
    }
}
