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
    private var ultEnvio = Date.distantPast
    private var enviando = false
    private let servidores = ["wss://broker.hivemq.com:8884/mqtt", "wss://broker.emqx.io:8084/mqtt"]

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
        guard l.horizontalAccuracy > 0, l.horizontalAccuracy <= 40 else { return }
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

    /// En movimiento cada 10 s; quieto cada minuto
    private func enviar(forzar: Bool) {
        guard let clave = clave, !enviando else { return }
        let ahora = Date(), moviendo = (ultimo.map { ahora.timeIntervalSince($0.timestamp) < 30 } ?? false)
        if !forzar && ahora.timeIntervalSince(ultEnvio) < (moviendo ? 10 : 60) { return }
        enviando = true
        ultEnvio = ahora
        let hoy = Calendar.current.startOfDay(for: ahora)
        guard CMPedometer.isStepCountingAvailable() else { publicar(clave, pasos: nil, ahora: ahora); return }
        podometro.queryPedometerData(from: hoy, to: ahora) { [weak self] d, _ in
            guard let self = self else { return }
            self.cola.async {
                var p: [Double]? = nil
                if let d = d {
                    let n = d.numberOfSteps.intValue
                    if n != self.ultPasos { p = [(ahora.timeIntervalSince1970 * 1000).rounded(), Double(n), ((d.distance?.doubleValue ?? 0) * 10).rounded() / 10, Double(d.floorsAscended?.intValue ?? 0)] }
                }
                self.publicar(clave, pasos: p, ahora: ahora)
            }
        }
    }

    private func publicar(_ clave: SymmetricKey, pasos: [Double]?, ahora: Date) {
        let lote = puntos, k = Envio.dia.string(from: ahora), t = (ahora.timeIntervalSince1970 * 1000).rounded()
        var o: [String: Any] = [:]
        func valor(_ v: [String: Any]) -> String? { (try? JSONSerialization.data(withJSONObject: v)).flatMap { String(data: $0, encoding: .utf8) } }
        let deHoy = lote.filter { Envio.dia.string(from: Date(timeIntervalSince1970: $0[0] / 1000)) == k }
        if !deHoy.isEmpty, let v = valor(["k": k, "p": deHoy]) { o["salud-ruta-vivo"] = [t, v] }
        if let p = pasos, let v = valor(["k": k, "s": [p]]) { o["salud-pasos-vivo"] = [t, v] }
        if o.isEmpty { enviando = false; return }
        let msg: [String: Any] = ["id": UUID().uuidString, "de": "ip-nativo", "t": t, "o": o]
        guard let json = try? JSONSerialization.data(withJSONObject: msg),
              let sellado = try? AES.GCM.seal(json, using: clave).combined else { enviando = false; return }
        let tema = canal + "/d"
        let tarea = UIApplication.shared.beginBackgroundTask(withName: "envio", expirationHandler: nil)
        let grupo = DispatchGroup(); var ok = false
        for s in servidores {
            grupo.enter()
            MQTT.publicar(servidor: s, tema: tema, datos: sellado) { bien in self.cola.async { if bien { ok = true }; grupo.leave() } }
        }
        grupo.notify(queue: cola) {
            if ok {
                self.puntos.removeFirst(min(lote.count, self.puntos.count))
                if let p = pasos { self.ultPasos = Int(p[1]) }
            } else {
                self.ultEnvio = Date().addingTimeInterval(-50)   // reintenta en ~10 s
            }
            self.enviando = false
            UIApplication.shared.endBackgroundTask(tarea)
        }
    }
}

/// MQTT 3.1.1 mínimo sobre WebSocket: conectar, publicar un mensaje y desconectar
enum MQTT {
    private static func largo(_ n: Int) -> [UInt8] {
        var x = n, out: [UInt8] = []
        repeat { var b = UInt8(x % 128); x /= 128; if x > 0 { b |= 0x80 }; out.append(b) } while x > 0
        return out
    }
    private static func cadena(_ s: String) -> [UInt8] { let b = Array(s.utf8); return [UInt8(b.count >> 8), UInt8(b.count & 255)] + b }

    static func publicar(servidor: String, tema: String, datos: Data, listo: @escaping (Bool) -> Void) {
        guard let url = URL(string: servidor) else { listo(false); return }
        let ws = URLSession.shared.webSocketTask(with: url, protocols: ["mqtt"])
        let candado = NSLock()
        var terminado = false
        let fin: (Bool) -> Void = { b in
            candado.lock(); let ya = terminado; terminado = true; candado.unlock()
            if ya { return }
            ws.cancel(with: .normalClosure, reason: nil); listo(b)
        }
        DispatchQueue.global().asyncAfter(deadline: .now() + 15) { fin(false) }
        ws.resume()
        let id = "msn-" + String(UUID().uuidString.prefix(10))
        let vh: [UInt8] = cadena("MQTT") + [4, 0x02, 0, 60]
        let pl = cadena(id)
        let connect = Data([0x10] + largo(vh.count + pl.count) + vh + pl)
        ws.send(.data(connect)) { e in
            if e != nil { fin(false); return }
            ws.receive { r in
                guard case .success(let m) = r, case .data(let d) = m, d.count >= 4, d[d.startIndex] == 0x20, d[d.startIndex + 3] == 0 else { fin(false); return }
                let cuerpo = cadena(tema) + Array(datos)
                let pub = Data([0x30] + largo(cuerpo.count) + cuerpo)
                ws.send(.data(pub)) { e in
                    if e != nil { fin(false); return }
                    ws.send(.data(Data([0xE0, 0x00]))) { _ in DispatchQueue.global().asyncAfter(deadline: .now() + 0.5) { fin(true) } }
                }
            }
        }
    }
}
