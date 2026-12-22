import CoreGraphics
import Foundation
import ImageIO

// Parecido de Vision entre todas las fotos de prueba, con las dos revisiones
let dir = CommandLine.arguments[1]
let fs = try! FileManager.default.contentsOfDirectory(atPath: dir).filter { $0.hasSuffix("jpg") || $0.hasSuffix("png") }.sorted()
func img(_ f: String) -> CGImage {
    let s = CGImageSourceCreateWithURL(URL(fileURLWithPath: dir + "/" + f) as CFURL, nil)!
    return CGImageSourceCreateThumbnailAtIndex(s, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 512] as CFDictionary)!
}
for r in [1, 2] {
    if let a = Rasgos.sacar(Rasgos.dibujo(true)!, revision: r), let b = Rasgos.sacar(Rasgos.dibujo(false)!, revision: r) { print("dibujos opuestos, revisión \(r):", Comparar.parecido(a, b)) }
    var v: [String: Data] = [:]
    for f in fs { v[f] = Rasgos.sacar(img(f), revision: r) }
    print("== revisión \(r): \(v.count) de \(fs.count), largo \(v.values.first?.count ?? 0)")
    var l: [(Float, String)] = []
    for i in fs.indices { for j in 0..<i { if let a = v[fs[i]], let b = v[fs[j]] { l.append((Comparar.parecido(a, b), fs[j] + " ~ " + fs[i])) } } }
    for x in l.sorted(by: { $0.0 > $1.0 }).prefix(28) { print(String(format: "%.3f", x.0), x.1) }
}
print("sirve:", Rasgos.sirve)
for f in fs {
    var u = Huella(modificada: 0, bytes: 0, nombre: f)
    Comparar.medir(img(f), en: &u)
    print(f, "nitidez", u.nitidez, "media", u.media, "p95", u.claro, "contraste", u.contraste)
}
