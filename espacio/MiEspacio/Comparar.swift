import CoreGraphics
import Foundation

/// Lo que la app recuerda de cada foto o video para no volver a leerlo
struct Huella: Codable {
    var modificada: Double
    var bytes: Int64
    var nombre: String
    var h: [UInt64] = [0, 0, 0, 0]
    var rejilla = Data()          // 32 × 32 en grises
    var contraste: Float = 0
    var nitidez: Float = 0
    var media: Float = 0
    var claro: Float = 0          // percentil 95
    var hayImagen = false
    var rasgos: Data?             // Vision, para "parecidas"
    var revision = 0
}

/// Matemática pura: sin fotos del sistema, calibrada con copias de WhatsApp, recortes y capturas de chats
enum Comparar {
    static func gris(_ img: CGImage, _ n: Int) -> [UInt8] {
        var buf = [UInt8](repeating: 0, count: n * n)
        buf.withUnsafeMutableBytes { p in
            guard let ctx = CGContext(data: p.baseAddress, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n,
                                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return }
            ctx.interpolationQuality = .high
            ctx.draw(img, in: CGRect(x: 0, y: 0, width: n, height: n))
        }
        return buf
    }

    private static func bloques(_ g: [UInt8], _ n: Int, _ k: Int) -> [UInt8] {
        let b = n / k
        var r = [UInt8](repeating: 0, count: k * k)
        for y in 0..<k {
            for x in 0..<k {
                var s = 0
                for j in 0..<b { let f = (y * b + j) * n + x * b; for i in 0..<b { s += Int(g[f + i]) } }
                r[y * k + x] = UInt8(s / (b * b))
            }
        }
        return r
    }

    static func medir(_ img: CGImage, en u: inout Huella) {
        let n = 256
        let g = gris(img, n)
        let c = bloques(g, n, 16)
        for y in 0..<16 {
            for x in 0..<16 where Int(c[y * 16 + x]) > Int(c[y * 16 + (x + 1) % 16]) + 2 {
                let b = y * 16 + x
                u.h[b >> 6] |= 1 << UInt64(b & 63)
            }
        }
        u.rejilla = Data(bloques(g, n, 32))

        var cuenta = [Int](repeating: 0, count: 256)
        for v in g { cuenta[Int(v)] += 1 }
        var s = 0.0, s2 = 0.0
        for v in 0..<256 { s += Double(v * cuenta[v]); s2 += Double(v * v * cuenta[v]) }
        let t = Double(n * n), m = s / t
        u.media = Float(m)
        u.contraste = Float(max(0, s2 / t - m * m).squareRoot())
        var ac = 0
        for v in 0..<256 { ac += cuenta[v]; if Double(ac) >= t * 0.95 { u.claro = Float(v); break } }

        // Nitidez: qué tan marcados están los bordes en las zonas más definidas de la foto
        var zonas: [Double] = []
        for by in 0..<8 {
            for bx in 0..<8 {
                var a = 0.0, a2 = 0.0
                for y in by * 32..<by * 32 + 32 {
                    for x in bx * 32..<bx * 32 + 32 where y > 0 && y < n - 1 && x > 0 && x < n - 1 {
                        let i = y * n + x
                        let l = Double(4 * Int(g[i]) - Int(g[i - 1]) - Int(g[i + 1]) - Int(g[i - n]) - Int(g[i + n]))
                        a += l; a2 += l * l
                    }
                }
                zonas.append(max(0, a2 / 1024 - (a / 1024) * (a / 1024)).squareRoot())
            }
        }
        zonas.sort()
        u.nitidez = Float(zonas[57])
        u.hayImagen = true
    }

    static func distancia(_ a: Data, _ b: Data) -> (media: Double, maxima: Int) {
        guard a.count == b.count, !a.isEmpty else { return (255, 255) }
        var s = 0, mx = 0
        a.withUnsafeBytes { (p: UnsafeRawBufferPointer) -> Void in
            b.withUnsafeBytes { (q: UnsafeRawBufferPointer) -> Void in
                for i in 0..<p.count { let d = abs(Int(p[i]) - Int(q[i])); s += d; if d > mx { mx = d } }
            }
        }
        return (Double(s) / Double(a.count), mx)
    }

    /// Última revisión, a 128 × 128: aquí una sola palabra distinta en un chat ya cuenta como otra foto
    static func mismas(_ a: [UInt8], _ b: [UInt8], captura: Bool) -> Bool {
        var s = 0, lejos = 0
        for i in 0..<a.count { let d = abs(Int(a[i]) - Int(b[i])); s += d; if d > 20 { lejos += 1 } }
        return Double(s) / Double(a.count) <= 2.5 && lejos <= (captura ? 4 : 24)
    }

    /// Parecido entre dos fotos según Vision: 1 = iguales
    static func parecido(_ a: Data, _ b: Data) -> Float {
        guard a.count == b.count, !a.isEmpty else { return 0 }
        var ab = 0, aa = 0, bb = 0
        a.withUnsafeBytes { (p: UnsafeRawBufferPointer) -> Void in
            b.withUnsafeBytes { (q: UnsafeRawBufferPointer) -> Void in
                for i in 0..<p.count {
                    let x = Int(Int8(bitPattern: p[i])), y = Int(Int8(bitPattern: q[i]))
                    ab += x * y; aa += x * x; bb += y * y
                }
            }
        }
        guard aa > 0, bb > 0 else { return 0 }
        return Float(Double(ab) / (Double(aa).squareRoot() * Double(bb).squareRoot()))
    }
}
