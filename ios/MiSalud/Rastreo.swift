import Foundation
import UIKit
import CoreLocation
import CoreMotion
import CallKit

/// Lo que mide Mi salud aunque la pantalla esté bloqueada:
/// GPS (cada segundo en movimiento), si caminas o vas en auto, pasos, bloqueo/desbloqueo y llamadas.
/// Todo se guarda en registro.txt y se le pasa a la página al abrir la app.
final class Rastreo: NSObject, CLLocationManagerDelegate, CXCallObserverDelegate {
    static let shared = Rastreo()

    private let gps = CLLocationManager()
    private let actividad = CMMotionActivityManager()
    private let podometro = CMPedometer()
    private let podometroVivo = CMPedometer()
    private var vivoDesde: Date?
    private let llamadas = CXCallObserver()
    private let cola = DispatchQueue(label: "misalud.registro")
    private var reloj: Timer?
    private var ultimoPunto: CLLocation?
    private let filtro = FiltroGPS()
    private var enLlamada = false
    private var quieto = false
    private var ultLlamada = Date.distantPast

    /// Se llama con cada lectura del GPS (para mandarla en vivo a la página)
    var alMoverse: ((CLLocation) -> Void)?
    /// Se llama con los pasos de hoy (desde la medianoche) cada que el podómetro cuenta más
    var alContar: ((Int, Double, Int, Date) -> Void)?

    /// Pasos de hoy en vivo: el podómetro avisa cada pocos segundos mientras caminas
    func pasosEnVivo() {
        guard CMPedometer.isStepCountingAvailable() else { return }
        let hoy = Calendar.current.startOfDay(for: Date())
        if vivoDesde == hoy { return }
        if vivoDesde != nil { podometroVivo.stopUpdates() }
        vivoDesde = hoy
        podometroVivo.startUpdates(from: hoy) { [weak self] d, _ in
            guard let d = d else { return }
            let n = d.numberOfSteps.intValue, m = d.distance?.doubleValue ?? 0, su = d.floorsAscended?.intValue ?? 0, t = d.endDate
            DispatchQueue.main.async {
                guard let self = self else { return }
                if Calendar.current.startOfDay(for: Date()) != hoy { self.pasosEnVivo(); self.pasosAhora(); return }
                Motor.shared.pasos(n, m, su, t)
                self.alContar?(n, m, su, t)
            }
        }
    }

    /// Pasos de hoy hasta este momento (para dárselos a la página en cuanto abre)
    func pasosAhora() {
        guard CMPedometer.isStepCountingAvailable() else { return }
        let hoy = Calendar.current.startOfDay(for: Date()), ahora = Date()
        podometroVivo.queryPedometerData(from: hoy, to: ahora) { [weak self] d, _ in
            guard let d = d else { return }
            let n = d.numberOfSteps.intValue, m = d.distance?.doubleValue ?? 0, su = d.floorsAscended?.intValue ?? 0
            DispatchQueue.main.async { self?.alContar?(n, m, su, ahora) }
        }
    }

    static let iso: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        f.timeZone = TimeZone.current
        return f
    }()

    private var archivo: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("registro.txt")
    }

    func iniciar() {
        guard reloj == nil else { return }
        gps.delegate = self
        ajustarPrecision()
        gps.distanceFilter = kCLDistanceFilterNone
        gps.activityType = .otherNavigation
        gps.pausesLocationUpdatesAutomatically = false
        gps.showsBackgroundLocationIndicator = false
        llamadas.setDelegate(self, queue: nil)

        let nc = NotificationCenter.default
        nc.addObserver(self, selector: #selector(seDesbloqueo), name: UIApplication.protectedDataDidBecomeAvailableNotification, object: nil)
        /* pantalla bloqueada: aviso inmediato del sistema */
        let centro = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterAddObserver(centro, Unmanaged.passUnretained(self).toOpaque(), { _, observador, _, _, _ in
            guard let observador = observador else { return }
            let yo = Unmanaged<Rastreo>.fromOpaque(observador).takeUnretainedValue()
            DispatchQueue.main.async { yo.seBloqueo() }
        }, "com.apple.springboard.lockcomplete" as CFString, nil, .deliverImmediately)

        if CMMotionActivityManager.isActivityAvailable() {
            actividad.startActivityUpdates(to: .main) { [weak self] a in
                guard let self = self, let a = a, a.confidence != .low else { return }
                self.quieto = a.stationary && !a.walking && !a.running && !a.automotive && !a.cycling
                /* el modo del GPS según lo que haces: en auto se pega a las calles (como Waze); caminando, modo peatón */
                let modo: CLActivityType = a.automotive ? .automotiveNavigation : (a.walking || a.running || a.cycling) ? .fitness : .otherNavigation
                if self.gps.activityType != modo { self.gps.activityType = modo }
                Motor.shared.evento("actividad", a.automotive ? "auto" : a.cycling ? "bici" : a.running ? "corre" : a.walking ? "camina" : a.stationary ? "quieto" : "?")
            }
        }
        permisos()
        pasosEnVivo()
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.latido() }
        RunLoop.main.add(t, forMode: .common)
        reloj = t
    }

    /// Lo que diga control.json (se puede cambiar desde GitHub sin reinstalar)
    private func ajustarPrecision() {
        switch Control.actual.precision {
        case "mejor": gps.desiredAccuracy = kCLLocationAccuracyBest
        case "10m": gps.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        case "100m": gps.desiredAccuracy = kCLLocationAccuracyHundredMeters
        default: gps.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        }
        gps.distanceFilter = Control.actual.distancia > 0 ? Control.actual.distancia : kCLDistanceFilterNone
    }

    func aplicarControl() {
        ajustarPrecision()
        if Control.actual.gps { permisos() } else { gps.stopUpdatingLocation() }
    }

    func permisos() {
        /* si en Ajustes está apagada la "Ubicación exacta", la pide (sin ella el GPS tiene cientos de metros de error) */
        if gps.authorizationStatus == .authorizedAlways || gps.authorizationStatus == .authorizedWhenInUse,
           gps.accuracyAuthorization == .reducedAccuracy {
            gps.requestTemporaryFullAccuracyAuthorization(withPurposeKey: "MiSalud")
        }
        switch gps.authorizationStatus {
        case .notDetermined: gps.requestWhenInUseAuthorization()
        case .authorizedWhenInUse: gps.requestAlwaysAuthorization(); arrancar()
        case .authorizedAlways: arrancar()
        default: break
        }
    }

    private func arrancar() {
        guard Control.actual.gps else { return }
        gps.allowsBackgroundLocationUpdates = true
        gps.startUpdatingLocation()
        /* si iOS llega a cerrar la app, esto la vuelve a despertar al moverte */
        gps.startMonitoringSignificantLocationChanges()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) { permisos() }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let c = Control.actual
        Control.revisar { [weak self] _ in self?.aplicarControl() }
        for crudo in locations where crudo.horizontalAccuracy > 0 && crudo.horizontalAccuracy <= c.precisionMax {
            /* cada lectura pasa por el filtro: sin temblor y sin saltos imposibles */
            guard let l = filtro.filtrar(crudo) else { continue }
            alMoverse?(l)
            Envio.shared.punto(l)
            Motor.shared.ubicacion(l)
            /* en movimiento se guarda cada movSeg; quieto, cada quietoSeg o si te moviste más que el margen de error */
            if let u = ultimoPunto {
                let dt = l.timestamp.timeIntervalSince(u.timestamp), dd = l.distance(from: u)
                if quieto ? (dt < c.quietoSeg && dd < max(c.quietoMetros, l.horizontalAccuracy)) : (dt < c.movSeg) { continue }
            }
            ultimoPunto = l
            let v = l.speed >= 0 ? String(format: "%.1f", l.speed) : ""
            escribir("U|" + Rastreo.iso.string(from: l.timestamp)
                     + String(format: ";%.7f;%.7f;;%.0f;", l.coordinate.latitude, l.coordinate.longitude, l.horizontalAccuracy) + v)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}

    /// Cada segundo: durante una llamada deja constancia cada 4 min (para que no cuente como sueño)
    private func latido() {
        Envio.shared.latido()
        Motor.shared.latido()
        guard enLlamada else { return }
        let ahora = Date()
        if ahora.timeIntervalSince(ultLlamada) >= Control.actual.llamadaSeg { ultLlamada = ahora; escribir("S|" + Rastreo.iso.string(from: ahora) + " Llamada") }
    }

    func callObserver(_ callObserver: CXCallObserver, callChanged call: CXCall) {
        let activa = callObserver.calls.contains { !$0.hasEnded }
        guard activa != enLlamada else { return }
        enLlamada = activa
        ultLlamada = Date()
        escribir("S|" + Rastreo.iso.string(from: Date()) + (activa ? " Llamada" : " Fin de llamada"))
    }

    @objc func seDesbloqueo() { escribir("S|" + Rastreo.iso.string(from: Date()) + " Desbloqueo") }
    @objc func seBloqueo() { escribir("S|" + Rastreo.iso.string(from: Date()) + " Bloqueo") }

    func escribir(_ linea: String, avisarMotor: Bool = true) {
        /* desbloqueos, bloqueos y llamadas (tu sueño) también van en vivo a la PC */
        if linea.hasPrefix("S|") {
            Envio.shared.evento(String(linea.dropFirst(2)))
            if avisarMotor { Motor.shared.evento("sueno", String(linea.dropFirst(2))) }
        }
        let url = archivo
        cola.async {
            guard let datos = (linea + "\n").data(using: .utf8) else { return }
            if let h = try? FileHandle(forWritingTo: url) {
                h.seekToEndOfFile(); h.write(datos); try? h.close()
            } else {
                try? datos.write(to: url, options: .atomic)
            }
        }
    }

    /// Lo nuevo desde `desde`, en el mismo formato que mandan los atajos:
    /// ##sueno (desbloqueos, bloqueos, llamadas) y ##sol (ubicaciones, pasos, actividad)
    func exportar(desde: Date, listo: @escaping (String) -> Void) {
        let url = archivo, ahora = Date()
        cola.async {
            var sueno: [String] = [], sol: [String] = [], guardar: [String] = []
            let txt = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
            let lineas = txt.split(separator: "\n")
            let limite = ahora.addingTimeInterval(-Control.actual.diasGuardar * 86400)
            let cadaU = Control.actual.aPaginaSeg
            var ultU = Date.distantPast
            for l in lineas {
                let s = String(l), partes = s.split(separator: "|", maxSplits: 1).map(String.init)
                guard partes.count == 2, let f = Rastreo.iso.date(from: String(partes[1].prefix(25))) else { continue }
                if f < limite { continue }
                guardar.append(s)
                if f < desde { continue }
                if partes[0] == "S" { sueno.append(partes[1]) }
                else if partes[0] == "U", f.timeIntervalSince(ultU) >= cadaU { sol.append(partes[1]); ultU = f } /* a la página, uno cada aPaginaSeg */
            }
            if guardar.count < lineas.count { try? (guardar.joined(separator: "\n") + "\n").write(to: url, atomically: true, encoding: .utf8) }
            DispatchQueue.main.async {
                self.pasosYActividad(desde: desde, hasta: ahora) { extra in
                    listo("##sueno\n" + sueno.joined(separator: "\n") + "\n##sol\n" + (sol + extra).joined(separator: "\n"))
                }
            }
        }
    }

    func pasosYActividad(desde: Date, hasta: Date, listo: @escaping ([String]) -> Void) {
        var lineas: [String] = []
        let candado = NSLock(), grupo = DispatchGroup()
        let inicio = max(desde, hasta.addingTimeInterval(-7 * 86400 + 60))
        let bloque: TimeInterval = 600
        if CMPedometer.isStepCountingAvailable() {
            var t = Date(timeIntervalSince1970: floor(inicio.timeIntervalSince1970 / bloque) * bloque)
            while t < hasta {
                let a = t, b = min(t.addingTimeInterval(bloque), hasta)
                grupo.enter()
                podometro.queryPedometerData(from: a, to: b) { d, _ in
                    if let n = d?.numberOfSteps.intValue, n > 0 {
                        /* distancia del podómetro (calibrada con tu forma de caminar) y pisos que subiste y bajaste */
                        let m = d?.distance?.doubleValue ?? 0, su = d?.floorsAscended?.intValue ?? 0, ba = d?.floorsDescended?.intValue ?? 0
                        let linea = "pasos;\(Rastreo.iso.string(from: a));\(Rastreo.iso.string(from: b));\(n);" + String(format: "%.1f", m) + ";\(su);\(ba)"
                        candado.lock(); lineas.append(linea); candado.unlock()
                    }
                    grupo.leave()
                }
                t = b
            }
        }
        if CMMotionActivityManager.isActivityAvailable() {
            grupo.enter()
            actividad.queryActivityStarting(from: inicio, to: hasta, to: .main) { lista, _ in
                let L = lista ?? []
                for (i, a) in L.enumerated() where a.confidence != .low {
                    let tipo: String? = a.automotive ? "auto" : a.cycling ? "bici" : a.running ? "corre" : a.walking ? "camina" : nil
                    guard let tipo = tipo else { continue }
                    let fin = i + 1 < L.count ? L[i + 1].startDate : hasta
                    if fin.timeIntervalSince(a.startDate) < 20 { continue }
                    candado.lock(); lineas.append("actividad;\(Rastreo.iso.string(from: a.startDate));\(Rastreo.iso.string(from: fin));\(tipo)"); candado.unlock()
                }
                grupo.leave()
            }
        }
        grupo.notify(queue: .main) { listo(lineas) }
    }
}
