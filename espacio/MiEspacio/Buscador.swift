import ObjectiveC
import Photos
import UIKit

enum Clase: String, CaseIterable, Identifiable {
    case repetidas, parecidas, capturas, videos, grabaciones, apps, borrosas
    var id: String { rawValue }
    var porGrupos: Bool { self == .repetidas || self == .parecidas }
}

struct Grupo: Identifiable, Equatable {
    var ids: [String]
    var mejor: String?
    var id: String { ids.first ?? "" }
}

struct Foto {
    let asset: PHAsset
    let bytes: Int64
}

struct Hallazgos {
    var fotos: [String: Foto] = [:]
    var grupos: [Clase: [Grupo]] = [:]
}

/// Lee la fototeca dentro del iPhone y la reparte en montones. No borra nada.
final class Buscador: @unchecked Sendable {
    enum Paso { case leyendo(Int, Int), comparando }

    private var memoria: [String: Huella] = [:]
    private let candado = NSLock()
    private static let archivo = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("huellas-1.plist")
    #if targetEnvironment(simulator)
    static let videoPesado: Int64 = 50_000
    #else
    static let videoPesado: Int64 = 25_000_000
    #endif

    func buscar(_ avisar: @escaping (Paso) -> Void) -> Hallazgos {
        if memoria.isEmpty, let d = try? Data(contentsOf: Self.archivo),
           let m = try? PropertyListDecoder().decode([String: Huella].self, from: d) { memoria = m }

        let o = PHFetchOptions()
        o.includeAssetSourceTypes = [.typeUserLibrary]
        o.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        var assets: [PHAsset] = []
        PHAsset.fetchAssets(with: o).enumerateObjects { a, _, _ in
            if (a.mediaType == .image || a.mediaType == .video) && a.canPerform(.delete) { assets.append(a) }
        }
        leer(assets, avisar)
        avisar(.comparando)

        var r = Hallazgos()
        var hs: [Huella] = []
        for a in assets {
            let u = memoria[a.localIdentifier] ?? Huella(modificada: 0, bytes: 0, nombre: "")
            hs.append(u)
            r.fotos[a.localIdentifier] = Foto(asset: a, bytes: u.bytes)
        }

        #if targetEnvironment(simulator)
        diagnostico(assets, hs)
        #endif
        let rep = repetidas(assets, hs)
        r.grupos[.repetidas] = rep.map { g in Grupo(ids: g.map { assets[$0].localIdentifier }, mejor: assets[g[0]].localIdentifier) }
        var fuera = Set<Int>()
        for g in rep { fuera.formUnion(g.dropFirst()) }

        let par = parecidas(assets, hs, fuera)
        r.grupos[.parecidas] = par.map { g in Grupo(ids: g.map { assets[$0].localIdentifier }, mejor: assets[g[0]].localIdentifier) }

        func lista(_ i: [Int]) -> [Grupo] { i.isEmpty ? [] : [Grupo(ids: i.map { assets[$0].localIdentifier }, mejor: nil)] }
        let todos = Array(assets.indices)
        r.grupos[.capturas] = lista(todos.filter { assets[$0].mediaSubtypes.contains(.photoScreenshot) })
        let grab = todos.filter { assets[$0].mediaType == .video && (hs[$0].nombre.hasPrefix("RPReplay") || hs[$0].nombre.hasPrefix("ScreenRecording")) }
        r.grupos[.grabaciones] = lista(grab.sorted { hs[$0].bytes > hs[$1].bytes })
        let deGrab = Set(grab)
        r.grupos[.videos] = lista(todos.filter { assets[$0].mediaType == .video && hs[$0].bytes >= Self.videoPesado && !deGrab.contains($0) }
            .sorted { hs[$0].bytes > hs[$1].bytes })
        r.grupos[.borrosas] = lista(todos.filter {
            let u = hs[$0], a = assets[$0]
            guard a.mediaType == .image, u.hayImagen, !a.isFavorite, !a.mediaSubtypes.contains(.photoScreenshot) else { return false }
            return u.nitidez < 5 || (u.media < 14 && u.claro < 40)
        })
        let deApps = idsDeApps()
        r.grupos[.apps] = lista(todos.filter { deApps.contains(assets[$0].localIdentifier) })
        guardar(vivas: Set(assets.map(\.localIdentifier)))
        return r
    }

    // MARK: Leer

    private func leer(_ assets: [PHAsset], _ avisar: @escaping (Paso) -> Void) {
        let faltan = assets.filter { memoria[$0.localIdentifier]?.modificada != Self.fecha($0) }
        var hechas = assets.count - faltan.count
        avisar(.leyendo(hechas, assets.count))
        enParalelo(faltan.count) { i in
            let a = faltan[i]
            let p = Self.peso(a)
            var u = Huella(modificada: Self.fecha(a), bytes: p.bytes, nombre: p.nombre)
            if let img = Self.imagen(a, 256) {
                Comparar.medir(img, en: &u)
                if max(img.width, img.height) < 240 { u.nitidez = 999 }   // miniatura chica (original en iCloud): no se puede juzgar si está borrosa
            }
            self.candado.lock()
            self.memoria[a.localIdentifier] = u
            hechas += 1
            let n = hechas
            let copia = n % 3000 == 0 ? self.memoria : nil
            self.candado.unlock()
            if n % 12 == 0 || n == assets.count { avisar(.leyendo(n, assets.count)) }
            if let copia { Self.escribir(copia) }   // si cierras la app a medias, sigue donde iba
        }
    }

    private func enParalelo(_ n: Int, _ f: @escaping (Int) -> Void) {
        var sig = 0
        let c = NSLock()
        DispatchQueue.concurrentPerform(iterations: 4) { _ in
            while true {
                c.lock(); let i = sig; sig += 1; c.unlock()
                if i >= n { return }
                autoreleasepool { f(i) }
            }
        }
    }

    private static func fecha(_ a: PHAsset) -> Double { (a.modificationDate ?? a.creationDate ?? .distantPast).timeIntervalSince1970 }

    static func imagen(_ a: PHAsset, _ lado: CGFloat) -> CGImage? {
        let o = PHImageRequestOptions()
        o.isSynchronous = true
        o.isNetworkAccessAllowed = false     // no gasta tus datos bajando fotos de iCloud
        o.deliveryMode = .highQualityFormat
        o.resizeMode = .exact
        var r: UIImage?
        let t = CGSize(width: lado, height: lado)
        PHImageManager.default().requestImage(for: a, targetSize: t, contentMode: .aspectFit, options: o) { i, _ in r = i }
        if r == nil {                        // original en iCloud: basta la miniatura que sí está en el teléfono
            o.deliveryMode = .fastFormat
            o.resizeMode = .fast
            PHImageManager.default().requestImage(for: a, targetSize: t, contentMode: .aspectFit, options: o) { i, _ in r = i }
        }
        guard let r else { return nil }
        if r.imageOrientation == .up, let c = r.cgImage { return c }
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1
        return UIGraphicsImageRenderer(size: r.size, format: f).image { _ in r.draw(in: CGRect(origin: .zero, size: r.size)) }.cgImage
    }

    private static let sabePeso = PHAssetResource.instancesRespond(to: NSSelectorFromString("fileSize"))
        || class_getInstanceVariable(PHAssetResource.self, "_fileSize") != nil

    private static func peso(_ a: PHAsset) -> (bytes: Int64, nombre: String) {
        let rs = PHAssetResource.assetResources(for: a)
        var t: Int64 = 0
        if sabePeso { for r in rs { t += (r.value(forKey: "fileSize") as? NSNumber)?.int64Value ?? 0 } }
        if t == 0 {
            let px = Double(a.pixelWidth * a.pixelHeight)
            t = Int64(a.mediaType == .video ? a.duration * max(250_000, px * 0.6) : px * 0.2)
        }
        return (t, rs.first?.originalFilename ?? "")
    }

    // MARK: Repetidas

    private func repetidas(_ assets: [PHAsset], _ hs: [Huella]) -> [[Int]] {
        let idx = assets.indices.filter { hs[$0].hayImagen }
        let n = idx.count
        guard n > 1 else { return [] }
        var h = [UInt64](repeating: 0, count: n * 4)
        for (k, i) in idx.enumerated() { for j in 0..<4 { h[k * 4 + j] = hs[i].h[j] } }
        var lider: [Int] = []
        var monton: [[Int]] = []
        var finas: [Int: [UInt8]] = [:]

        func fina(_ i: Int) -> [UInt8]? {
            if let f = finas[i] { return f }
            guard let img = Self.imagen(assets[i], 512) else { return nil }
            let f = Comparar.gris(img, 128)
            finas[i] = f
            return f
        }
        func iguales(_ i: Int, _ j: Int) -> Bool {
            let a = assets[i], b = assets[j], u = hs[i], v = hs[j]
            guard a.mediaType == b.mediaType else { return false }
            let ra = Double(a.pixelWidth) / Double(max(1, a.pixelHeight)), rb = Double(b.pixelWidth) / Double(max(1, b.pixelHeight))
            guard abs(ra - rb) <= 0.02 * max(ra, rb) else { return false }
            let gemelas = u.bytes == v.bytes && a.pixelWidth == b.pixelWidth && a.pixelHeight == b.pixelHeight
            if a.mediaType == .video { guard abs(a.duration - b.duration) <= 0.12 else { return false } }
            if min(u.contraste, v.contraste) < 4 { return gemelas }      // lisas o negras: solo si son el mismo archivo
            let captura = a.mediaSubtypes.contains(.photoScreenshot) || b.mediaSubtypes.contains(.photoScreenshot)
            let d = Comparar.distancia(u.rejilla, v.rejilla)
            guard d.media <= 2, d.maxima <= (captura ? 8 : 14) else { return false }
            if gemelas && d.media < 0.3 { return true }
            guard let x = fina(i), let y = fina(j) else { return false }
            return Comparar.mismas(x, y, captura: captura)
        }

        h.withUnsafeBufferPointer { p in
            for k in 0..<n {
                var puesto = false
                let a0 = p[k * 4], a1 = p[k * 4 + 1], a2 = p[k * 4 + 2], a3 = p[k * 4 + 3]
                for q in lider.indices {
                    let l = lider[q] * 4
                    let c = (a0 ^ p[l]).nonzeroBitCount + (a1 ^ p[l + 1]).nonzeroBitCount
                    if c > 20 || c + (a2 ^ p[l + 2]).nonzeroBitCount + (a3 ^ p[l + 3]).nonzeroBitCount > 20 { continue }
                    if iguales(idx[k], idx[lider[q]]) { monton[q].append(idx[k]); puesto = true; break }
                }
                if !puesto { lider.append(k); monton.append([idx[k]]) }
                if finas.count > 400 { finas.removeAll() }
            }
        }
        return monton.filter { $0.count > 1 }.map { g in g.sorted { mejorCopia(assets, hs, $0, $1) } }
            .sorted { suma(hs, $0) > suma(hs, $1) }
    }

    /// Se queda la favorita, la editada, la de más calidad y, en empate, la más vieja
    private func mejorCopia(_ a: [PHAsset], _ h: [Huella], _ i: Int, _ j: Int) -> Bool {
        if a[i].isFavorite != a[j].isFavorite { return a[i].isFavorite }
        if a[i].hasAdjustments != a[j].hasAdjustments { return a[i].hasAdjustments }
        let pi = a[i].pixelWidth * a[i].pixelHeight, pj = a[j].pixelWidth * a[j].pixelHeight
        if pi != pj { return pi > pj }
        if h[i].bytes != h[j].bytes {
            let captura = a[i].mediaSubtypes.contains(.photoScreenshot) && a[j].mediaSubtypes.contains(.photoScreenshot)
            return captura ? h[i].bytes < h[j].bytes : h[i].bytes > h[j].bytes
        }
        return i < j
    }

    private func suma(_ h: [Huella], _ g: [Int]) -> Int64 { g.dropFirst().reduce(0) { $0 + h[$1].bytes } }

    // MARK: Parecidas (misma escena, tomadas con menos de un minuto entre una y otra)

    private func parecidas(_ assets: [PHAsset], _ hs: [Huella], _ fuera: Set<Int>) -> [[Int]] {
        let idx = assets.indices.filter {
            assets[$0].mediaType == .image && hs[$0].hayImagen && !fuera.contains($0) && !assets[$0].mediaSubtypes.contains(.photoScreenshot)
        }
        guard idx.count > 1 else { return [] }
        func t(_ k: Int) -> Double { (assets[idx[k]].creationDate ?? .distantPast).timeIntervalSince1970 }
        let cerca = idx.indices.filter { k in (k > 0 && t(k) - t(k - 1) <= 60) || (k + 1 < idx.count && t(k + 1) - t(k) <= 60) }
        let rev = Rasgos.revision
        let faltan = cerca.map { assets[idx[$0]] }.filter { memoria[$0.localIdentifier]?.rasgos == nil || memoria[$0.localIdentifier]?.revision != rev }
        enParalelo(faltan.count) { i in
            guard let img = Self.imagen(faltan[i], 512), let r = Rasgos.sacar(img) else { return }
            self.candado.lock()
            self.memoria[faltan[i].localIdentifier]?.rasgos = r
            self.memoria[faltan[i].localIdentifier]?.revision = rev
            self.candado.unlock()
        }
        func parecen(_ i: Int, _ j: Int) -> Bool {
            if let a = memoria[assets[i].localIdentifier]?.rasgos, let b = memoria[assets[j].localIdentifier]?.rasgos {
                return Comparar.parecido(a, b) >= Self.corte(rev)
            }
            var c = 0
            for q in 0..<4 { c += (hs[i].h[q] ^ hs[j].h[q]).nonzeroBitCount }
            return c <= 64 && Comparar.distancia(hs[i].rejilla, hs[j].rejilla).media <= 18
        }
        var r: [[Int]] = [], g: [Int] = []
        for k in cerca {
            if let u = g.last, t(k) - t(idx.firstIndexOrdenado(u)) <= 60, parecen(idx[k], u) || parecen(idx[k], g[0]) { g.append(idx[k]) } else {
                if g.count > 1 { r.append(g) }
                g = [idx[k]]
            }
        }
        if g.count > 1 { r.append(g) }
        return r.map { g in
            g.sorted {
                if assets[$0].isFavorite != assets[$1].isFavorite { return assets[$0].isFavorite }
                return hs[$0].nitidez != hs[$1].nitidez ? hs[$0].nitidez > hs[$1].nitidez : $0 < $1
            }
        }.sorted { suma(hs, $0) > suma(hs, $1) }
    }

    static func corte(_ rev: Int) -> Float { rev >= 2 ? 0.80 : 0.90 }

    #if targetEnvironment(simulator)
    /// Solo en pruebas: cómo ve Vision cada par de fotos en este sistema
    private func diagnostico(_ assets: [PHAsset], _ hs: [Huella]) {
        guard ProcessInfo.processInfo.environment["ESPACIO_VOLCAR"] != nil else { return }
        let idx = assets.indices.filter { assets[$0].mediaType == .image }
        var t = ""
        for (r, c) in [(1, true), (2, true), (2, false)] {
            let v = idx.map { i in Self.imagen(assets[i], 512).flatMap { Rasgos.sacar($0, revision: r, cpu: c) } }
            t += "== revisión \(r) cpu \(c): \(v.compactMap { $0 }.count) de \(idx.count), largo \(v.compactMap { $0 }.first?.count ?? 0)\n"
            if let d = v.compactMap({ $0 }).first { t += "   " + d.prefix(24).map { String(Int8(bitPattern: $0)) }.joined(separator: " ") + "\n" }
            var l: [(Float, String)] = []
            for i in idx.indices { for j in 0..<i { if let a = v[i], let b = v[j] { l.append((Comparar.parecido(a, b), hs[idx[j]].nombre + " ~ " + hs[idx[i]].nombre)) } } }
            for x in l.sorted(by: { $0.0 > $1.0 }).prefix(24) { t += String(format: "%.3f ", x.0) + x.1 + "\n" }
            if let x = l.map(\.0).min() { t += "mínimo \(x)\n" }
        }
        try? t.write(toFile: "/tmp/espacio/rasgos.txt", atomically: true, encoding: .utf8)
    }
    #endif

    // MARK: Otras

    private func idsDeApps() -> Set<String> {
        let apps = ["whatsapp", "telegram", "instagram", "facebook", "messenger", "tiktok", "twitter", "snapchat", "pinterest", "reddit"]
        var r = Set<String>()
        PHAssetCollection.fetchAssetCollections(with: .album, subtype: .albumRegular, options: nil).enumerateObjects { c, _, _ in
            guard let t = c.localizedTitle?.lowercased(), t == "x" || apps.contains(where: { t.contains($0) }) else { return }
            PHAsset.fetchAssets(in: c, options: nil).enumerateObjects { a, _, _ in if !a.isFavorite { r.insert(a.localIdentifier) } }
        }
        return r
    }

    private func guardar(vivas: Set<String>) {
        memoria = memoria.filter { vivas.contains($0.key) }
        Self.escribir(memoria)
    }

    private static func escribir(_ m: [String: Huella]) {
        let e = PropertyListEncoder()
        e.outputFormat = .binary
        try? e.encode(m).write(to: archivo, options: .atomic)
    }
}

private extension Array where Element == Int {
    /// Posición de un valor en una lista ordenada
    func firstIndexOrdenado(_ v: Int) -> Int {
        var a = 0, b = count - 1
        while a < b { let m = (a + b) / 2; if self[m] < v { a = m + 1 } else { b = m } }
        return a
    }
}
