import ObjectiveC
import Photos
import UIKit

/// Ajustes que manda la página: así se puede afinar la búsqueda sin reinstalar
struct Cfg {
    var bits = 20, media = 2.0, maxima = 14, maximaCaptura = 8, segundos = 60.0, parecido = 0.80
    init(_ d: [String: Any]) {
        func n(_ k: String) -> Double? { (d[k] as? NSNumber)?.doubleValue }
        if let v = n("bits") { bits = Int(min(40, max(0, v))) }
        if let v = n("media") { media = min(4, max(0, v)) }
        if let v = n("maxima") { maxima = Int(min(30, max(0, v))) }
        if let v = n("maximaCaptura") { maximaCaptura = Int(min(16, max(0, v))) }
        if let v = n("segundos") { segundos = min(86400, max(0, v)) }
        if let v = n("parecido") { parecido = min(1, max(0.5, v)) }
    }
}

/// Lee la fototeca dentro del iPhone y le entrega a la página los datos de cada foto y los grupos. No borra nada.
final class Buscador: @unchecked Sendable {
    enum Paso { case leyendo(Int, Int), comparando }

    private var memoria: [String: Huella] = [:]
    private var cfg = Cfg([:])
    private let candado = NSLock()
    private static let archivo = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("huellas-1.plist")

    /// JSON: {fotos:[[id,video,marcas,bytes,ancho,alto,fecha,duración,favorita,editada,nitidez,media,claro,contraste,nombre]…], repetidas:[[i…]], parecidas:[[i…]], albumes:[[título,[i…]]]}
    func buscar(_ c: Cfg, _ avisar: @escaping (Paso) -> Void) -> String {
        cfg = c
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

        let hs = assets.map { memoria[$0.localIdentifier] ?? Huella(modificada: 0, bytes: 0, nombre: "") }
        let rep = repetidas(assets, hs)
        var fuera = Set<Int>()
        for g in rep { fuera.formUnion(g.dropFirst()) }
        let par = parecidas(assets, hs, fuera)

        var fotos: [[Any]] = []
        fotos.reserveCapacity(assets.count)
        for (a, u) in zip(assets, hs) {
            func r(_ x: Float) -> Double { (Double(x) * 10).rounded() / 10 }
            fotos.append([a.localIdentifier, a.mediaType == .video ? 1 : 0, a.mediaSubtypes.rawValue, u.bytes, a.pixelWidth, a.pixelHeight,
                          Int((a.creationDate ?? .distantPast).timeIntervalSince1970), (a.duration * 10).rounded() / 10, a.isFavorite ? 1 : 0, a.hasAdjustments ? 1 : 0,
                          u.hayImagen ? r(u.nitidez) : -1, r(u.media), r(u.claro), r(u.contraste), u.nombre])
        }
        let j: [String: Any] = ["fotos": fotos, "repetidas": rep, "parecidas": par, "albumes": albumes(assets)]
        guardar(vivas: Set(assets.map(\.localIdentifier)))
        guard let d = try? JSONSerialization.data(withJSONObject: j), let s = String(data: d, encoding: .utf8) else { return "null" }
        return s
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
        let tope = cfg.bits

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
            guard d.media <= cfg.media, d.maxima <= (captura ? cfg.maximaCaptura : cfg.maxima) else { return false }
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
                    if c > tope || c + (a2 ^ p[l + 2]).nonzeroBitCount + (a3 ^ p[l + 3]).nonzeroBitCount > tope { continue }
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
        let cerca = idx.indices.filter { k in (k > 0 && t(k) - t(k - 1) <= cfg.segundos) || (k + 1 < idx.count && t(k + 1) - t(k) <= cfg.segundos) }
        let rev = Rasgos.revision
        let faltan = cerca.map { assets[idx[$0]] }.filter { memoria[$0.localIdentifier]?.rasgos == nil || memoria[$0.localIdentifier]?.revision != rev }
        let vision = Rasgos.sirve
        if vision { enParalelo(faltan.count) { i in
            guard let img = Self.imagen(faltan[i], 512), let r = Rasgos.sacar(img) else { return }
            self.candado.lock()
            self.memoria[faltan[i].localIdentifier]?.rasgos = r
            self.memoria[faltan[i].localIdentifier]?.revision = rev
            self.candado.unlock()
        } }
        func parecen(_ i: Int, _ j: Int) -> Bool {
            if vision, let a = memoria[assets[i].localIdentifier]?.rasgos, let b = memoria[assets[j].localIdentifier]?.rasgos {
                return Comparar.parecido(a, b) >= corte(rev)
            }
            var c = 0
            for q in 0..<4 { c += (hs[i].h[q] ^ hs[j].h[q]).nonzeroBitCount }
            return c <= 90 && Comparar.distancia(hs[i].rejilla, hs[j].rejilla).media <= 20
        }
        var r: [[Int]] = [], g: [Int] = []
        for k in cerca {
            if let u = g.last, t(k) - t(idx.firstIndexOrdenado(u)) <= cfg.segundos, parecen(idx[k], u) || parecen(idx[k], g[0]) { g.append(idx[k]) } else {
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

    private func corte(_ rev: Int) -> Float { Float(rev >= 2 ? cfg.parecido : min(1, cfg.parecido + 0.1)) }

    // MARK: Otras

    /// Tus álbumes y qué fotos trae cada uno: con esto la página sabe cuáles llegaron por WhatsApp y otras apps
    private func albumes(_ assets: [PHAsset]) -> [[Any]] {
        var donde: [String: Int] = [:]
        for (i, a) in assets.enumerated() { donde[a.localIdentifier] = i }
        var r: [[Any]] = []
        PHAssetCollection.fetchAssetCollections(with: .album, subtype: .albumRegular, options: nil).enumerateObjects { c, _, alto in
            var l: [Int] = []
            PHAsset.fetchAssets(in: c, options: nil).enumerateObjects { a, _, _ in if let i = donde[a.localIdentifier] { l.append(i) } }
            if !l.isEmpty { r.append([c.localizedTitle ?? "", l]) }
            if r.count >= 80 { alto.pointee = true }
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
