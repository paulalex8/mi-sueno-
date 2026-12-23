import Foundation

/// Control a distancia: la app lee salud/control.json de GitHub y ajusta cómo mide,
/// sin tener que volver a instalarla. Si no hay internet usa lo último que bajó.
struct Control: Codable, Equatable {
    var pagina = "https://paulalex8.github.io/mi-sueno-/salud/"
    var gps = true                 /* medir ubicación */
    var precision = "navegacion"   /* navegacion | mejor | 10m | 100m */
    var movSeg = 1.0               /* en movimiento: guardar un punto cada tantos segundos */
    var quietoSeg = 30.0           /* quieto: cada tantos segundos... */
    var quietoMetros = 15.0        /* ...o si te moviste más que esto */
    var precisionMax = 100.0       /* ignora lecturas peores que esto (metros) */
    var llamadaSeg = 240.0         /* durante una llamada, dejar constancia cada tantos segundos */
    var diasGuardar = 10.0         /* días que guarda el registro en el iPhone */
    var aPaginaSeg = 5.0           /* a la página le pasa un punto cada tantos segundos */
    var recargaSeg = 90.0          /* al abrir la app, recarga si pasó más que esto */
    var revisarHoras = 3.0         /* cada cuánto vuelve a leer este archivo */
    var distancia = 0.0            /* GPS: avisar solo si te moviste tantos metros (0 = cada lectura) */
    var envioNativo = true         /* la app manda ubicación, pasos y sueño a la PC (false: lo hace motor.js) */
    var envioMovSeg = 1.0          /* en movimiento manda a la PC cada tantos segundos */
    var envioQuietoSeg = 30.0      /* quieto manda cada tantos segundos */
    var envioPrecision = 40.0      /* a la PC solo van puntos con margen menor a esto (metros) */
    var motor = "https://paulalex8.github.io/mi-sueno-/salud/motor.js"   /* la lógica a distancia */
    var motorMin = 10.0            /* cada cuántos minutos revisa si hay motor.js nuevo */

    init() {}
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        let x = Control()
        pagina = (try? c.decode(String.self, forKey: .pagina)) ?? x.pagina
        gps = (try? c.decode(Bool.self, forKey: .gps)) ?? x.gps
        precision = (try? c.decode(String.self, forKey: .precision)) ?? x.precision
        movSeg = (try? c.decode(Double.self, forKey: .movSeg)) ?? x.movSeg
        quietoSeg = (try? c.decode(Double.self, forKey: .quietoSeg)) ?? x.quietoSeg
        quietoMetros = (try? c.decode(Double.self, forKey: .quietoMetros)) ?? x.quietoMetros
        precisionMax = (try? c.decode(Double.self, forKey: .precisionMax)) ?? x.precisionMax
        llamadaSeg = (try? c.decode(Double.self, forKey: .llamadaSeg)) ?? x.llamadaSeg
        diasGuardar = (try? c.decode(Double.self, forKey: .diasGuardar)) ?? x.diasGuardar
        aPaginaSeg = (try? c.decode(Double.self, forKey: .aPaginaSeg)) ?? x.aPaginaSeg
        recargaSeg = (try? c.decode(Double.self, forKey: .recargaSeg)) ?? x.recargaSeg
        revisarHoras = (try? c.decode(Double.self, forKey: .revisarHoras)) ?? x.revisarHoras
        distancia = (try? c.decode(Double.self, forKey: .distancia)) ?? x.distancia
        envioNativo = (try? c.decode(Bool.self, forKey: .envioNativo)) ?? x.envioNativo
        envioMovSeg = (try? c.decode(Double.self, forKey: .envioMovSeg)) ?? x.envioMovSeg
        envioQuietoSeg = (try? c.decode(Double.self, forKey: .envioQuietoSeg)) ?? x.envioQuietoSeg
        envioPrecision = (try? c.decode(Double.self, forKey: .envioPrecision)) ?? x.envioPrecision
        motor = (try? c.decode(String.self, forKey: .motor)) ?? x.motor
        motorMin = (try? c.decode(Double.self, forKey: .motorMin)) ?? x.motorMin
    }

    private static let clave = "control"
    private static var ultimaRevision = Date.distantPast
    static let url = URL(string: "https://paulalex8.github.io/mi-sueno-/salud/control.json")!

    /// Lo último que se bajó de control.json (o lo de fábrica)
    static var descargado: Control = {
        if let d = UserDefaults.standard.data(forKey: clave), let c = try? JSONDecoder().decode(Control.self, from: d) { return c.sano() }
        return Control()
    }()

    /// Lo vigente ahora: control.json más lo que haya cambiado motor.js al momento
    static var actual: Control = descargado
    private static var extra: [String: Any] = [:]

    static func ponerExtra(_ e: [String: Any]) {
        for (k, v) in e { extra[k] = (v is NSNull) ? nil : v }
        recalcular()
    }

    private static func recalcular() {
        guard !extra.isEmpty, let d = try? JSONEncoder().encode(descargado),
              var o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { actual = descargado; return }
        for (k, v) in extra { o[k] = v }
        if let d2 = try? JSONSerialization.data(withJSONObject: o), let n = try? JSONDecoder().decode(Control.self, from: d2) { actual = n.sano() }
        else { actual = descargado }
    }

    /// Valores dentro de rangos seguros, por si el archivo trae algo raro
    func sano() -> Control {
        var c = self
        if URL(string: c.pagina)?.scheme != "https" { c.pagina = Control().pagina }
        if !c.pagina.hasSuffix("/") { c.pagina += "/" }
        c.movSeg = min(max(c.movSeg, 0), 3600)
        c.quietoSeg = min(max(c.quietoSeg, 1), 3600)
        c.quietoMetros = min(max(c.quietoMetros, 1), 5000)
        c.precisionMax = min(max(c.precisionMax, 5), 5000)
        c.llamadaSeg = min(max(c.llamadaSeg, 30), 3600)
        c.diasGuardar = min(max(c.diasGuardar, 1), 60)
        c.aPaginaSeg = min(max(c.aPaginaSeg, 0), 600)
        c.recargaSeg = min(max(c.recargaSeg, 0), 86400)
        c.revisarHoras = min(max(c.revisarHoras, 0.25), 48)
        c.distancia = min(max(c.distancia, 0), 1000)
        c.envioMovSeg = min(max(c.envioMovSeg, 0.5), 3600)
        c.envioQuietoSeg = min(max(c.envioQuietoSeg, 1), 3600)
        c.envioPrecision = min(max(c.envioPrecision, 5), 5000)
        if URL(string: c.motor)?.scheme != "https" { c.motor = Control().motor }
        c.motorMin = min(max(c.motorMin, 1), 1440)
        return c
    }

    /* solo páginas de paulalex8.github.io: la app solo abre Mi salud (las demás se abren en Safari) */
    var base: URL { if let u = URL(string: pagina), u.host?.lowercased() == "paulalex8.github.io" { return u }; return URL(string: Control().pagina)! }
    var vacio: URL { base.appendingPathComponent("vacio.html") }

    /// Baja control.json (si toca) y avisa si cambió algo
    static func revisar(forzar: Bool = false, cambio: ((Control) -> Void)? = nil) {
        let ahora = Date()
        if !forzar && ahora.timeIntervalSince(ultimaRevision) < actual.revisarHoras * 3600 { return }
        ultimaRevision = ahora
        var p = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        p.queryItems = [URLQueryItem(name: "t", value: String(Int(ahora.timeIntervalSince1970)))]
        var r = URLRequest(url: p.url!, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: 20)
        r.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        URLSession.shared.dataTask(with: r) { datos, resp, _ in
            guard let datos = datos, (resp as? HTTPURLResponse)?.statusCode == 200,
                  let nuevo = try? JSONDecoder().decode(Control.self, from: datos) else { return }
            let n = nuevo.sano()
            DispatchQueue.main.async {
                guard n != descargado else { return }
                descargado = n
                UserDefaults.standard.set(try? JSONEncoder().encode(n), forKey: clave)
                recalcular()
                cambio?(actual)
            }
        }.resume()
    }
}
