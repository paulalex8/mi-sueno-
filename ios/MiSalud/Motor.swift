import Foundation
import JavaScriptCore
import CoreLocation
import CoreMotion
import UIKit
import UserNotifications

/// El motor a distancia: lo que hace la app en segundo plano (qué mide, cuándo y qué le manda a tu PC)
/// puede vivir en salud/motor.js en GitHub. La app lo baja sola, lo guarda y lo corre, también con la
/// pantalla bloqueada. Así casi cualquier cambio llega sin reinstalar nada ni conectar el cable.
/// Si no hay internet usa la última copia que bajó. Si motor.js falla, la app sigue midiendo como siempre.
final class Motor {
    static let shared = Motor()

    private let cola = DispatchQueue(label: "misalud.motor")
    private var ctx: JSContext?
    private var gen = 0
    private var codigo = ""
    private var ultRevision = Date.distantPast
    private var revisando = false
    private var timers: [Int: DispatchSourceTimer] = [:]
    private var siguiente = 0
    private var errores: [String] = []
    private var bitacora: [String] = []
    private let podometro = CMPedometer()
    private let movimiento = CMMotionActivityManager()
    private let fila = OperationQueue()

    private var archivo: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("motor.js")
    }

    /// Al abrir la app (también cuando iOS la despierta en segundo plano)
    func iniciar() {
        cola.async {
            if self.ctx == nil, let s = try? String(contentsOf: self.archivo, encoding: .utf8), !s.isEmpty { self.arrancar(s) }
        }
        revisar(forzar: true)
    }

    /// Baja motor.js si toca (cada motorMin minutos, o al momento con forzar) y lo reinicia si cambió
    func revisar(forzar: Bool = false) {
        let c = Control.actual
        cola.async {
            let ahora = Date()
            if self.revisando || (!forzar && ahora.timeIntervalSince(self.ultRevision) < c.motorMin * 60) { return }
            guard var p = URLComponents(string: c.motor), p.scheme == "https" else { return }
            self.revisando = true
            self.ultRevision = ahora
            p.queryItems = [URLQueryItem(name: "t", value: String(Int(ahora.timeIntervalSince1970)))]
            guard let u = p.url else { self.revisando = false; return }
            var r = URLRequest(url: u, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: 25)
            r.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
            URLSession.shared.dataTask(with: r) { d, resp, _ in
                self.cola.async {
                    self.revisando = false
                    guard let d = d, (resp as? HTTPURLResponse)?.statusCode == 200,
                          let s = String(data: d, encoding: .utf8), !s.isEmpty, s != self.codigo else { return }
                    try? d.write(to: self.archivo, options: .atomic)
                    self.arrancar(s)
                }
            }.resume()
        }
    }

    // MARK: - Avisos de lo que mide el iPhone (motor.js los recibe si define la función)

    func ubicacion(_ l: CLLocation) {
        let p: [String: Any] = ["lat": l.coordinate.latitude, "lon": l.coordinate.longitude, "acc": l.horizontalAccuracy,
                                "v": l.speed, "rumbo": l.course, "alt": l.altitude, "t": (l.timestamp.timeIntervalSince1970 * 1000).rounded()]
        cola.async { self.llamar("onUbicacion", [p]) }
    }

    func pasos(_ n: Int, _ m: Double, _ su: Int, _ t: Date) {
        let p: [String: Any] = ["n": n, "d": m, "su": su, "t": (t.timeIntervalSince1970 * 1000).rounded()]
        cola.async { self.llamar("onPasos", [p]) }
    }

    func evento(_ tipo: String, _ texto: String) {
        cola.async { self.llamar("onEvento", [tipo, texto]) }
    }

    /// Cada segundo, desde el reloj del rastreo
    func latido() {
        revisar()
        cola.async { self.llamar("onLatido") }
    }

    /// La página de la app le habla al motor con postMessage({motor: ...})
    func dePagina(_ x: Any) {
        guard JSONSerialization.isValidJSONObject(["x": x]),
              let d = try? JSONSerialization.data(withJSONObject: ["x": x]),
              let s = String(data: d, encoding: .utf8) else { return }
        cola.async {
            guard let c = self.ctx else { return }
            let vo: JSValue? = c.evaluateScript("(" + s + ").x")
            guard let v = vo else { return }
            self.llamar("onPagina", [v])
        }
    }

    // MARK: - Correr motor.js

    private func llamar(_ nombre: String, _ args: [Any] = []) {
        guard let c = ctx else { return }
        let fo: JSValue? = c.objectForKeyedSubscript(nombre)
        guard let f = fo, f.isObject else { return }
        f.call(withArguments: args)
    }

    private func anota(_ t: String) {
        bitacora.append(Rastreo.iso.string(from: Date()) + " " + String(t.prefix(300)))
        if bitacora.count > 60 { bitacora.removeFirst(bitacora.count - 60) }
    }

    private func error(_ t: String) {
        errores.append(Rastreo.iso.string(from: Date()) + " " + String(t.prefix(300)))
        if errores.count > 20 { errores.removeFirst(errores.count - 20) }
    }

    private func pon(_ o: JSValue, _ k: String, _ b: AnyObject) { o.setObject(b, forKeyedSubscript: k as NSString) }

    private func arrancar(_ s: String) {
        llamar("onDetener")
        for (_, t) in timers { t.cancel() }
        timers = [:]
        ctx = nil
        gen += 1
        let g = gen
        let co: JSContext? = JSContext()
        guard let c = co else { return }
        let no: JSValue? = JSValue(newObjectIn: c)
        guard let N = no else { return }
        c.name = "Mi salud: motor"
        c.exceptionHandler = { [weak self] _, e in self?.error(e?.toString() ?? "error") }

        let log: @convention(block) (String) -> Void = { [weak self] t in self?.anota(t) }
        pon(N, "log", unsafeBitCast(log, to: AnyObject.self))

        let guardar: @convention(block) (String, String) -> Void = { k, v in UserDefaults.standard.set(v, forKey: "motor." + k) }
        pon(N, "guardar", unsafeBitCast(guardar, to: AnyObject.self))

        let leer: @convention(block) (String) -> String? = { k in UserDefaults.standard.string(forKey: "motor." + k) }
        pon(N, "leer", unsafeBitCast(leer, to: AnyObject.self))

        /* manda a tu PC (cifrado, por el canal en vivo): un objeto {clave: [ms, "valor"]} igual que la sincronía de la página */
        let enviar: @convention(block) (String, JSValue) -> Void = { [weak self] json, fn in
            guard let d = json.data(using: .utf8), let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else {
                fn.call(withArguments: [false]); return
            }
            Envio.shared.publicarMotor(o) { ok in self?.cola.async { if self?.gen == g, fn.isObject { fn.call(withArguments: [ok]) } } }
        }
        pon(N, "enviar", unsafeBitCast(enviar, to: AnyObject.self))

        let http: @convention(block) (String, String, String, JSValue) -> Void = { [weak self] metodo, url, cuerpo, fn in
            guard let u = URL(string: url), u.scheme == "https" || u.scheme == "wss" else { fn.call(withArguments: [0, ""]); return }
            var r = URLRequest(url: u, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: 30)
            r.httpMethod = metodo.isEmpty ? "GET" : metodo
            if !cuerpo.isEmpty { r.httpBody = cuerpo.data(using: .utf8) }
            URLSession.shared.dataTask(with: r) { d, resp, _ in
                let st = (resp as? HTTPURLResponse)?.statusCode ?? 0
                let tx = d.flatMap { String(data: $0, encoding: .utf8) } ?? ""
                self?.cola.async { if self?.gen == g, fn.isObject { fn.call(withArguments: [st, tx]) } }
            }.resume()
        }
        pon(N, "http", unsafeBitCast(http, to: AnyObject.self))

        /* como http, pero con encabezados (por ejemplo la clave de OpenXBL para saber si tu Xbox está prendido) */
        let httpH: @convention(block) (String, String, String, String, JSValue) -> Void = { [weak self] metodo, url, encabezados, cuerpo, fn in
            guard let u = URL(string: url), u.scheme == "https" else { fn.call(withArguments: [0, ""]); return }
            var r = URLRequest(url: u, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: 30)
            r.httpMethod = metodo.isEmpty ? "GET" : metodo
            if let d = encabezados.data(using: .utf8), let h = (try? JSONSerialization.jsonObject(with: d)) as? [String: String] {
                for (k, v) in h where k.count < 64 && v.count < 512 { r.setValue(v, forHTTPHeaderField: k) }
            }
            if !cuerpo.isEmpty { r.httpBody = cuerpo.data(using: .utf8) }
            URLSession.shared.dataTask(with: r) { d, resp, _ in
                let st = (resp as? HTTPURLResponse)?.statusCode ?? 0
                let tx = d.flatMap { String(data: $0, encoding: .utf8) } ?? ""
                self?.cola.async { if self?.gen == g, fn.isObject { fn.call(withArguments: [st, tx]) } }
            }.resume()
        }
        pon(N, "httpH", unsafeBitCast(httpH, to: AnyObject.self))

        let temporizador: @convention(block) (Double, Bool, JSValue) -> Int = { [weak self] ms, repetir, fn in
            guard let self = self else { return 0 }
            self.siguiente += 1
            let id = self.siguiente
            let t = DispatchSource.makeTimerSource(queue: self.cola)
            let seg = max(ms, repetir ? 100 : 0) / 1000
            if repetir { t.schedule(deadline: .now() + seg, repeating: seg) } else { t.schedule(deadline: .now() + seg) }
            t.setEventHandler { [weak self] in
                guard let self = self, self.gen == g else { return }
                if !repetir { self.timers[id]?.cancel(); self.timers[id] = nil }
                fn.call(withArguments: [])
            }
            self.timers[id] = t
            t.resume()
            return id
        }
        pon(N, "temporizador", unsafeBitCast(temporizador, to: AnyObject.self))

        let cancelar: @convention(block) (Int) -> Void = { [weak self] id in self?.timers[id]?.cancel(); self?.timers[id] = nil }
        pon(N, "cancelar", unsafeBitCast(cancelar, to: AnyObject.self))

        /* pasos entre dos momentos (ms): fn({n, d, su, ba}) */
        let pasos: @convention(block) (Double, Double, JSValue) -> Void = { [weak self] a, b, fn in
            guard let self = self, CMPedometer.isStepCountingAvailable() else { fn.call(withArguments: [NSNull()]); return }
            self.podometro.queryPedometerData(from: Date(timeIntervalSince1970: a / 1000), to: Date(timeIntervalSince1970: b / 1000)) { d, _ in
                var r: Any = NSNull()
                if let d = d {
                    r = ["n": d.numberOfSteps.intValue, "d": d.distance?.doubleValue ?? 0,
                         "su": d.floorsAscended?.intValue ?? 0, "ba": d.floorsDescended?.intValue ?? 0] as [String: Any]
                }
                self.cola.async { if self.gen == g { fn.call(withArguments: [r]) } }
            }
        }
        pon(N, "pasos", unsafeBitCast(pasos, to: AnyObject.self))

        /* qué hacías entre dos momentos (ms): fn([{t, tipo, conf}]) */
        let actividad: @convention(block) (Double, Double, JSValue) -> Void = { [weak self] a, b, fn in
            guard let self = self, CMMotionActivityManager.isActivityAvailable() else { fn.call(withArguments: [[Any]()]); return }
            self.movimiento.queryActivityStarting(from: Date(timeIntervalSince1970: a / 1000), to: Date(timeIntervalSince1970: b / 1000), to: self.fila) { lista, _ in
                let r: [[String: Any]] = (lista ?? []).map { x in
                    let tipo = x.automotive ? "auto" : x.cycling ? "bici" : x.running ? "corre" : x.walking ? "camina" : x.stationary ? "quieto" : "?"
                    return ["t": (x.startDate.timeIntervalSince1970 * 1000).rounded(), "tipo": tipo, "conf": x.confidence.rawValue]
                }
                self.cola.async { if self.gen == g { fn.call(withArguments: [r]) } }
            }
        }
        pon(N, "actividad", unsafeBitCast(actividad, to: AnyObject.self))

        /* cambia ajustes de la app al momento (mismos nombres que control.json); null quita el cambio */
        let ajustar: @convention(block) (String) -> Void = { json in
            guard let d = json.data(using: .utf8), let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { return }
            DispatchQueue.main.async { Control.ponerExtra(o); Rastreo.shared.aplicarControl() }
        }
        pon(N, "ajustar", unsafeBitCast(ajustar, to: AnyObject.self))

        let notificar: @convention(block) (String, String) -> Void = { titulo, texto in
            let centro = UNUserNotificationCenter.current()
            centro.requestAuthorization(options: [.alert, .sound]) { ok, _ in
                guard ok else { return }
                let n = UNMutableNotificationContent()
                n.title = titulo
                n.body = texto
                n.sound = .default
                centro.add(UNNotificationRequest(identifier: UUID().uuidString, content: n, trigger: nil), withCompletionHandler: nil)
            }
        }
        pon(N, "notificar", unsafeBitCast(notificar, to: AnyObject.self))

        let aPagina: @convention(block) (String) -> Void = { json in DispatchQueue.main.async { Puente.shared.aPagina(json) } }
        pon(N, "aPagina", unsafeBitCast(aPagina, to: AnyObject.self))

        let registro: @convention(block) (String) -> Void = { linea in Rastreo.shared.escribir(linea, avisarMotor: false) }
        pon(N, "registro", unsafeBitCast(registro, to: AnyObject.self))

        let estado: @convention(block) () -> [String: Any] = { [weak self] in
            let b = Bundle.main.infoDictionary ?? [:]
            return ["app": b["CFBundleShortVersionString"] as? String ?? "", "build": b["CFBundleVersion"] as? String ?? "",
                    "envioNativo": Control.actual.envioNativo, "errores": self?.errores.suffix(5).map { $0 } ?? [],
                    "bitacora": self?.bitacora.suffix(10).map { $0 } ?? []]
        }
        pon(N, "estado", unsafeBitCast(estado, to: AnyObject.self))

        c.setObject(N, forKeyedSubscript: "N" as NSString)
        ctx = c
        codigo = s
        c.evaluateScript("""
        var console = { log: function(){ N.log(Array.prototype.join.call(arguments, ' ')); } };
        console.error = console.warn = function(){ N.log('ERROR ' + Array.prototype.join.call(arguments, ' ')); };
        function setTimeout(f, ms){ return N.temporizador(ms || 0, false, f); }
        function setInterval(f, ms){ return N.temporizador(ms || 0, true, f); }
        function clearTimeout(i){ N.cancelar(i); }
        var clearInterval = clearTimeout;
        """)
        c.evaluateScript(s)
        llamar("onArranque")
    }
}
