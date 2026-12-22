import CoreGraphics
import Foundation
import Vision

/// "Huella" de contenido de Vision (la que trae el iPhone): reconoce la misma escena aunque te hayas movido
enum Rasgos {
    static var revision: Int {
        if #available(iOS 17.0, macOS 14.0, *) { return VNGenerateImageFeaturePrintRequestRevision2 }
        return VNGenerateImageFeaturePrintRequestRevision1
    }

    static func sacar(_ img: CGImage, revision r: Int = Rasgos.revision) -> Data? {
        let p = VNGenerateImageFeaturePrintRequest()
        p.revision = r
        p.imageCropAndScaleOption = .scaleFill
        #if targetEnvironment(simulator)
        p.usesCPUOnly = true
        #endif
        guard (try? VNImageRequestHandler(cgImage: img, options: [:]).perform([p])) != nil,
              let o = p.results?.first as? VNFeaturePrintObservation, o.elementType == .float else { return nil }
        let v = o.data.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
        guard let m = v.map({ abs($0) }).max(), m > 0 else { return nil }
        return Data(v.map { UInt8(bitPattern: Int8(max(-127, min(127, ($0 / m * 127).rounded())))) })
    }
}
