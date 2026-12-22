import CryptoKit
import Foundation

/// Guarda la página más nueva y la cambia sola. Si una versión sale mala, regresa a la anterior.
final class Pagina {
    static let shared = Pagina()

    struct Ficha: Codable, Equatable {
        var version: Int
        var base: Int          // qué base necesita: si es mayor que la instalada, esa versión se ignora
        var sha256: String
        var archivo: String
    }

    private(set) var version = 0
    private(set) var html = Data()
    private let dir: URL
    private var deFabrica = 0
    private var revisando = false
    private var ultima = Date.distantPast

    private var malas: [Int] {
        get { UserDefaults.standard.array(forKey: "paginasMalas") as? [Int] ?? [] }
        set { UserDefaults.standard.set(Array(newValue.suffix(20)), forKey: "paginasMalas") }
    }

    private static var origen: URL {
        #if targetEnvironment(simulator)
        if let s = ProcessInfo.processInfo.environment["ESPACIO_WEB"], let u = URL(string: s) { return u }
        #endif
        return URL(string: "https://raw.githubusercontent.com/paulalex8/mi-sueno-/espacio-app/")!
    }

    private init() {
        dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("pagina", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        elegir()
    }

    /// La guardada más nueva que sirva; si no hay, la que viene dentro de la app
    private func elegir() {
        let b = Bundle.main
        if let u = b.url(forResource: "pagina", withExtension: "html"), let d = try? Data(contentsOf: u) { html = d }
        if let u = b.url(forResource: "pagina", withExtension: "json"), let d = try? Data(contentsOf: u), let f = try? JSONDecoder().decode(Ficha.self, from: d) { deFabrica = f.version }
        version = deFabrica
        for n in ["actual", "anterior"] {
            guard let (f, d) = leer(n), f.version > version, f.base <= Puente.base, !malas.contains(f.version) else { continue }
            version = f.version
            html = d
        }
    }

    private func leer(_ n: String) -> (Ficha, Data)? {
        guard let j = try? Data(contentsOf: dir.appendingPathComponent(n + ".json")), let f = try? JSONDecoder().decode(Ficha.self, from: j),
              let d = try? Data(contentsOf: dir.appendingPathComponent(n + ".html")), Self.sha(d) == f.sha256 else { return nil }
        return (f, d)
    }

    private static func sha(_ d: Data) -> String { SHA256.hash(data: d).map { String(format: "%02x", $0) }.joined() }

    /// La versión que se está viendo no arrancó: no se vuelve a usar
    func fallo() -> Bool {
        guard version != deFabrica else { return false }
        malas.append(version)
        elegir()
        return true
    }

    /// Busca una versión nueva. Avisa en el hilo principal: true si ya quedó lista para enseñarse.
    func revisar(cada seg: TimeInterval, _ listo: @escaping (Bool) -> Void) {
        guard !revisando, Date().timeIntervalSince(ultima) >= seg else { return }
        revisando = true
        ultima = Date()
        Task.detached { [self] in
            let ok = await bajar()
            await MainActor.run { self.revisando = false; if ok { self.elegir() }; listo(ok) }
        }
    }

    private func bajar() async -> Bool {
        let c = URLSessionConfiguration.ephemeral
        c.requestCachePolicy = .reloadIgnoringLocalCacheData
        c.timeoutIntervalForRequest = 15
        let s = URLSession(configuration: c)
        func traer(_ n: String) async -> Data? {
            guard let (d, r) = try? await s.data(from: Self.origen.appendingPathComponent(n)), (r as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            return d
        }
        guard let j = await traer("pagina.json"), let f = try? JSONDecoder().decode(Ficha.self, from: j),
              f.version > version, f.base <= Puente.base, !malas.contains(f.version), !f.archivo.contains("/"),
              let d = await traer(f.archivo), d.count < 4_000_000, Self.sha(d) == f.sha256 else { return false }
        let fm = FileManager.default
        if leer("actual") != nil {
            for x in [".html", ".json"] {
                try? fm.removeItem(at: dir.appendingPathComponent("anterior" + x))
                try? fm.moveItem(at: dir.appendingPathComponent("actual" + x), to: dir.appendingPathComponent("anterior" + x))
            }
        }
        guard (try? d.write(to: dir.appendingPathComponent("actual.html"), options: .atomic)) != nil,
              (try? j.write(to: dir.appendingPathComponent("actual.json"), options: .atomic)) != nil else { return false }
        return true
    }
}
