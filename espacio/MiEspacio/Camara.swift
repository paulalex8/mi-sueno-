import AVFoundation
import CoreImage
import CryptoKit
import Network
import UIKit

/// La cámara de tu iPhone, en vivo en tu PC. Solo mientras esta pantalla está abierta y a la vista:
/// iOS prende su punto verde, y si te sales o nadie mira, se cierra sola. Va cifrada con una clave nueva cada vez,
/// que solo tu PC puede leer (la deja en la carpeta de la app, a la que se entra con el iPhone emparejado).
@MainActor
final class Camara: UIViewController {
    nonisolated static let puerto: UInt16 = 47833
    private static weak var actual: Camara?

    private let ojo = Ojo()
    private var manda: Manda?
    private let vista = UIView(), letrero = UILabel(), punto = UIView(), cierra = UIButton(type: .system)
    private var capa: AVCaptureVideoPreviewLayer?
    private var ultimaVez = Date(), reloj: Timer?

    static func abre() {
        guard actual == nil, let v = Puente.arriba() else { return }
        let c = Camara()
        c.modalPresentationStyle = .fullScreen
        actual = c
        v.present(c, animated: false)
    }
    static func cierraTodo() { actual?.fin() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Puente.fondo
        vista.frame = view.bounds
        vista.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(vista)
        let pila = UIStackView(arrangedSubviews: [punto, letrero])
        pila.spacing = 9; pila.alignment = .center
        punto.backgroundColor = .systemOrange; punto.layer.cornerRadius = 5
        letrero.font = .systemFont(ofSize: 17, weight: .bold); letrero.textColor = .white; letrero.text = "Buscando tu PC"
        letrero.accessibilityIdentifier = "camara-estado"
        let fondo = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
        fondo.layer.cornerRadius = 20; fondo.clipsToBounds = true
        cierra.setImage(UIImage(systemName: "xmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 24, weight: .bold)), for: .normal)
        cierra.tintColor = .white; cierra.backgroundColor = UIColor(red: 1, green: 0.25, blue: 0.5, alpha: 1); cierra.layer.cornerRadius = 36
        cierra.accessibilityLabel = "Cerrar cámara"
        cierra.addAction(UIAction { [weak self] _ in self?.fin() }, for: .touchUpInside)
        for x in [pila, fondo, cierra] { x.translatesAutoresizingMaskIntoConstraints = false }
        view.addSubview(fondo); fondo.contentView.addSubview(pila); view.addSubview(cierra)
        NSLayoutConstraint.activate([
            punto.widthAnchor.constraint(equalToConstant: 10), punto.heightAnchor.constraint(equalToConstant: 10),
            fondo.centerXAnchor.constraint(equalTo: view.centerXAnchor), fondo.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 14), fondo.heightAnchor.constraint(equalToConstant: 40),
            pila.leadingAnchor.constraint(equalTo: fondo.contentView.leadingAnchor, constant: 16), pila.trailingAnchor.constraint(equalTo: fondo.contentView.trailingAnchor, constant: -16), pila.centerYAnchor.constraint(equalTo: fondo.contentView.centerYAnchor),
            cierra.centerXAnchor.constraint(equalTo: view.centerXAnchor), cierra.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -26), cierra.widthAnchor.constraint(equalToConstant: 72), cierra.heightAnchor.constraint(equalToConstant: 72)
        ])
        UIApplication.shared.isIdleTimerDisabled = true
        let n = NotificationCenter.default
        n.addObserver(self, selector: #selector(sale), name: UIApplication.didEnterBackgroundNotification, object: nil)
        n.addObserver(self, selector: #selector(gira), name: UIDevice.orientationDidChangeNotification, object: nil)
        UIDevice.current.beginGeneratingDeviceOrientationNotifications()
        reloj = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in Task { @MainActor in self?.revisa() } }
        Task { await prende() }
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    private func prende() async {
        #if !targetEnvironment(simulator)
        guard await AVCaptureDevice.requestAccess(for: .video) else { return di("Activa Cámara en Ajustes › Mi espacio", .systemRed) }
        #endif
        let m = Manda()
        manda = m
        m.cambio = { [weak self] viendo in Task { @MainActor in self?.mira(viendo) } }
        m.orden = { [weak self] o in Task { @MainActor in self?.haz(o) } }
        ojo.cuadro = { [weak m] pb in m?.cuadro(pb) }
        async let abierto = m.empieza()      // la cámara calienta mientras se abre el oído a tu PC
        ojo.prende()
        guard await abierto else { return di("No se pudo abrir", .systemRed) }
        if let s = ojo.sesion {
            let l = AVCaptureVideoPreviewLayer(session: s)
            l.videoGravity = .resizeAspectFill; l.frame = vista.bounds
            vista.layer.addSublayer(l); capa = l
        }
        gira()
    }

    private func di(_ t: String, _ c: UIColor) { letrero.text = t; punto.backgroundColor = c }
    private func mira(_ v: Bool) { ultimaVez = Date(); di(v ? "En vivo en tu PC" : "Buscando tu PC", v ? .systemGreen : .systemOrange) }
    private func revisa() { if manda?.viendo == true { ultimaVez = Date() } else if Date().timeIntervalSince(ultimaVez) > 90 { fin() } }

    private func haz(_ o: [String: Any]) {
        switch o["a"] as? String {
        case "voltear": ojo.voltea(); manda?.cuenta(ojo.estado())
        case "luz": ojo.luz(); manda?.cuenta(ojo.estado())
        case "acerca": ojo.acerca(o["v"] as? Double ?? 1); manda?.cuenta(ojo.estado())
        case "parar": fin()
        default: break
        }
    }

    @objc private func sale() { fin() }
    @objc private func gira() {
        let o: AVCaptureVideoOrientation?
        switch UIDevice.current.orientation {
        case .landscapeLeft: o = .landscapeRight
        case .landscapeRight: o = .landscapeLeft
        case .portraitUpsideDown: o = .portraitUpsideDown
        case .portrait: o = .portrait
        default: o = nil
        }
        ojo.orienta(o)
    }

    private func fin() {
        reloj?.invalidate(); reloj = nil
        ojo.apaga(); manda?.para(); manda = nil
        UIApplication.shared.isIdleTimerDisabled = false
        UIDevice.current.endGeneratingDeviceOrientationNotifications()
        NotificationCenter.default.removeObserver(self)
        Self.actual = nil
        dismiss(animated: false)
    }
}

/// La cámara misma. En el simulador no hay: dibuja un reloj, para poder probar lo demás
final class Ojo: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    private(set) var sesion: AVCaptureSession?
    var cuadro: ((CVPixelBuffer) -> Void)?
    private let cola = DispatchQueue(label: "ojo", qos: .userInitiated), sal = AVCaptureVideoDataOutput()
    private var frente = false, cam: AVCaptureDevice?, giro = AVCaptureVideoOrientation.portrait, reloj: DispatchSourceTimer?, n = 0

    func prende() {
        #if targetEnvironment(simulator)
        let t = DispatchSource.makeTimerSource(queue: cola)
        t.schedule(deadline: .now(), repeating: 1.0 / 20)
        t.setEventHandler { [weak self] in self?.dibuja() }
        t.resume(); reloj = t
        #else
        let s = AVCaptureSession()
        sesion = s
        sal.alwaysDiscardsLateVideoFrames = true
        sal.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange]
        sal.setSampleBufferDelegate(self, queue: cola)
        cola.async { s.beginConfiguration(); if s.canAddOutput(self.sal) { s.addOutput(self.sal) }; self.pon(); s.sessionPreset = [.hd4K3840x2160, .hd1920x1080, .hd1280x720].first { s.canSetSessionPreset($0) } ?? .high; s.commitConfiguration(); s.startRunning() }   // el preset se elige ya con la cámara puesta (si no, 1080p no entra)
        #endif
    }
    func apaga() { reloj?.cancel(); reloj = nil; cuadro = nil; let s = sesion; cola.async { if let c = self.cam, c.hasTorch { try? c.lockForConfiguration(); c.torchMode = .off; c.unlockForConfiguration() }; s?.stopRunning() } }

    private func pon() {
        guard let s = sesion, let d = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: frente ? .front : .back), let e = try? AVCaptureDeviceInput(device: d) else { return }
        s.inputs.forEach { s.removeInput($0) }
        if s.canAddInput(e) { s.addInput(e); cam = d }
        if (try? d.lockForConfiguration()) != nil { let f = CMTime(value: 1, timescale: 30); d.activeVideoMinFrameDuration = f; d.unlockForConfiguration() }
        derecha()
    }
    private func derecha() {
        guard let c = sal.connection(with: .video) else { return }
        if c.isVideoOrientationSupported { c.videoOrientation = giro }
        if c.isVideoMirroringSupported { c.automaticallyAdjustsVideoMirroring = false; c.isVideoMirrored = false }      // como te ven los demás, no como espejo
    }
    func voltea() { frente.toggle(); cola.sync { sesion?.beginConfiguration(); pon(); sesion?.commitConfiguration() } }
    func orienta(_ o: AVCaptureVideoOrientation?) { guard let o else { return }; cola.async { self.giro = o; self.derecha() } }
    func luz() { cola.sync { guard let c = cam, c.hasTorch, (try? c.lockForConfiguration()) != nil else { return }; c.torchMode = c.torchMode == .on ? .off : .on; c.unlockForConfiguration() } }
    func acerca(_ v: Double) { cola.sync { guard let c = cam, (try? c.lockForConfiguration()) != nil else { return }; c.videoZoomFactor = min(max(v, 1), min(8, c.maxAvailableVideoZoomFactor)); c.unlockForConfiguration() } }
    func estado() -> [String: Any] { ["frente": frente, "luz": cam?.torchMode == .on, "hayLuz": cam?.hasTorch ?? false, "acerca": Double(cam?.videoZoomFactor ?? 1)] }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        if let pb = CMSampleBufferGetImageBuffer(sampleBuffer) { cuadro?(pb) }
    }

    private func dibuja() {
        var pb: CVPixelBuffer?
        CVPixelBufferCreate(nil, 720, 1280, kCVPixelFormatType_32BGRA, [kCVPixelBufferCGBitmapContextCompatibilityKey: true, kCVPixelBufferIOSurfacePropertiesKey: [:]] as CFDictionary, &pb)
        guard let pb else { return }
        n += 1
        CVPixelBufferLockBaseAddress(pb, [])
        if let c = CGContext(data: CVPixelBufferGetBaseAddress(pb), width: 720, height: 1280, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(pb), space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) {
            c.setFillColor(frente ? UIColor.systemPurple.cgColor : UIColor.systemBlue.cgColor); c.fill(CGRect(x: 0, y: 0, width: 720, height: 1280))
            c.setFillColor(UIColor.white.cgColor); c.fill(CGRect(x: (n * 12) % 640, y: 560, width: 80, height: 160))
        }
        CVPixelBufferUnlockBaseAddress(pb, [])
        cuadro?(pb)
    }
}

/// Le manda los cuadros a tu PC. Cada mensaje: 4 bytes de largo y el contenido cifrado (ChaCha20-Poly1305) con su número de orden.
/// Tu PC contesta "ok" por cada cuadro: si tu Wi-Fi se atrasa, se saltan cuadros y baja la calidad en vez de acumular retraso.
final class Manda: @unchecked Sendable {
    var cambio: ((Bool) -> Void)?
    var orden: (([String: Any]) -> Void)?
    private let cola = DispatchQueue(label: "manda", qos: .userInitiated)
    private var oido: NWListener?, quien: Cliente?
    private let clave = SymmetricKey(size: .bits256), pinta = CIContext(options: [.cacheIntermediates: false])
    private let l = NSLock(); private var _viendo = false
    private(set) var viendo: Bool { get { l.lock(); defer { l.unlock() }; return _viendo } set { l.lock(); let c = _viendo != newValue; _viendo = newValue; l.unlock(); if c { cambio?(newValue) } } }
    private var calidad = 0.85, lado = 1800.0

    static var ficha: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("camara.json") }

    func empieza() async -> Bool {
        for p in [NWEndpoint.Port(rawValue: Camara.puerto)!, .any] { if await abre(p) { return true } }
        return false
    }

    private func abre(_ p: NWEndpoint.Port) async -> Bool {
        let t = NWProtocolTCP.Options()
        t.noDelay = true; t.enableKeepalive = true; t.keepaliveIdle = 5
        let q = NWParameters(tls: nil, tcp: t)
        q.allowLocalEndpointReuse = true; q.prohibitedInterfaceTypes = [.cellular]
        guard let o = try? NWListener(using: q, on: p) else { return false }
        o.newConnectionHandler = { [weak self] c in self?.llega(c) }
        let ok: Bool = await withCheckedContinuation { k in
            var ya = false
            o.stateUpdateHandler = { s in
                if ya { return }
                switch s { case .ready: ya = true; k.resume(returning: true); case .failed, .cancelled: ya = true; k.resume(returning: false); default: break }
            }
            o.start(queue: cola)
        }
        guard ok, let puerto = o.port?.rawValue else { o.cancel(); return false }
        oido = o
        let k = clave.withUnsafeBytes { Data($0).base64EncodedString() }
        let j = try? JSONSerialization.data(withJSONObject: ["k": k, "puerto": Int(puerto), "t": Date().timeIntervalSince1970])
        try? j?.write(to: Self.ficha, options: .atomic)
        return true
    }

    func para() {
        try? FileManager.default.removeItem(at: Self.ficha)      // la clave deja de servir
        cambio = nil; orden = nil
        cola.async { self.oido?.cancel(); self.oido = nil; self.quien?.c.cancel(); self.quien = nil }
    }

    private final class Cliente {
        let c: NWConnection, sal: SymmetricKey, entra: SymmetricKey
        var ida: UInt64 = 0, vuelta: UInt64 = 0, listo = false, vuelan: [Date] = []
        init(_ c: NWConnection, _ k: SymmetricKey, _ s: Data) {
            self.c = c
            sal = SymmetricKey(data: HMAC<SHA256>.authenticationCode(for: s + Data("s".utf8), using: k))
            entra = SymmetricKey(data: HMAC<SHA256>.authenticationCode(for: s + Data("c".utf8), using: k))
        }
        static func orden(_ n: UInt64) -> ChaChaPoly.Nonce { try! ChaChaPoly.Nonce(data: Data(count: 4) + withUnsafeBytes(of: n.bigEndian) { Data($0) }) }
        func manda(_ d: Data) {
            guard let x = try? ChaChaPoly.seal(d, using: sal, nonce: Self.orden(ida)).combined else { return }
            ida += 1
            c.send(content: withUnsafeBytes(of: UInt32(x.count).bigEndian) { Data($0) } + x, completion: .contentProcessed { _ in })
        }
    }

    private func llega(_ c: NWConnection) {
        let s = Data((0..<16).map { _ in UInt8.random(in: 0...255) }), q = Cliente(c, clave, s)
        c.stateUpdateHandler = { [weak self] e in
            switch e { case .failed, .cancelled: self?.sale(q); default: break }
        }
        c.start(queue: cola)
        c.send(content: Data("MIESPCM1".utf8) + s, completion: .contentProcessed { _ in })
        cola.asyncAfter(deadline: .now() + 5) { if !q.listo { c.cancel() } }      // quien no trae la clave, se va
        lee(q)
    }
    private func sale(_ q: Cliente) { if quien === q { quien = nil; viendo = false } }

    private func lee(_ q: Cliente) {
        q.c.receive(minimumIncompleteLength: 4, maximumLength: 4) { [weak self] d, _, _, e in
            guard let self, let d, d.count == 4, e == nil else { return q.c.cancel() }
            let n = Int(d.reduce(UInt32(0)) { $0 << 8 | UInt32($1) })
            guard n > 28, n < 4096 else { return q.c.cancel() }
            q.c.receive(minimumIncompleteLength: n, maximumLength: n) { [weak self] x, _, _, e in
                guard let self, let x, x.count == n, e == nil, let b = try? ChaChaPoly.SealedBox(combined: x), Data(b.nonce) == Data(Cliente.orden(q.vuelta)), let m = try? ChaChaPoly.open(b, using: q.entra) else { return q.c.cancel() }
                q.vuelta += 1
                self.dice(q, (try? JSONSerialization.jsonObject(with: m)) as? [String: Any] ?? [:])
                self.lee(q)
            }
        }
    }

    private func dice(_ q: Cliente, _ o: [String: Any]) {
        if !q.listo { q.listo = true; if let v = quien, v !== q { v.c.cancel() }; quien = q; viendo = true }
        if o["a"] as? String == "ok" {
            guard !q.vuelan.isEmpty else { return }
            let t = Date().timeIntervalSince(q.vuelan.removeFirst())
            if t > 0.22 { calidad = max(0.3, calidad - 0.06); if calidad < 0.42 { lado = max(640, lado - 160) } } else if t < 0.12 { calidad = min(0.92, calidad + 0.02); if calidad > 0.7 { lado = min(2160, lado + 120) } }
        } else { orden?(o) }
    }

    /// Lo que cambió (cámara de enfrente, luz…), para que los botones de la PC lo enseñen
    func cuenta(_ d: [String: Any]) { let j = (try? JSONSerialization.data(withJSONObject: d)) ?? Data(); cola.async { self.quien?.manda(Data("E".utf8) + j) } }

    func cuadro(_ pb: CVPixelBuffer) {
        cola.sync {
            guard let q = quien, q.listo else { return }
            if let v = q.vuelan.first, Date().timeIntervalSince(v) > 4 { return q.c.cancel() }      // tu PC dejó de contestar
            guard q.vuelan.count < 3 else { return }
            var i = CIImage(cvPixelBuffer: pb)
            let k = lado / max(i.extent.width, i.extent.height)
            if k < 0.98 { i = i.transformed(by: CGAffineTransform(scaleX: k, y: k)) }
            guard let j = pinta.jpegRepresentation(of: i, colorSpace: CGColorSpaceCreateDeviceRGB(), options: [CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String): calidad]) else { return }
            q.vuelan.append(Date())
            q.manda(Data("J".utf8) + j)
        }
    }
}
