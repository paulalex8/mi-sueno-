import Photos
import SwiftUI

struct Disco {
    var total: Int64 = 0
    var libre: Int64 = 0
    var usado: Double { total > 0 ? Double(total - libre) / Double(total) : 0 }

    static func leer() -> Disco {
        let u = URL(fileURLWithPath: NSHomeDirectory())
        guard let v = try? u.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey]) else { return Disco() }
        var l = v.volumeAvailableCapacityForImportantUsage ?? 0
        if l == 0 { l = Int64(v.volumeAvailableCapacity ?? 0) }
        return Disco(total: Int64(v.volumeTotalCapacity ?? 0), libre: l)
    }
}

func tamano(_ b: Int64) -> String {
    let gb = Double(b) / 1_000_000_000
    if gb >= 100 { return String(format: "%.0f GB", gb) }
    if gb >= 1 { return String(format: "%.1f GB", gb) }
    let mb = Double(b) / 1_000_000
    return mb >= 10 ? String(format: "%.0f MB", mb) : mb >= 0.1 ? String(format: "%.1f MB", mb) : "\(max(0, b) / 1000) KB"
}

@MainActor
final class Modelo: NSObject, ObservableObject, PHPhotoLibraryChangeObserver {
    enum Fase: Equatable { case quieto, leyendo(Int, Int), comparando, listo }

    @Published var permiso = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    @Published var fase = Fase.quieto
    @Published var grupos: [Clase: [Grupo]] = [:]
    @Published var marcadas: [Clase: Set<String>] = [:]
    @Published var disco = Disco.leer()
    @Published var liberado: Int64?
    @Published var error: String?
    private(set) var fotos: [String: Foto] = [:]

    private let buscador = Buscador()
    private var cambio = false
    private var observa = false
    var trabajando: Bool { if case .leyendo = fase { return true }; return fase == .comparando }

    func pedirPermiso() async {
        permiso = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        await buscar()
    }

    func volver() async {
        permiso = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        disco = .leer()
        if fase == .quieto || cambio { await buscar() }
    }

    func buscar() async {
        guard permiso == .authorized || permiso == .limited, !trabajando else { return }
        if !observa { PHPhotoLibrary.shared().register(self); observa = true }
        cambio = false
        fase = .leyendo(0, 0)
        UIApplication.shared.isIdleTimerDisabled = true
        let tarea = UIApplication.shared.beginBackgroundTask()
        let b = buscador
        let r: Hallazgos = await withCheckedContinuation { c in
            DispatchQueue.global(qos: .userInitiated).async {
                let h = b.buscar { p in
                    DispatchQueue.main.async {
                        switch p {
                        case let .leyendo(a, t):
                            if case let .leyendo(antes, _) = self.fase, a >= antes { self.fase = .leyendo(a, t) }
                        case .comparando: self.fase = .comparando
                        }
                    }
                }
                c.resume(returning: h)
            }
        }
        // Las repetidas salen ya marcadas; en lo demás decides tú. Lo que ya habías elegido se respeta.
        let antes = Set((grupos[.repetidas] ?? []).flatMap(\.ids))
        var m: [Clase: Set<String>] = [:]
        for c in Clase.allCases {
            let ids = Set((r.grupos[c] ?? []).flatMap(\.ids))
            m[c] = (marcadas[c] ?? []).intersection(ids)
        }
        for g in r.grupos[.repetidas] ?? [] {
            for id in g.ids where id != g.mejor && !antes.contains(id) && r.fotos[id]?.asset.isFavorite == false { m[.repetidas]?.insert(id) }
        }
        fotos = r.fotos
        withAnimation(.spring(response: 0.6)) { grupos = r.grupos; marcadas = m; fase = .listo }
        disco = .leer()
        UIApplication.shared.isIdleTimerDisabled = false
        UIApplication.shared.endBackgroundTask(tarea)
        volcar()
    }

    // MARK: Cuentas

    func peso(_ ids: some Sequence<String>) -> Int64 { ids.reduce(0) { $0 + (fotos[$1]?.bytes ?? 0) } }

    /// Lo que se iría de un montón: en los grupos, todas menos la mejor
    func sobrantes(_ c: Clase) -> [String] { (grupos[c] ?? []).flatMap { g in g.ids.filter { $0 != g.mejor } } }
    var recuperable: Int64 { peso(Clase.allCases.reduce(into: Set<String>()) { $0.formUnion(sobrantes($1)) }) }
    func elegidas(_ c: Clase) -> Set<String> { marcadas[c] ?? [] }

    // MARK: Elegir y borrar

    func alternar(_ id: String, _ c: Clase) {
        if marcadas[c, default: []].remove(id) == nil { marcadas[c, default: []].insert(id) }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    func elegir(_ c: Clase, _ ids: [String]) {
        let s = Set(ids)
        marcadas[c] = marcadas[c] == s ? [] : s
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func borrar(_ ids: Set<String>) async {
        let assets = ids.compactMap { fotos[$0]?.asset }
        guard !assets.isEmpty else { return }
        let b = peso(ids)
        do {
            // iOS siempre pregunta antes de borrar, y las deja 30 días en "Eliminado"
            try await PHPhotoLibrary.shared().performChanges { PHAssetChangeRequest.deleteAssets(assets as NSArray) }
            withAnimation(.spring(response: 0.5)) { quitar(ids) }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            liberado = b
            disco = .leer()
            volcar()
        } catch {
            if (error as NSError).code != PHPhotosError.Code.userCancelled.rawValue { self.error = error.localizedDescription }
        }
    }

    private func quitar(_ ids: Set<String>) {
        for c in Clase.allCases {
            var gs = (grupos[c] ?? []).map { g in
                let q = g.ids.filter { !ids.contains($0) }
                return Grupo(ids: q, mejor: g.mejor.flatMap { q.contains($0) ? $0 : q.first })
            }
            gs.removeAll { $0.ids.count < (c.porGrupos ? 2 : 1) }
            grupos[c] = gs
            marcadas[c] = marcadas[c, default: []].intersection(gs.flatMap(\.ids))
        }
        for i in ids { fotos[i] = nil }
    }

    nonisolated func photoLibraryDidChange(_ changeInstance: PHChange) {
        Task { @MainActor in self.cambio = true }
    }

    /// Solo en el simulador de pruebas: deja el resultado en un archivo para revisarlo
    private func volcar() {
        #if targetEnvironment(simulator)
        guard let ruta = ProcessInfo.processInfo.environment["ESPACIO_VOLCAR"] else { return }
        var s: [String: Any] = ["total": fotos.count]
        func n(_ i: String) -> String {
            guard let a = fotos[i]?.asset else { return i }
            return "\(PHAssetResource.assetResources(for: a).first?.originalFilename ?? "?") \(a.pixelWidth)x\(a.pixelHeight) \(fotos[i]!.bytes)"
        }
        for c in Clase.allCases {
            s[c.rawValue] = (grupos[c] ?? []).map { g in ["ids": g.ids.map(n), "mejor": g.mejor.map(n) ?? "", "marcadas": g.ids.filter { elegidas(c).contains($0) }.map(n)] as [String: Any] }
        }
        if let d = try? JSONSerialization.data(withJSONObject: s, options: [.prettyPrinted, .sortedKeys]) { try? d.write(to: URL(fileURLWithPath: ruta)) }
        #endif
    }
}
