import CoreGraphics
import Foundation
import Vision

/// "Huella" de contenido de Vision (la que trae el iPhone): reconoce la misma escena aunque te hayas movido
enum Rasgos {
    static var revision: Int {
        if #available(iOS 17.0, macOS 14.0, *) { return VNGenerateImageFeaturePrintRequestRevision2 }
        return VNGenerateImageFeaturePrintRequestRevision1
    }

    #if targetEnvironment(simulator)
    static let cpu = true
    #else
    static let cpu = false
    #endif

    static func sacar(_ img: CGImage, revision r: Int = Rasgos.revision, cpu: Bool = Rasgos.cpu) -> Data? {
        let p = VNGenerateImageFeaturePrintRequest()
        p.revision = r
        p.imageCropAndScaleOption = .scaleFill
        p.usesCPUOnly = cpu
        guard (try? VNImageRequestHandler(cgImage: img, options: [:]).perform([p])) != nil,
              let o = p.results?.first as? VNFeaturePrintObservation, o.elementType == .float else { return nil }
        let v = o.data.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
        guard let m = v.map({ abs($0) }).max(), m > 0 else { return nil }
        return Data(v.map { UInt8(bitPattern: Int8(max(-127, min(127, ($0 / m * 127).rounded())))) })
    }

    /// En algunos sistemas Vision contesta lo mismo para cualquier foto. Antes de creerle, se le enseñan dos dibujos opuestos.
    static let sirve: Bool = {
        guard let a = dibujo(true), let b = dibujo(false), let x = sacar(a), let y = sacar(b) else { return false }
        return Comparar.parecido(x, y) < 0.9
    }()

    static func dibujo(_ rayas: Bool) -> CGImage? {
        guard let c = CGContext(data: nil, width: 256, height: 256, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        c.setFillColor(red: rayas ? 1 : 0.1, green: rayas ? 1 : 0.4, blue: rayas ? 1 : 0.1, alpha: 1)
        c.fill(CGRect(x: 0, y: 0, width: 256, height: 256))
        c.setFillColor(red: rayas ? 0 : 1, green: 0, blue: 0, alpha: 1)
        if rayas { for i in 0..<16 { c.fill(CGRect(x: 0, y: i * 16, width: 256, height: 7)) } } else { c.fillEllipse(in: CGRect(x: 60, y: 60, width: 136, height: 136)) }
        return c.makeImage()
    }
}
