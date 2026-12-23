import AVFoundation
import ImageIO
import Photos
import UIKit
import UniformTypeIdentifiers

/// Vuelve a guardar más ligeras las fotos y videos que te quedas.
/// Aquí solo se hace y se revisa la copia ligera; la original se quita después, en el mismo movimiento en que entra la nueva.
enum Encogedor {
    struct Nueva { let a: PHAsset; let u: URL; let nombre: String; let antes: Int64; let ahora: Int64 }
    struct Ajuste {
        var lado = 3000, calidad = 0.55, mbps = 3.0, ahorro = 0.75
        init(_ d: [String: Any]) {
            func n(_ k: String) -> Double? { (d[k] as? NSNumber)?.doubleValue }
            if let v = n("lado") { lado = Int(min(8000, max(1600, v))) }
            if let v = n("calidad") { calidad = min(0.95, max(0.35, v)) }
            if let v = n("mbps") { mbps = min(30, max(1.5, v)) }
            if let v = n("ahorro") { ahorro = min(0.98, max(0.3, v)) }
        }
    }

    static let carpeta = FileManager.default.temporaryDirectory.appendingPathComponent("ligeras", isDirectory: true)
    static func limpiar() {
        try? FileManager.default.removeItem(at: carpeta)
        try? FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
    }

    /// nil si no se pudo o si no vale la pena: entonces la original se queda como está
    static func una(_ a: PHAsset, _ c: Ajuste) async -> Nueva? {
        let video = a.mediaType == .video
        guard video || (a.playbackStyle != .imageAnimated && !a.mediaSubtypes.contains(.photoPanorama)) else { return nil }
        let p = Buscador.peso(a)
        let base = ((p.nombre.isEmpty ? "IMG" : p.nombre) as NSString).deletingPathExtension
        let u = carpeta.appendingPathComponent(UUID().uuidString).appendingPathExtension(video ? "mp4" : "heic")
        anota("empieza \(p.nombre) \(p.bytes)")
        // si algo se atora, esa foto o video se queda como está y se sigue con la que sigue
        let bien = await conLimite(video ? 60 + a.duration * 8 : 60) { video ? await hacerVideo(a, u, c) : await hacerFoto(a, u, c) } ?? false
        let ahora = ((try? u.resourceValues(forKeys: [.fileSizeKey]))?.fileSize).map(Int64.init) ?? 0
        guard bien, ahora > 0, Double(ahora) < Double(p.bytes) * c.ahorro else { anota("no \(bien) \(ahora)"); try? FileManager.default.removeItem(at: u); return nil }
        anota("lista \(ahora)")
        return Nueva(a: a, u: u, nombre: base + (video ? ".mp4" : ".heic"), antes: p.bytes, ahora: ahora)
    }

    /// nil si se pasó del tiempo
    private static func conLimite(_ seg: Double, _ f: @escaping @Sendable () async -> Bool) async -> Bool? {
        let ya = Bandera(), c = NSLock()
        return await withCheckedContinuation { (k: CheckedContinuation<Bool?, Never>) in
            @Sendable func fin(_ r: Bool?) { c.lock(); let va = !ya.v; ya.v = true; c.unlock(); if va { k.resume(returning: r) } }
            Task.detached(priority: .userInitiated) { fin(await f()) }
            DispatchQueue.global().asyncAfter(deadline: .now() + seg) { fin(nil) }
        }
    }

    /// Solo en el simulador: qué paso va, para saber dónde se atora si se atora
    static func anota(_ t: String) {
        #if targetEnvironment(simulator)
        let u = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("ligera-pasos.json")
        let q = ((try? String(contentsOf: u, encoding: .utf8)) ?? "") + "\(Int(Date().timeIntervalSince1970)) \(t)\n"
        try? q.write(to: u, atomically: true, encoding: .utf8)
        #endif
    }

    // MARK: Fotos

    private static func hacerFoto(_ a: PHAsset, _ u: URL, _ c: Ajuste) async -> Bool {
        let o = PHImageRequestOptions()
        o.version = .current                 // con tus ediciones puestas
        o.deliveryMode = .highQualityFormat
        o.isNetworkAccessAllowed = false     // si la original vive en iCloud, aquí casi no ocupa
        let d: Data? = await withCheckedContinuation { k in
            PHImageManager.default().requestImageDataAndOrientation(for: a, options: o) { d, _, _, _ in k.resume(returning: d) }
        }
        guard let d else { return false }
        return await Task.detached(priority: .userInitiated) { autoreleasepool { escribirFoto(d, u, c) } }.value
    }

    private static func escribirFoto(_ d: Data, _ u: URL, _ c: Ajuste) -> Bool {
        guard let s = CGImageSourceCreateWithData(d as CFData, nil), CGImageSourceGetCount(s) > 0,
              let p = CGImageSourceCopyPropertiesAtIndex(s, 0, nil) as? [CFString: Any],
              let w = (p[kCGImagePropertyPixelWidth] as? NSNumber)?.intValue, let h = (p[kCGImagePropertyPixelHeight] as? NSNumber)?.intValue, max(w, h) > 0 else { return false }
        let op: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
                                   kCGImageSourceShouldCacheImmediately: true, kCGImageSourceThumbnailMaxPixelSize: min(c.lado, max(w, h))]
        guard let img = CGImageSourceCreateThumbnailAtIndex(s, 0, op as CFDictionary),
              let q = CGImageDestinationCreateWithURL(u as CFURL, UTType.heic.identifier as CFString, 1, nil) else { return false }
        // se conservan fecha, cámara y lugar; la imagen ya va derecha
        var m: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: c.calidad, kCGImagePropertyOrientation: 1]
        if var e = p[kCGImagePropertyExifDictionary] as? [CFString: Any] { e[kCGImagePropertyExifPixelXDimension] = img.width; e[kCGImagePropertyExifPixelYDimension] = img.height; m[kCGImagePropertyExifDictionary] = e }
        if var t = p[kCGImagePropertyTIFFDictionary] as? [CFString: Any] { t[kCGImagePropertyTIFFOrientation] = 1; m[kCGImagePropertyTIFFDictionary] = t }
        if let g = p[kCGImagePropertyGPSDictionary] { m[kCGImagePropertyGPSDictionary] = g }
        CGImageDestinationAddImage(q, img, m as CFDictionary)
        guard CGImageDestinationFinalize(q) else { return false }
        // volver a abrirla de verdad antes de confiar en ella
        guard let r = CGImageSourceCreateWithURL(u as CFURL, nil), let v = CGImageSourceCreateImageAtIndex(r, 0, nil) else { return false }
        return v.width == img.width && v.height == img.height
    }

    // MARK: Videos

    private static func hacerVideo(_ a: PHAsset, _ u: URL, _ c: Ajuste) async -> Bool {
        let o = PHVideoRequestOptions()
        o.version = .current
        o.deliveryMode = .highQualityFormat
        o.isNetworkAccessAllowed = false
        let av: AVAsset? = await withCheckedContinuation { k in
            PHImageManager.default().requestAVAsset(forVideo: a, options: o) { v, _, _ in k.resume(returning: v) }
        }
        guard let av, let dur = try? await av.load(.duration).seconds, dur > 0 else { return false }
        for codec in [AVVideoCodecType.hevc, .h264] {
            try? FileManager.default.removeItem(at: u)
            let par = Par()
            anota("video \(codec.rawValue)")
            let r = await conLimite(25 + dur * 3) { (try? await escribirVideo(av, u, c, codec, par)) == true }
            anota("video \(codec.rawValue) -> \(r.map(String.init) ?? "se atoró") lee \(par.lee?.status.rawValue ?? -1) pone \(par.pone?.status.rawValue ?? -1) \(par.pone?.error?.localizedDescription ?? "")")
            if r == nil { par.lee?.cancelReading() }
            guard r == true else { continue }
            // que abra, que dure lo mismo y que no haya perdido el sonido
            let n = AVURLAsset(url: u)
            guard let d2 = try? await n.load(.duration).seconds, abs(d2 - dur) < max(0.5, dur * 0.02),
                  let v2 = try? await n.loadTracks(withMediaType: .video), !v2.isEmpty,
                  let s1 = try? await av.loadTracks(withMediaType: .audio), let s2 = try? await n.loadTracks(withMediaType: .audio), s1.isEmpty == s2.isEmpty else { continue }
            let g = AVAssetImageGenerator(asset: n)
            guard (try? await g.image(at: CMTime(seconds: dur / 2, preferredTimescale: 600))) != nil else { continue }
            return true
        }
        return false
    }

    private static func escribirVideo(_ av: AVAsset, _ u: URL, _ c: Ajuste, _ codec: AVVideoCodecType, _ par: Par) async throws -> Bool {
        let vs = try await av.loadTracks(withMediaType: .video), ss = try await av.loadTracks(withMediaType: .audio)
        guard let vt = vs.first else { return false }
        // la composición lo pone derecho y pasa el HDR a color normal
        let k = try await AVMutableVideoComposition.videoComposition(withPropertiesOf: av)
        k.colorPrimaries = AVVideoColorPrimaries_ITU_R_709_2
        k.colorTransferFunction = AVVideoTransferFunction_ITU_R_709_2
        k.colorYCbCrMatrix = AVVideoYCbCrMatrix_ITU_R_709_2
        let fps = try await vt.load(.nominalFrameRate)
        if fps > 31 || k.frameDuration.seconds < 1.0 / 31 { k.frameDuration = CMTime(value: 1, timescale: 30) }
        let t = k.renderSize, f = min(1, 1920 / max(t.width, t.height))
        let w = Int((t.width * f / 2).rounded()) * 2, h = Int((t.height * f / 2).rounded()) * 2
        guard w > 0, h > 0 else { return false }
        let bits = max(800_000, Double(w * h) / 2_073_600 * c.mbps * 1e6 * (codec == .h264 ? 1.5 : 1))

        let lee = try AVAssetReader(asset: av), pone = try AVAssetWriter(outputURL: u, fileType: .mp4)
        par.lee = lee; par.pone = pone
        let vo = AVAssetReaderVideoCompositionOutput(videoTracks: vs, videoSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange])
        vo.videoComposition = k
        vo.alwaysCopiesSampleData = false
        let va: [String: Any] = [AVVideoCodecKey: codec, AVVideoWidthKey: w, AVVideoHeightKey: h, AVVideoScalingModeKey: AVVideoScalingModeResizeAspect,
                                 AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: Int(bits), AVVideoMaxKeyFrameIntervalDurationKey: 4]]
        guard lee.canAdd(vo), pone.canApply(outputSettings: va, forMediaType: .video) else { return false }
        lee.add(vo)
        let vi = AVAssetWriterInput(mediaType: .video, outputSettings: va)
        vi.expectsMediaDataInRealTime = false
        guard pone.canAdd(vi) else { return false }
        pone.add(vi)
        var pares: [(AVAssetReaderOutput, AVAssetWriterInput)] = [(vo, vi)]
        if !ss.isEmpty {
            let so = AVAssetReaderAudioMixOutput(audioTracks: ss, audioSettings: nil)
            let si = AVAssetWriterInput(mediaType: .audio, outputSettings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVNumberOfChannelsKey: 2, AVSampleRateKey: 44100, AVEncoderBitRateKey: 96000])
            si.expectsMediaDataInRealTime = false
            guard lee.canAdd(so), pone.canAdd(si) else { return false }
            lee.add(so); pone.add(si); pares.append((so, si))
        }
        pone.metadata = (try? await av.load(.metadata)) ?? []
        guard lee.startReading(), pone.startWriting() else { return false }
        pone.startSession(atSourceTime: .zero)
        await withTaskGroup(of: Void.self) { g in
            for (i, p) in pares.enumerated() {
                let cola = DispatchQueue(label: "ligera.\(i)"), salida = p.0, entra = p.1
                g.addTask {
                    await withCheckedContinuation { (s: CheckedContinuation<Void, Never>) in
                        let ya = Bandera()
                        entra.requestMediaDataWhenReady(on: cola) {
                            while !ya.v, entra.isReadyForMoreMediaData {
                                if let b = salida.copyNextSampleBuffer(), entra.append(b) { continue }
                                ya.v = true; entra.markAsFinished(); s.resume()
                            }
                        }
                    }
                }
            }
        }
        guard lee.status == .completed else { lee.cancelReading(); pone.cancelWriting(); return false }
        await pone.finishWriting()
        return pone.status == .completed
    }
}

private final class Par: @unchecked Sendable { var lee: AVAssetReader?; var pone: AVAssetWriter? }
private final class Bandera: @unchecked Sendable { var v = false }
