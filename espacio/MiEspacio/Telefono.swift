import Foundation
import IDevice
#if canImport(Security)
import Security
#endif

/// El iPhone hablando consigo mismo, como lo haría tu PC. WireGuard y `Eco` le dan la vuelta a la conexión y la llave prueba que tú lo emparejaste.
/// Contesta los mismos recados que la PC (pc.json, purgado.json, quitado.json, depurado.json), así la página no nota la diferencia.
/// Usa idevice, de Jackson Coxson (licencia MIT, en Licencias.txt). Nada de esto sale del iPhone.
final class Telefono: @unchecked Sendable {
    static let shared = Telefono()
    static let ip = "10.7.0.1", puerto: UInt16 = 49152, nombre = "Mi espacio"

    struct Falla: LocalizedError { let m: String; var codigo: Int32 = 0; var sub: Int32 = 0; var errorDescription: String? { m } }

    private let cola = DispatchQueue(label: "telefono", qos: .userInitiated)
    private var ad: OpaquePointer?, rsd: OpaquePointer?
    private var hechos: [String] = []
    /// Las que Fotos enseña ahora mismo ("DCIM/100APPLE/IMG_0001"): nunca se borra un archivo suyo
    var vivas: () -> Set<String> = { [] }
    var carpeta = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    #if targetEnvironment(simulator) || os(Linux)
    /// Para las pruebas: servicios de mentira en estos puertos {afc, apps, reinicio}
    var simulado: [String: UInt16]? = ProcessInfo.processInfo.environment["ESPACIO_TEL"].flatMap { $0.data(using: .utf8) }.flatMap { try? JSONDecoder().decode([String: UInt16].self, from: $0) }
    #endif

    init() { idevice_set_global_timeout(12) }

    // MARK: Llave

    private var _llave: Data?, leida = false
    private let c = NSLock()
    var llave: Data? {
        c.lock(); defer { c.unlock() }
        if !leida { leida = true; _llave = Llavero.lee() }
        return _llave
    }
    func pon(llave d: Data?) {
        c.lock(); _llave = d; leida = true; c.unlock()
        Llavero.guarda(d)
        cola.async { self.cierra() }
    }
    /// Tu PC puede dejar aquí una llave ya hecha: se pasa al llavero y el archivo se borra
    @discardableResult func importa() -> Bool {
        let u = carpeta.appendingPathComponent("llave.plist")
        guard let d = try? Data(contentsOf: u) else { return false }
        try? FileManager.default.removeItem(at: u)
        guard let h = try? Self.abre(d) else { return false }
        rp_pairing_file_free(h)
        pon(llave: d)
        return true
    }

    fileprivate static func abre(_ d: Data) throws -> OpaquePointer {
        var h: OpaquePointer?
        try d.withUnsafeBytes { b in try ve(rp_pairing_file_from_bytes(b.bindMemory(to: UInt8.self).baseAddress, UInt(d.count), &h)) }
        guard let h else { throw Falla(m: "llave") }
        return h
    }
    static func datos(_ h: OpaquePointer) throws -> Data {
        var p: UnsafeMutablePointer<UInt8>?, n: UInt = 0
        try ve(rp_pairing_file_to_bytes(h, &p, &n))
        guard let p else { throw Falla(m: "llave") }
        defer { idevice_data_free(p, n) }
        return Data(bytes: p, count: Int(n))
    }

    // MARK: Conexión

    /// La conexión de WireGuard prendida: su interfaz es 10.7.x.x
    static var vpn: Bool {
        var l: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&l) == 0 else { return false }
        defer { freeifaddrs(l) }
        var p = l
        while let x = p {
            p = x.pointee.ifa_next
            guard let a = x.pointee.ifa_addr, a.pointee.sa_family == sa_family_t(AF_INET) else { continue }
            let v = a.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { UInt32(bigEndian: $0.pointee.sin_addr.s_addr) }
            if v >> 16 == 0x0A07 { return true }
        }
        return false
    }

    func estado() -> [String: Any] {
        #if targetEnvironment(simulator) || os(Linux)
        if simulado != nil { return ["llave": true, "vpn": true, "puerta": true] }
        #endif
        return ["llave": llave != nil, "vpn": Self.vpn, "puerta": UserDefaults.standard.bool(forKey: "puerta")]
    }

    static func ve(_ e: UnsafeMutablePointer<IdeviceFfiError>?) throws {
        guard let e else { return }
        let f = Falla(m: e.pointee.message.map { String(cString: $0) } ?? "error", codigo: e.pointee.code, sub: e.pointee.sub_code)
        idevice_error_free(e)
        throw f
    }

    private static func direccion<T>(_ ip: String, _ puerto: UInt16, _ f: (UnsafePointer<sockaddr>, socklen_t) throws -> T) rethrows -> T {
        var a = sockaddr_in()
        a.sin_family = sa_family_t(AF_INET)
        a.sin_port = puerto.bigEndian
        a.sin_addr.s_addr = inet_addr(ip)
        return try withUnsafePointer(to: &a) { p in try p.withMemoryRebound(to: sockaddr.self, capacity: 1) { try f($0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
    }

    private func cierra() {
        if let r = rsd { rsd_handshake_free(r) }
        if let a = ad { adapter_free(a) }
        rsd = nil; ad = nil
    }
    /// Al salir de la app iOS corta la conexión: mejor soltarla y abrir otra al volver
    func suelta() { cola.async { self.cierra(); Eco.shared.apaga() } }

    private func tunel() throws -> (OpaquePointer, OpaquePointer) {
        if let a = ad, let r = rsd { return (a, r) }
        guard let d = llave else { throw Falla(m: "sin llave") }
        guard Self.vpn else { throw Falla(m: "sin vpn") }
        guard Eco.shared.prende() else { throw Falla(m: "puerto ocupado") }
        let saludos = Eco.shared.cuenta.saludos
        let h = try Self.abre(d)
        defer { rp_pairing_file_free(h) }
        var a: OpaquePointer?, r: OpaquePointer?
        do { try Self.direccion(Self.ip, Self.puerto) { p, n in try Self.nombre.withCString { try Self.ve(tunnel_create_rppairing(p, n, $0, h, nil, nil, &a, &r)) } } }
        catch { if Eco.shared.cuenta.saludos == saludos, Eco.shared.cuenta.vueltas == 0 { throw Falla(m: "wireguard") }; throw error }
        guard let a, let r else { throw Falla(m: "sin túnel") }
        ad = a; rsd = r
        if let nueva = try? Self.datos(h), nueva != d { c.lock(); _llave = nueva; c.unlock(); Llavero.guarda(nueva) }
        return (a, r)
    }

    #if targetEnvironment(simulator) || os(Linux)
    private func enchufe(_ n: String) throws -> OpaquePointer? {
        guard let s = simulado else { return nil }
        guard let p = s[n] else { throw Falla(m: "sin " + n) }
        var i: OpaquePointer?
        try Self.direccion("127.0.0.1", p) { x, k in try "prueba".withCString { try Self.ve(idevice_new_tcp_socket(x, k, $0, &i)) } }
        return i
    }
    #endif

    private func afc() throws -> Afc {
        var c: OpaquePointer?
        #if targetEnvironment(simulator) || os(Linux)
        if let i = try enchufe("afc") { try Self.ve(afc_client_new(i, &c)); return Afc(c!) }
        #endif
        let (a, r) = try tunel()
        try Self.ve(afc_client_connect_rsd(a, r, &c))
        return Afc(c!)
    }
    private func instalador<T>(_ f: (OpaquePointer) throws -> T) throws -> T {
        var c: OpaquePointer?
        #if targetEnvironment(simulator) || os(Linux)
        if let i = try enchufe("apps") { try Self.ve(installation_proxy_new(i, &c)); defer { installation_proxy_client_free(c) }; return try f(c!) }
        #endif
        let (a, r) = try tunel()
        try Self.ve(installation_proxy_connect_rsd(a, r, &c))
        defer { installation_proxy_client_free(c) }
        return try f(c!)
    }
    private func reinicia() throws {
        var c: OpaquePointer?
        #if targetEnvironment(simulator) || os(Linux)
        if let i = try enchufe("reinicio") { try Self.ve(diagnostics_relay_client_new(i, &c)); defer { diagnostics_relay_client_free(c) }; return try Self.ve(diagnostics_relay_client_restart(c)) }
        #endif
        let (a, r) = try tunel()
        try Self.ve(diagnostics_relay_client_connect_rsd(a, r, &c))
        defer { diagnostics_relay_client_free(c) }
        try Self.ve(diagnostics_relay_client_restart(c))
    }

    // MARK: Lo que pide la página

    /// h: mide, purga, quitar, depura. Contesta en cuanto lo toma; el avance va en los mismos archivos que usa la PC
    func toma(_ h: String, _ d: [String: Any]) -> Bool {
        guard ["mide", "purga", "quitar", "depura"].contains(h) else { return false }
        if h != "mide" {
            guard let id = d["id"] as? String, !id.isEmpty, !hechos.contains(id) else { return false }
            hechos.append(id)
        }
        cola.async {
            do { try self.conOtraVez { try self.haz(h, d) } } catch {
                let e = (error as? Falla)?.m ?? "\(error)", id = d["id"] as? String ?? ""
                switch h {
                case "purga": self.escribe("purgado.json", ["id": id, "ya": 0, "de": 0, "mal": 1, "fin": true, "e": e])
                case "quitar": self.escribe("quitado.json", ["id": id, "ok": false, "e": e])
                case "depura": self.escribe("depurado.json", ["id": id, "fin": true, "r": [String: String](), "e": e])
                default: self.escribe("solo.json", ["e": e, "t": Date().timeIntervalSince1970])
                }
            }
        }
        return true
    }

    /// Si la conexión guardada ya no sirve, abre una nueva y lo intenta una vez más. Los errores del propio iPhone (códigos de archivo) no se repiten
    private func conOtraVez(_ f: () throws -> Void) throws {
        let habia = ad != nil
        do { try f() } catch let e as Falla where habia && e.codigo != 106 { cierra(); try f() }
    }

    private func haz(_ h: String, _ d: [String: Any]) throws {
        switch h {
        case "mide": try mide()
        case "purga": try purga(d)
        case "quitar": try quitar(d)
        default: try depura(d)
        }
    }

    private func escribe(_ n: String, _ d: [String: Any]) {
        guard let j = try? JSONSerialization.data(withJSONObject: d) else { return }
        try? j.write(to: carpeta.appendingPathComponent(n), options: .atomic)
    }
    private func lee(_ n: String) -> [String: Any]? {
        (try? Data(contentsOf: carpeta.appendingPathComponent(n))).flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
    }

    // MARK: Medir

    static func protegida(_ b: String) -> Bool {
        let b = b.lowercased()
        return b.hasPrefix("com.paulalex8.") || b.hasPrefix("com.apple.") || b.contains("altstore") || b.contains("rileytestut") || b.contains("wireguard")
    }

    private func mide() throws {
        let l = try instalador { try Self.apps($0) }
        var apps: [[Any]] = [], ya: [String: Int] = [:]
        for x in l {
            let a = x["StaticDiskUsage"] as? Int ?? 0, d = x["DynamicDiskUsage"] as? Int ?? 0
            guard x["ApplicationType"] as? String == "User", a + d >= 500_000, let i = x["CFBundleIdentifier"] as? String else { continue }
            let n = Self.nombre(x); ya[n, default: 0] += 1
            apps.append([ya[n]! == 1 ? n : "\(n) \(ya[n]!)", a, d, Self.protegida(i) ? NSNull() : i])
        }
        apps.sort { ($0[1] as! Int) + ($0[2] as! Int) > ($1[1] as! Int) + ($1[2] as! Int) }
        let c = try afc(), arch = try Self.archivos(c)
        escribe("pc.json", ["v": 1, "t": (Date().timeIntervalSince1970 * 10).rounded() / 10, "sistema": 0, "dcim": arch.values.reduce(0, +), "dcimN": arch.count,
                            "cpl": Self.pesaCarpeta(c, "/PhotoData/CPL/storage/filecache"), "dep": 1, "solo": 1, "fotos": NSNull(), "apps": apps])
    }

    private static func nombre(_ x: [String: Any]) -> String {
        ((x["CFBundleDisplayName"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? x["CFBundleName"] as? String ?? "App").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func apps(_ c: OpaquePointer) throws -> [[String: Any]] {
        let o: [String: Any] = ["ApplicationType": "Any", "ReturnAttributes": ["CFBundleIdentifier", "CFBundleDisplayName", "CFBundleName", "ApplicationType", "StaticDiskUsage", "DynamicDiskUsage"]]
        let p = try aPlist(o)
        defer { plist_free(p) }
        var l: UnsafeMutablePointer<plist_t?>?, n = 0
        try ve(installation_proxy_browse(c, p, &l, &n))
        guard let l else { return [] }
        defer { idevice_plist_array_free(l, UInt(n)) }
        return (0..<n).compactMap { l[$0].flatMap { dePlist($0) as? [String: Any] } }
    }

    static func aPlist(_ o: Any) throws -> UnsafeMutableRawPointer {
        let d = try PropertyListSerialization.data(fromPropertyList: o, format: .xml, options: 0)
        var p: UnsafeMutableRawPointer?
        _ = d.withUnsafeBytes { plist_from_xml($0.bindMemory(to: CChar.self).baseAddress, UInt32(d.count), &p) }
        guard let p else { throw Falla(m: "plist") }
        return p
    }
    static func dePlist(_ p: UnsafeMutableRawPointer) -> Any? {
        var x: UnsafeMutablePointer<CChar>?, n: UInt32 = 0
        guard plist_to_xml(p, &x, &n) == PLIST_ERR_SUCCESS, let x else { return nil }
        defer { plist_mem_free(x) }
        return try? PropertyListSerialization.propertyList(from: Data(bytes: x, count: Int(n)), options: [], format: nil)
    }

    /// {"DCIM/100APPLE/IMG_0001.HEIC": bytes}
    private static func archivos(_ c: Afc) throws -> [String: Int] {
        var o: [String: Int] = [:]
        for d in try c.lista("/DCIM") {
            guard let l = try? c.lista("/DCIM/" + d) else { continue }
            for x in l { if let p = c.pesa("/DCIM/\(d)/\(x)"), !p.carpeta { o["DCIM/\(d)/\(x)"] = p.b } }
        }
        return o
    }
    private static func pesaCarpeta(_ c: Afc, _ r: String, tope: TimeInterval = 20) -> Int {
        var b = 0, nivel = [r]
        let fin = Date().addingTimeInterval(tope)
        while let x = nivel.popLast(), Date() < fin {
            for y in (try? c.lista(x)) ?? [] { if let p = c.pesa(x + "/" + y) { if p.carpeta { nivel.append(x + "/" + y) } else { b += p.b } } }
        }
        return b
    }

    // MARK: Borrar para siempre

    static let ext: Set<String> = ["heic", "heif", "jpg", "jpeg", "png", "gif", "webp", "tif", "tiff", "dng", "mov", "mp4", "m4v", "aae", "avif", "jxl"]
    static func buena(_ r: String) -> Bool {
        r.range(of: "^DCIM/[0-9]{3}[A-Z0-9_]{1,8}/[A-Za-z0-9_ ().-]{1,80}$", options: .regularExpression) != nil && !r.contains("..") && ext.contains((r as NSString).pathExtension.lowercased())
    }
    static func raiz(_ r: String) -> String { (r.contains(".") ? String(r[..<r.lastIndex(of: ".")!]) : r).uppercased() }
    private static func fresco(_ d: [String: Any], _ seg: Double) -> Bool { abs(Date().timeIntervalSince1970 - (d["t"] as? Double ?? Double(d["t"] as? Int ?? 0))) <= seg }

    /// Quita los archivos de lo que acabas de borrar en Mi espacio (ya está en Eliminado)
    private func purga(_ d: [String: Any]) throws {
        let id = d["id"] as? String ?? "", vive = vivas()
        let l = (d["rutas"] as? [String] ?? []).filter { Self.buena($0) && !vive.contains(Self.raiz($0)) }
        guard Self.fresco(d, 180), !l.isEmpty else { return escribe("purgado.json", ["id": id, "ya": 0, "de": 0, "mal": 1, "fin": true, "e": "caduco"]) }
        let c = try afc()
        let (ya, _, mal) = try quita(c, l) { ya, mal in self.escribe("purgado.json", ["id": id, "ya": ya + mal, "de": l.count, "mal": mal, "fin": false]) }
        escribe("purgado.json", ["id": id, "ya": ya, "de": l.count, "mal": mal, "fin": true])
    }

    private func quita(_ c: Afc, _ l: [String], _ avisa: (Int, Int) -> Void) throws -> (ya: Int, eran: Int, mal: Int) {
        var ya = 0, eran = 0, mal = 0, u = Date.distantPast
        for r in l {
            switch try c.borra("/" + r) {
            case true?: ya += 1; eran += 1
            case nil: ya += 1      // ya no estaba
            case false?: mal += 1
            }
            if Date().timeIntervalSince(u) > 0.5 { u = Date(); avisa(ya, mal) }
        }
        return (ya, eran, mal)
    }

    /// Archivos de lo que está en Eliminado AHORA, según la lista del propio iPhone. Si algo no cuadra, no se borra nada
    private func eliminadas(_ c: Afc) throws -> [String] {
        let arch = try Self.archivos(c), R = "/PhotoData/Photos.sqlite"
        var ult = "Fotos no deja de cambiar"
        for v in 0..<6 {
            if v > 0 { Thread.sleep(forTimeInterval: 1.5) }
            guard let antes = c.pesa(R), !antes.carpeta, antes.b > 0 else { throw Falla(m: "no veo la lista de Fotos") }
            let wal = c.pesa(R + "-wal")?.b ?? 0, marca = wal > 32 ? try? c.trozo(R + "-wal", 32) : nil
            let filas: [(String, Int)]
            do {
                let f = try Lector(self.afc(), R, antes.b, wal > 32 ? try self.afc() : nil, wal)
                filas = try f.filas()
            } catch let e as Falla where e.codigo == 0 || e.codigo == 106 { ult = e.m; continue }
            guard let des = c.pesa(R), des.b == antes.b, des.cuando == antes.cuando, wal <= 32 || (try? c.trozo(R + "-wal", 32)) == marca else { continue }
            var tira = Set<String>(), vive = vivas()
            for (n, t) in filas { if t == 1 { tira.insert(n) } else { vive.insert(n) } }
            tira.subtract(vive)
            guard !vive.isEmpty else { throw Falla(m: "la lista no trae fotos vivas") }
            let hay = Set(arch.keys.map(Self.raiz)), mias = vive.filter { $0.hasPrefix("DCIM/") }, si = mias.filter { hay.contains($0) }.count
            guard mias.isEmpty || Double(si) >= Double(mias.count) * 0.9 else { throw Falla(m: "la lista no cuadra con los archivos") }
            return arch.keys.filter { Self.buena($0) && tira.contains(Self.raiz($0)) }.sorted { arch[$0]! > arch[$1]! }
        }
        throw Falla(m: ult)
    }

    // MARK: Quitar una app

    private func quitar(_ d: [String: Any]) throws {
        let id = d["id"] as? String ?? "", b = d["bid"] as? String ?? "", n = d["n"] as? String ?? ""
        func di(_ e: String) { escribe("quitado.json", ["id": id, "ok": e.isEmpty, "e": e]) }
        guard Self.fresco(d, 330) else { return di("caduco") }
        guard !b.isEmpty, !Self.protegida(b) else { return di("protegida") }
        let e: String = try instalador { c in
            guard let x = try Self.apps(c).first(where: { $0["CFBundleIdentifier"] as? String == b }) else { return "ya no esta" }
            let m = Self.nombre(x)
            guard x["ApplicationType"] as? String == "User", !m.isEmpty, n.hasPrefix(m) else { return "no coincide" }
            return ""
        }
        guard e.isEmpty else { return di(e) }
        try instalador { c in try b.withCString { try Self.ve(installation_proxy_uninstall(c, $0, nil)) } }
        di("")
    }

    // MARK: Depurar

    static func libre() -> Int {
        var s = statvfs()
        guard statvfs(NSHomeDirectory(), &s) == 0 else { return 0 }
        return Int(s.f_bavail) * Int(s.f_frsize)
    }
    /// Cuándo prendió el iPhone: así se sabe si ya se reinició
    static func prendio() -> Int { Int(Date().timeIntervalSince1970 - ProcessInfo.processInfo.systemUptime) }

    private func depura(_ d: [String: Any]) throws {
        let id = d["id"] as? String ?? "", pasos = ["eliminados", "reinicio"].filter { (d["pasos"] as? [String] ?? []).contains($0) }
        var r: [String: String] = [:]
        guard Self.fresco(d, 180), !pasos.isEmpty else { return escribe("depurado.json", ["id": id, "fin": true, "r": r, "e": "caduco"]) }
        let antes = Self.libre()
        func di(_ paso: String) { escribe("depurado.json", ["id": id, "paso": paso, "r": r, "antes": antes, "solo": 1]) }
        di("empieza")
        let c = try afc()      // si no hay conexión, que se sepa antes de mover nada
        if pasos.contains("eliminados") {
            di("eliminados")
            do {
                let l = try eliminadas(c)
                if l.isEmpty { r["eliminados"] = "ya" } else {
                    let q = try quita(c, l) { _, _ in }
                    r["eliminados"] = q.mal > q.ya ? "no: iOS no dejó" : "listo"
                }
            } catch let e as Falla { r["eliminados"] = "no: " + e.m }
            di("eliminados")
        }
        let rein = pasos.contains("reinicio")
        var x = Self.libre()
        if r["eliminados"] == "listo" { for _ in 0..<6 { Thread.sleep(forTimeInterval: 1.5); let y = Self.libre(); if abs(y - x) < 20_000_000 { x = y; break }; x = y } }      // iOS lo suelta poco a poco
        if rein { escribe("pos.json", ["id": id, "r": r, "antes": antes, "prendio": Self.prendio()]) }
        escribe("depurado.json", ["id": id, "fin": true, "reinicia": rein, "r": r, "antes": antes, "despues": x, "e": "", "solo": 1])
        guard rein else { return }
        Thread.sleep(forTimeInterval: 2.5)      // que alcances a leerlo
        do { try reinicia() } catch {
            // al apagarse corta la conexión, y eso no es una falla: solo si a los 12 segundos sigo vivo, no se reinició
            Thread.sleep(forTimeInterval: 12)
            try? FileManager.default.removeItem(at: carpeta.appendingPathComponent("pos.json"))
            r["reinicio"] = "no: reinícialo tú"
            escribe("depurado.json", ["id": id, "fin": true, "r": r, "antes": antes, "despues": x, "e": "", "solo": 1])
        }
    }

    /// Al abrir la app después de reiniciar: cuánto quedó de verdad
    func trasReinicio() {
        cola.async {
            guard let p = self.lee("pos.json"), let id = p["id"] as? String else { return }
            guard abs(Self.prendio() - (p["prendio"] as? Int ?? 0)) > 20 else { return }
            try? FileManager.default.removeItem(at: self.carpeta.appendingPathComponent("pos.json"))
            var r = p["r"] as? [String: String] ?? [:]
            r["reinicio"] = "listo"
            self.escribe("depurado.json", ["id": id, "fin": true, "r": r, "antes": p["antes"] ?? 0, "despues": Self.libre(), "e": "", "solo": 1])
        }
    }
}

/// Los archivos que iOS le deja ver a una computadora
final class Afc {
    let c: OpaquePointer
    init(_ c: OpaquePointer) { self.c = c }
    deinit { afc_client_free(c) }

    func lista(_ r: String) throws -> [String] {
        var l: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?, n = 0
        try r.withCString { try Telefono.ve(afc_list_directory(c, $0, &l, &n)) }
        guard let l else { return [] }
        defer { free(l) }
        var o: [String] = []
        for i in 0..<n { if let p = l[i] { let s = String(cString: p); idevice_string_free(p); if s != ".", s != ".." { o.append(s) } } }
        return o
    }
    func pesa(_ r: String) -> (b: Int, carpeta: Bool, cuando: Int64)? {
        var i = AfcFileInfo()
        guard (try? r.withCString { try Telefono.ve(afc_get_file_info(c, $0, &i)) }) != nil else { return nil }
        defer { afc_file_info_free(&i) }
        return (Int(i.size), i.st_ifmt.map { String(cString: $0) } == "S_IFDIR", i.modified)
    }
    /// true: se quitó. nil: ya no estaba. false: iOS no dejó
    func borra(_ r: String) throws -> Bool? {
        do { try r.withCString { try Telefono.ve(afc_remove_path(c, $0)) }; return true } catch let e as Telefono.Falla where e.codigo == 106 { return e.sub == 8 ? nil : false }
    }
    func trozo(_ r: String, _ n: Int) throws -> Data {
        let f = try Archivo(self, r)
        return try f.lee(0, n)
    }
}

final class Archivo {
    private let a: Afc
    private var h: OpaquePointer?
    private var va: Int64 = 0
    init(_ a: Afc, _ r: String) throws { self.a = a; try r.withCString { try Telefono.ve(afc_file_open(a.c, $0, AfcRdOnly, &h)) } }
    deinit { if let e = afc_file_close(h) { idevice_error_free(e) } }
    func lee(_ donde: Int64, _ n: Int) throws -> Data {
        if donde != va { var x: Int64 = 0; try Telefono.ve(afc_file_seek(h, donde, 0, &x)); va = donde }
        var p: UnsafeMutablePointer<UInt8>?, k = 0
        try Telefono.ve(afc_file_read(h, &p, UInt(n), &k))
        guard let p else { return Data() }
        defer { afc_file_read_data_free(p, k) }
        va += Int64(k)
        return Data(bytes: p, count: k)
    }
}

/// La lista de Fotos, leída por pedazos. Ni una foto se abre: solo dónde está cada archivo y si está en Eliminado
final class Lector {
    private var f: [Archivo?] = [nil, nil]
    private let tam: Int, wal: Int
    init(_ a: Afc, _ r: String, _ tam: Int, _ b: Afc?, _ wal: Int) throws { self.tam = tam; self.wal = b == nil ? 0 : wal; f[0] = try Archivo(a, r); if let b { f[1] = try Archivo(b, r + "-wal") } }

    func filas() throws -> [(String, Int)] {
        var db: OpaquePointer?
        let yo = Unmanaged.passUnretained(self).toOpaque()
        let r = indice_abre(&db, { ctx, cual, donde, a, n in
            guard let ctx, let a, let f = Unmanaged<Lector>.fromOpaque(ctx).takeUnretainedValue().f[Int(cual)], let d = try? f.lee(donde, Int(n)), !d.isEmpty else { return -1 }
            d.copyBytes(to: a, count: d.count)
            return Int32(d.count)
        }, yo, Int64(tam), Int64(wal))
        defer { sqlite3_close(db) }
        func mal(_ r: Int32) -> Telefono.Falla { Telefono.Falla(m: "no pude leer la lista de Fotos (\(r))") }
        guard r == SQLITE_OK else { throw mal(r) }
        var s: OpaquePointer?
        guard sqlite3_prepare_v2(db, "select ZDIRECTORY, ZFILENAME, ZTRASHEDSTATE from ZASSET not indexed", -1, &s, nil) == SQLITE_OK else { throw mal(sqlite3_errcode(db)) }
        defer { sqlite3_finalize(s) }
        var o: [(String, Int)] = []
        while true {
            let p = sqlite3_step(s)
            if p == SQLITE_DONE { return o }
            guard p == SQLITE_ROW else { throw mal(p) }
            func t(_ i: Int32) -> String { sqlite3_column_text(s, i).map { String(cString: $0) } ?? "" }
            // sin dato de si está tirada, cuenta como viva
            o.append((Telefono.raiz(t(0) + "/" + t(1)), sqlite3_column_type(s, 2) == SQLITE_NULL ? 0 : Int(sqlite3_column_int(s, 2))))
        }
    }
}

/// La llave vive en el llavero de este iPhone: no se copia a otros ni entra en respaldos
enum Llavero {
    #if canImport(Security)
    private static func q(_ n: String) -> [String: Any] { [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "miespacio.telefono", kSecAttrAccount as String: n] }
    static func lee(_ n: String = "llave") -> Data? {
        var r: CFTypeRef?
        return SecItemCopyMatching(q(n).merging([kSecReturnData as String: true]) { $1 } as CFDictionary, &r) == errSecSuccess ? r as? Data : nil
    }
    static func guarda(_ d: Data?, _ n: String = "llave") {
        SecItemDelete(q(n) as CFDictionary)
        if let d { SecItemAdd(q(n).merging([kSecValueData as String: d, kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]) { $1 } as CFDictionary, nil) }
    }
    #else
    nonisolated(unsafe) static var d: [String: Data] = [:]
    static func lee(_ n: String = "llave") -> Data? { d[n] }
    static func guarda(_ x: Data?, _ n: String = "llave") { d[n] = x }
    #endif
}
