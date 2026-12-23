import Foundation
#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif
#if canImport(Security)
import Security
#endif

/// El otro lado de WireGuard, dentro de esta misma app. Lo que el iPhone manda a 10.7.0.1 llega aquí y se le regresa con las direcciones volteadas,
/// así sus servicios lo reciben como si viniera de una computadora. Solo oye en 127.0.0.1: nada sale del iPhone y tu internet no pasa por aquí.
/// Escrito desde la especificación pública de WireGuard (wireguard.com/protocol).
final class Eco: @unchecked Sendable {
    static let shared = Eco()
    static let puerto: UInt16 = 47851, mio = "10.7.0.1", suyo = "10.7.0.10"

    private let c = NSLock()
    private var s: Int32 = -1, vuelta = 0, hilos = 0
    private var _saludos = 0, _vueltas = 0
    /// Cuántas veces WireGuard saludó y cuántos paquetes se regresaron (para saber en qué paso se atora)
    var cuenta: (saludos: Int, vueltas: Int) { c.lock(); defer { c.unlock() }; return (_saludos, _vueltas) }

    // MARK: Llaves (nacen en tu iPhone, una sola vez)

    private var _k: Claves?
    var claves: Claves {
        c.lock(); defer { c.unlock() }
        if let k = _k { return k }
        if let d = Llavero.lee("eco"), let k = Claves(d) { _k = k; return k }
        let k = Claves(); Llavero.guarda(k.datos, "eco"); _k = k
        return k
    }

    struct Claves {
        let mia: Curve25519.KeyAgreement.PrivateKey, suya: Curve25519.KeyAgreement.PrivateKey
        init() { mia = .init(); suya = .init() }
        init?(_ d: Data) {
            let d = Data(d)
            guard d.count == 64, let a = try? Curve25519.KeyAgreement.PrivateKey(rawRepresentation: d[0..<32]), let b = try? Curve25519.KeyAgreement.PrivateKey(rawRepresentation: d[32..<64]) else { return nil }
            mia = a; suya = b
        }
        var datos: Data { mia.rawRepresentation + suya.rawRepresentation }
        /// Lo que se le da a WireGuard. AllowedIPs deja pasar una sola dirección: lo demás de tu iPhone sigue igual
        var conf: String {
            """
            [Interface]
            PrivateKey = \(suya.rawRepresentation.base64EncodedString())
            Address = \(Eco.suyo)/32

            [Peer]
            PublicKey = \(mia.publicKey.rawRepresentation.base64EncodedString())
            AllowedIPs = \(Eco.mio)/32
            Endpoint = 127.0.0.1:\(Eco.puerto)

            """
        }
    }

    // MARK: Prender y apagar

    @discardableResult func prende() -> Bool {
        let k = claves
        for _ in 0..<40 { c.lock(); let cerrando = s < 0 && hilos > 0; c.unlock(); if !cerrando { break }; usleep(25_000) }       // que el anterior acabe de soltar el puerto
        c.lock(); defer { c.unlock() }
        if s >= 0 { return true }
        #if os(Linux)
        let f = socket(AF_INET, Int32(SOCK_DGRAM.rawValue), 0)
        #else
        let f = socket(AF_INET, SOCK_DGRAM, 0)
        #endif
        guard f >= 0 else { return false }
        var mucho: Int32 = 1 << 20
        setsockopt(f, SOL_SOCKET, SO_RCVBUF, &mucho, socklen_t(MemoryLayout<Int32>.size))
        setsockopt(f, SOL_SOCKET, SO_SNDBUF, &mucho, socklen_t(MemoryLayout<Int32>.size))
        var t = timeval(tv_sec: 0, tv_usec: 200_000)
        setsockopt(f, SOL_SOCKET, SO_RCVTIMEO, &t, socklen_t(MemoryLayout<timeval>.size))
        var a = sockaddr_in()
        a.sin_family = sa_family_t(AF_INET); a.sin_port = Self.puerto.bigEndian; a.sin_addr.s_addr = inet_addr("127.0.0.1")
        let ok = withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(f, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
        guard ok == 0 else { close(f); return false }
        s = f; vuelta += 1; hilos += 1
        let n = vuelta, h = Thread { [weak self] in self?.oye(f, n, k) }
        h.name = "eco"; h.qualityOfService = .userInitiated; h.start()
        return true
    }
    /// El hilo cierra el enchufe al terminar (en menos de un cuarto de segundo)
    func apaga() { c.lock(); s = -1; vuelta += 1; c.unlock() }

    private func oye(_ f: Int32, _ n: Int, _ k: Claves) {
        var nudo = Nudo(k), b = [UInt8](repeating: 0, count: 65536), de = sockaddr_in()
        while true {
            c.lock(); let sigo = vuelta == n; c.unlock()
            guard sigo else { break }
            var l = socklen_t(MemoryLayout<sockaddr_in>.size)
            let r = withUnsafeMutablePointer(to: &de) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { recvfrom(f, &b, b.count, 0, $0, &l) } }
            if r < 0 {
                if errno == EAGAIN || errno == EWOULDBLOCK || errno == EINTR || errno == ECONNREFUSED { continue }
                break       // iOS cerró el enchufe mientras la app dormía
            }
            guard r > 0, let (sale, que) = nudo.recibe(b[0..<r]) else { continue }
            sale.withUnsafeBytes { p in withUnsafePointer(to: &de) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { _ = sendto(f, p.baseAddress, p.count, 0, $0, l) } } }
            c.lock(); if que == .saludo { _saludos += 1 } else { _vueltas += 1 }; c.unlock()
        }
        close(f)
        c.lock(); hilos -= 1; if vuelta == n { s = -1 }; c.unlock()
    }
}

/// Las cuentas de WireGuard, sin red: entra un paquete y sale lo que hay que contestar.
struct Nudo {
    enum Que { case saludo, vuelta }
    private struct Sesion { let suyo: UInt32; let abre: SymmetricKey, cierra: SymmetricKey; var n: UInt64 = 0 }

    private let mia: Curve25519.KeyAgreement.PrivateKey, pub: [UInt8], elOtro: Curve25519.KeyAgreement.PublicKey, otroPub: [UInt8]
    private let c0: [UInt8], h0: [UInt8], mac1mia: [UInt8], mac1suya: [UInt8]
    private var sesiones: [UInt32: Sesion] = [:], orden: [UInt32] = []

    init(_ k: Eco.Claves) {
        mia = k.mia; pub = Array(k.mia.publicKey.rawRepresentation)
        elOtro = k.suya.publicKey; otroPub = Array(k.suya.publicKey.rawRepresentation)
        c0 = Blake.h(Array("Noise_IKpsk2_25519_ChaChaPoly_BLAKE2s".utf8))
        h0 = Blake.h(Blake.h(c0 + Array("WireGuard v1 zx2c4 Jason@zx2c4.com".utf8)) + pub)
        mac1mia = Blake.h(Array("mac1----".utf8) + pub); mac1suya = Blake.h(Array("mac1----".utf8) + otroPub)
    }

    mutating func recibe(_ p: ArraySlice<UInt8>) -> (Data, Que)? {
        let i = p.startIndex
        guard p.count >= 32, p[i + 1] == 0, p[i + 2] == 0, p[i + 3] == 0 else { return nil }
        switch p[i] {
        case 1: return p.count == 148 ? saluda(Array(p)).map { ($0, .saludo) } : nil
        case 4: return regresa(p).map { ($0, .vuelta) }
        default: return nil
        }
    }

    private static let cero = try! ChaChaPoly.Nonce(data: Data(count: 12))
    private static func abre(_ k: [UInt8], _ x: ArraySlice<UInt8>, _ h: [UInt8]) -> Data? {
        guard x.count >= 16, let b = try? ChaChaPoly.SealedBox(nonce: cero, ciphertext: x.dropLast(16), tag: x.suffix(16)) else { return nil }
        return try? ChaChaPoly.open(b, using: SymmetricKey(data: k), authenticating: h)
    }
    private static func dh(_ a: Curve25519.KeyAgreement.PrivateKey, _ b: Curve25519.KeyAgreement.PublicKey) -> [UInt8]? {
        (try? a.sharedSecretFromKeyAgreement(with: b))?.withUnsafeBytes { Array($0) }
    }

    /// Saludo de WireGuard (Noise IKpsk2): solo contesta si viene de la llave que nació con esta app
    private mutating func saluda(_ m: [UInt8]) -> Data? {
        guard Blake.h(Array(m[0..<116]), llave: mac1mia, n: 16) == Array(m[116..<132]) else { return nil }
        let suyo = m[4..<8], ePub = Array(m[8..<40])
        guard let e = try? Curve25519.KeyAgreement.PublicKey(rawRepresentation: ePub) else { return nil }
        var c = Blake.kdf(c0, ePub, 1)[0], h = Blake.h(h0 + ePub)
        guard let ss = Self.dh(mia, e) else { return nil }
        var k = Blake.kdf(c, ss, 2); c = k[0]
        guard let quien = Self.abre(k[1], m[40..<88], h), Array(quien) == otroPub else { return nil }
        h = Blake.h(h + m[40..<88])
        guard let ss2 = Self.dh(mia, elOtro) else { return nil }
        k = Blake.kdf(c, ss2, 2); c = k[0]
        guard Self.abre(k[1], m[88..<116], h) != nil else { return nil }
        h = Blake.h(h + m[88..<116])

        let mi = Curve25519.KeyAgreement.PrivateKey(), miPub = Array(mi.publicKey.rawRepresentation)
        c = Blake.kdf(c, miPub, 1)[0]; h = Blake.h(h + miPub)
        guard let d1 = Self.dh(mi, e), let d2 = Self.dh(mi, elOtro) else { return nil }
        c = Blake.kdf(c, d1, 1)[0]; c = Blake.kdf(c, d2, 1)[0]
        let k3 = Blake.kdf(c, [UInt8](repeating: 0, count: 32), 3); c = k3[0]; h = Blake.h(h + k3[1])
        guard let nada = try? ChaChaPoly.seal(Data(), using: SymmetricKey(data: k3[2]), nonce: Self.cero, authenticating: h) else { return nil }

        var id: UInt32; repeat { id = .random(in: 1 ... .max) } while sesiones[id] != nil
        var r: [UInt8] = [2, 0, 0, 0] + Self.le(id) + suyo + miPub + nada.tag
        r += Blake.h(r, llave: mac1suya, n: 16) + [UInt8](repeating: 0, count: 16)
        let t = Blake.kdf(c, [], 2)
        sesiones[id] = Sesion(suyo: Self.u32(suyo), abre: SymmetricKey(data: t[0]), cierra: SymmetricKey(data: t[1]))
        orden.append(id)
        if orden.count > 6 { sesiones[orden.removeFirst()] = nil }
        return Data(r)
    }

    /// Un paquete del iPhone para 10.7.0.1: se abre, se voltean las direcciones (la suma de control queda igual) y se regresa
    private mutating func regresa(_ m: ArraySlice<UInt8>) -> Data? {
        let i = m.startIndex, id = Self.u32(m[(i + 4)..<(i + 8)])
        guard var x = sesiones[id], let n = try? ChaChaPoly.Nonce(data: Data(count: 4) + m[(i + 8)..<(i + 16)]),
              let b = try? ChaChaPoly.SealedBox(nonce: n, ciphertext: m[(i + 16)..<(m.endIndex - 16)], tag: m.suffix(16)),
              let claro = try? ChaChaPoly.open(b, using: x.abre) else { return nil }
        var p = [UInt8](claro)
        guard p.count >= 20, p[0] >> 4 == 4, p[12..<16] == [10, 7, 0, 10], p[16..<20] == [10, 7, 0, 1] else { return nil }      // vacío = sigue ahí; lo demás no es de aquí
        for j in 12..<16 { p.swapAt(j, j + 4) }
        let cual = x.n; x.n += 1; sesiones[id] = x
        let num = (0..<8).map { UInt8(truncatingIfNeeded: cual >> (8 * UInt64($0))) }
        guard let nn = try? ChaChaPoly.Nonce(data: Data(count: 4) + num), let q = try? ChaChaPoly.seal(p, using: x.cierra, nonce: nn) else { return nil }
        var r = Data(capacity: 32 + p.count)
        r.append(contentsOf: [4, 0, 0, 0] as [UInt8]); r.append(contentsOf: Self.le(x.suyo)); r.append(contentsOf: num); r.append(q.ciphertext); r.append(q.tag)
        return r
    }

    private static func le(_ v: UInt32) -> [UInt8] { [UInt8(truncatingIfNeeded: v), UInt8(truncatingIfNeeded: v >> 8), UInt8(truncatingIfNeeded: v >> 16), UInt8(truncatingIfNeeded: v >> 24)] }
    private static func u32(_ b: ArraySlice<UInt8>) -> UInt32 { b.reversed().reduce(0) { $0 << 8 | UInt32($1) } }
}

/// BLAKE2s (RFC 7693), que CryptoKit no trae
enum Blake {
    private static let iv: [UInt32] = [0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19]
    private static let sg: [[Int]] = [
        [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15], [14, 10, 4, 8, 9, 15, 13, 6, 1, 12, 0, 2, 11, 7, 5, 3],
        [11, 8, 12, 0, 5, 2, 15, 13, 10, 14, 3, 6, 7, 1, 9, 4], [7, 9, 3, 1, 13, 12, 11, 14, 2, 6, 5, 10, 4, 0, 15, 8],
        [9, 0, 5, 7, 2, 4, 10, 15, 14, 1, 11, 12, 6, 8, 3, 13], [2, 12, 6, 10, 0, 11, 8, 3, 4, 13, 7, 5, 15, 14, 1, 9],
        [12, 5, 1, 15, 14, 13, 4, 10, 0, 7, 6, 3, 9, 2, 8, 11], [13, 11, 7, 14, 12, 1, 3, 9, 5, 0, 15, 4, 8, 6, 2, 10],
        [6, 15, 14, 9, 11, 3, 0, 8, 12, 2, 13, 7, 1, 4, 10, 5], [10, 2, 8, 4, 7, 6, 1, 5, 15, 11, 9, 14, 3, 12, 13, 0]]

    static func h(_ d: [UInt8], llave: [UInt8] = [], n: Int = 32) -> [UInt8] {
        var h = iv; h[0] ^= 0x01010000 ^ UInt32(llave.count) << 8 ^ UInt32(n)
        var m = d
        if !llave.isEmpty { m = llave + [UInt8](repeating: 0, count: 64 - llave.count) + d }
        let largo = m.count, bloques = max(1, (largo + 63) / 64)
        m += [UInt8](repeating: 0, count: bloques * 64 - largo)
        for b in 0..<bloques {
            let fin = b == bloques - 1
            junta(&h, m, b * 64, UInt64(fin ? largo : (b + 1) * 64), fin)
        }
        return h.flatMap { x in (0..<4).map { UInt8(truncatingIfNeeded: x >> (8 * UInt32($0))) } }.prefix(n).map { $0 }
    }

    private static func junta(_ h: inout [UInt32], _ m: [UInt8], _ o: Int, _ t: UInt64, _ fin: Bool) {
        let w = (0..<16).map { UInt32(m[o + $0 * 4]) | UInt32(m[o + $0 * 4 + 1]) << 8 | UInt32(m[o + $0 * 4 + 2]) << 16 | UInt32(m[o + $0 * 4 + 3]) << 24 }
        var v = h + iv
        v[12] ^= UInt32(truncatingIfNeeded: t); v[13] ^= UInt32(truncatingIfNeeded: t >> 32)
        if fin { v[14] = ~v[14] }
        func gira(_ x: UInt32, _ n: UInt32) -> UInt32 { x >> n | x << (32 - n) }
        func g(_ a: Int, _ b: Int, _ c: Int, _ d: Int, _ x: UInt32, _ y: UInt32) {
            v[a] = v[a] &+ v[b] &+ x; v[d] = gira(v[d] ^ v[a], 16); v[c] = v[c] &+ v[d]; v[b] = gira(v[b] ^ v[c], 12)
            v[a] = v[a] &+ v[b] &+ y; v[d] = gira(v[d] ^ v[a], 8); v[c] = v[c] &+ v[d]; v[b] = gira(v[b] ^ v[c], 7)
        }
        for s in sg {
            g(0, 4, 8, 12, w[s[0]], w[s[1]]); g(1, 5, 9, 13, w[s[2]], w[s[3]]); g(2, 6, 10, 14, w[s[4]], w[s[5]]); g(3, 7, 11, 15, w[s[6]], w[s[7]])
            g(0, 5, 10, 15, w[s[8]], w[s[9]]); g(1, 6, 11, 12, w[s[10]], w[s[11]]); g(2, 7, 8, 13, w[s[12]], w[s[13]]); g(3, 4, 9, 14, w[s[14]], w[s[15]])
        }
        for i in 0..<8 { h[i] ^= v[i] ^ v[i + 8] }
    }

    static func hmac(_ k: [UInt8], _ d: [UInt8]) -> [UInt8] {
        let k = (k.count > 64 ? h(k) : k), r = k + [UInt8](repeating: 0, count: 64 - k.count)
        return h(r.map { $0 ^ 0x5c } + h(r.map { $0 ^ 0x36 } + d))
    }
    /// HKDF con n salidas
    static func kdf(_ c: [UInt8], _ d: [UInt8], _ n: Int) -> [[UInt8]] {
        let p = hmac(c, d); var r: [[UInt8]] = [], u: [UInt8] = []
        for i in 1...n { u = hmac(p, u + [UInt8(i)]); r.append(u) }
        return r
    }
}
