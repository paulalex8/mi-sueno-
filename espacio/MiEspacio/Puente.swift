import AVKit
import Photos
import UIKit
import UniformTypeIdentifiers
import UserNotifications
import WebKit

/// Lo que la página le puede pedir al iPhone. Si un día la página necesita algo que aquí no está, se sube `base` y ahí sí hay que instalar de nuevo.
@MainActor
final class Puente: NSObject, WKScriptMessageHandlerWithReply, WKNavigationDelegate, WKUIDelegate {
    static let shared = Puente()
    nonisolated static let base = 7
    nonisolated static let fondo = UIColor(red: 0.016, green: 0.035, blue: 0.078, alpha: 1)

    private var web: WKWebView?
    private let buscador = Buscador()
    private let vigia = Vigia()
    private let carpetas = Carpetas()
    private var enCurso: Task<String, Never>?
    private var ultimo: String?
    private var ultimaCfg = ""
    private var arranco = false
    private var pendiente = false
    private var intento = 0
    private var reloj: Timer?

    func crear() -> WKWebView {
        if let w = web { return w }
        let c = WKWebViewConfiguration()
        c.setURLSchemeHandler(Esquema(), forURLScheme: "espacio")
        c.allowsInlineMediaPlayback = true
        let u = WKUserContentController()
        u.addScriptMessageHandler(self, contentWorld: .page, name: "e")
        u.addUserScript(WKUserScript(source: "try{delete window.RTCPeerConnection;delete window.webkitRTCPeerConnection}catch(e){}", injectionTime: .atDocumentStart, forMainFrameOnly: false))
        c.userContentController = u
        let w = WKWebView(frame: .zero, configuration: c)
        w.isOpaque = false
        w.backgroundColor = Self.fondo
        w.scrollView.backgroundColor = Self.fondo
        w.scrollView.contentInsetAdjustmentBehavior = .never
        w.scrollView.showsVerticalScrollIndicator = false
        w.allowsBackForwardNavigationGestures = false
        w.navigationDelegate = self
        w.uiDelegate = self
        #if targetEnvironment(simulator)
        if #available(iOS 16.4, *) { w.isInspectable = true }
        #endif
        web = w
        #if targetEnvironment(simulator)
        if let r = ProcessInfo.processInfo.environment["ESPACIO_PC"], let u = Self.recado("pc.json") { try? r.write(to: u, atomically: true, encoding: .utf8) }
        #endif
        NotificationCenter.default.addObserver(self, selector: #selector(activa), name: UIApplication.didBecomeActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(duerme), name: UIApplication.didEnterBackgroundNotification, object: nil)
        Telefono.shared.vivas = { Self.vivas() }
        Telefono.shared.importa()
        Telefono.shared.trasReinicio()
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.environment["ESPACIO_ECO"] != nil, let u = Self.recado("eco.txt") { try? Eco.shared.claves.conf.write(to: u, atomically: true, encoding: .utf8); Eco.shared.prende() }
        if ProcessInfo.processInfo.environment["ESPACIO_CAMARA"] != nil { DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self.camara() } }
        #endif
        reloj = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { [weak self] _ in Task { @MainActor in self?.actualizar(cada: 300) } }
        // Candado: la página no puede mandar nada a internet, ni aunque una versión futura lo intentara
        let reglas = #"[{"trigger":{"url-filter":"^http"},"action":{"type":"block"}},{"trigger":{"url-filter":"^ws"},"action":{"type":"block"}},{"trigger":{"url-filter":"^ftp"},"action":{"type":"block"}}]"#
        WKContentRuleListStore.default().compileContentRuleList(forIdentifier: "sin-internet", encodedContentRuleList: reglas) { [weak self] l, _ in
            Task { @MainActor in
                if let l { u.add(l) }
                self?.cargar()
            }
        }
        return w
    }

    // MARK: Página

    private func cargar() {
        guard let w = web, let u = URL(string: "espacio://app/?v=\(Pagina.shared.version)") else { return }
        arranco = false
        pendiente = false
        intento += 1
        let este = intento
        w.load(URLRequest(url: u))
        DispatchQueue.main.asyncAfter(deadline: .now() + 12) { [weak self] in
            guard let self, este == self.intento, !self.arranco, UIApplication.shared.applicationState == .active else { return }
            if Pagina.shared.fallo() { self.cargar() }
        }
    }

    private func actualizar(cada seg: TimeInterval) {
        guard UIApplication.shared.applicationState == .active else { return }
        if pendiente { return ponerNueva() }
        Pagina.shared.revisar(cada: seg) { [weak self] hay in
            if hay { self?.pendiente = true; self?.ponerNueva() }
        }
    }

    /// Cambia a la versión nueva sola, salvo que estés a media selección: entonces espera
    private func ponerNueva() {
        guard let w = web else { return }
        w.evaluateJavaScript("!!(window.__ocupada&&window.__ocupada())") { [weak self] r, _ in
            if (r as? Bool) != true { self?.cargar() }
        }
    }

    @objc private func duerme() { Telefono.shared.suelta() }

    /// Tu PC pide la cámara (abriendo miespacio://camara). Al arrancar en frío puede que la pantalla todavía no esté
    func camara(_ v: Int = 0) {
        if Self.arriba() != nil { return Camara.abre() }
        if v < 20 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { self.camara(v + 1) } }
    }

    /// Todo lo que Fotos enseña ahora mismo, para nunca borrar un archivo de una foto viva
    nonisolated private static func vivas() -> Set<String> {
        let o = PHFetchOptions()
        o.includeHiddenAssets = true
        o.includeAllBurstAssets = true
        var s = Set<String>()
        PHAsset.fetchAssets(with: o).enumerateObjects { a, _, _ in for r in archivos(a) { s.insert(Telefono.raiz(r)) } }
        return s
    }

    @objc private func activa() {
        actualizar(cada: 60)
        Telefono.shared.importa()
        avisar("volver", ["cambio": vigia.cambio])
    }

    private func avisar(_ que: String, _ d: [String: Any]) {
        guard arranco, let j = try? JSONSerialization.data(withJSONObject: d), let s = String(data: j, encoding: .utf8) else { return }
        web?.evaluateJavaScript("window.__e&&window.__e('\(que)',\(s))", completionHandler: nil)
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        navigationAction.request.url?.scheme == "espacio" ? .allow : .cancel
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { cargar() }

    // MARK: Lo que pide la página

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) async -> (Any?, String?) {
        guard message.frameInfo.isMainFrame, message.frameInfo.request.url?.scheme == "espacio",
              let d = message.body as? [String: Any], let q = d["q"] as? String else { return (nil, "no") }
        let ids = d["ids"] as? [String] ?? []
        switch q {
        case "lista": arranco = true; return (true, nil)
        case "estado": return (estado(), nil)
        case "permiso":
            _ = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
            return (estado(), nil)
        case "buscar": return (await buscar(d["cfg"] as? [String: Any] ?? [:], forzar: d["forzar"] as? Bool ?? false), nil)
        case "borrar": return (await borrar(ids), nil)
        case "optimizar": return (await optimizar(ids, d["quita"] as? [String] ?? [], d["cfg"] as? [String: Any] ?? [:]), nil)
        case "favorito":
            let si = d["si"] as? Bool ?? true
            return (await cambiar { for a in Self.assets(ids) { PHAssetChangeRequest(for: a).isFavorite = si } }, nil)
        case "album": return (await album(ids, d["nombre"] as? String ?? "Mi espacio"), nil)
        case "ver": await ver(ids.first ?? ""); return (true, nil)
        case "abrir":
            // solo estos sitios: la página no puede abrir enlaces que ella invente
            let sitios = ["fotos": ["photos-navigation://album?name=recently-deleted", "photos-redirect://"], "ajustes": [UIApplication.openSettingsURLString], "archivos": ["shareddocuments://"],
                          "almacen": ["App-prefs:General&path=STORAGE_MGMT", "App-prefs:root=General&path=STORAGE_MGMT", "App-prefs:"],
                          "siri": ["App-prefs:SIRI", "App-prefs:root=SIRI", "App-prefs:"], "wab": ["whatsapp-smb://", "whatsapp://"], "whatsapp": ["whatsapp://"], "telegram": ["tg://"], "altstore": ["altstore://"],
                          "vpn": ["App-prefs:General&path=VPN", "App-prefs:VPN", "App-prefs:"], "vpntienda": ["itms-apps://apps.apple.com/app/id1441195209", "https://apps.apple.com/app/id1441195209"],
                          "desarrollador": ["App-prefs:Privacy&path=DEVELOPER_MODE", "App-prefs:root=Privacy&path=DEVELOPER_MODE", "App-prefs:Privacy", "App-prefs:"]]
            for s in sitios[d["a"] as? String ?? ""] ?? [] {
                if let u = URL(string: s), await UIApplication.shared.open(u) { return (true, nil) }
            }
            return (false, nil)
        case "icloud": return (await icloud(), nil)
        case "vibrar":
            switch d["t"] as? String {
            case "exito": UINotificationFeedbackGenerator().notificationOccurred(.success)
            case "aviso": UINotificationFeedbackGenerator().notificationOccurred(.warning)
            case "fuerte": UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            default: UISelectionFeedbackGenerator().selectionChanged()
            }
            return (true, nil)
        case "guardar":
            guard let k = d["k"] as? String, k.count < 60 else { return (false, nil) }
            UserDefaults.standard.set(d["v"] as? String, forKey: "p." + k)
            return (true, nil)
        case "leer": return (UserDefaults.standard.string(forKey: "p." + (d["k"] as? String ?? "")) ?? NSNull(), nil)
        // Recados con la PC: ella deja aquí lo que mide (cuánto pesa cada app) y lee si le pediste medir
        case "archivo":
            guard let u = Self.recado(d["n"]) else { return (nil, "nombre") }
            return ((try? String(contentsOf: u, encoding: .utf8)) ?? NSNull(), nil)
        case "apunta":
            guard let u = Self.recado(d["n"]), let v = d["v"] as? String, v.utf8.count < 1_000_000 else { return (false, nil) }
            return ((try? v.write(to: u, atomically: true, encoding: .utf8)) != nil, nil)
        // Sin PC: lo mismo que hace ella, pero lo hace el iPhone hablando consigo mismo
        case "solo":
            let t = Telefono.shared
            switch d["h"] as? String ?? "" {
            case "empareja": Emparejador.shared.empieza(); return (Emparejador.shared.estado(), nil)
            case "cancela": Emparejador.shared.para(); return (true, nil)
            case "emparejando": return (Emparejador.shared.estado(), nil)
            case "olvida": t.pon(llave: nil); return (true, nil)
            case "puerta": return (await puerta(), nil)
            case let h: return (t.toma(h, d["d"] as? [String: Any] ?? [:]), nil)
            }
        case "camara": Camara.abre(); return (true, nil)
        case "recordar": return (await recordar(d), nil)
        case "actualizar": Pagina.shared.revisar(cada: 0) { [weak self] hay in if hay { self?.cargar() } }; return (true, nil)
        default: return (nil, "no conozco " + q)
        }
    }

    /// Le pasa a WireGuard la conexión de tu iPhone consigo mismo. Nace aquí y solo sirve dentro de este iPhone
    private func puerta() async -> Bool {
        guard let a = Self.arriba() else { return false }
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("MiEspacio.conf")
        guard (try? Eco.shared.claves.conf.write(to: u, atomically: true, encoding: .utf8)) != nil else { return false }
        let v = UIActivityViewController(activityItems: [u], applicationActivities: nil)
        v.excludedActivityTypes = [.airDrop, .message, .mail, .copyToPasteboard, .print, .assignToContact, .addToReadingList]
        let ok = await withCheckedContinuation { (c: CheckedContinuation<Bool, Never>) in
            var ya = false
            v.completionWithItemsHandler = { _, si, _, _ in if !ya { ya = true; c.resume(returning: si) } }
            a.present(v, animated: true)
        }
        if ok { UserDefaults.standard.set(true, forKey: "puerta") }
        DispatchQueue.main.asyncAfter(deadline: .now() + 60) { try? FileManager.default.removeItem(at: u) }
        return ok
    }

    private static func recado(_ n: Any?) -> URL? {
        guard let n = n as? String, n.range(of: "^[a-z0-9-]{1,40}\\.(json|txt)$", options: .regularExpression) != nil else { return nil }
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(n)
    }

    private func estado() -> [String: Any] {
        let p: String
        switch PHPhotoLibrary.authorizationStatus(for: .readWrite) {
        case .authorized: p = "todo"
        case .limited: p = "algunas"
        case .notDetermined: p = "falta"
        default: p = "no"
        }
        let u = URL(fileURLWithPath: NSHomeDirectory())
        let v = try? u.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey])
        var libre = v?.volumeAvailableCapacityForImportantUsage ?? 0
        if libre == 0 { libre = Int64(v?.volumeAvailableCapacity ?? 0) }
        var prueba = false
        #if targetEnvironment(simulator)
        prueba = true
        #endif
        return ["permiso": p, "total": v?.volumeTotalCapacity ?? 0, "libre": libre, "base": Self.base, "version": Pagina.shared.version, "ios": UIDevice.current.systemVersion, "prueba": prueba, "solo": Telefono.shared.estado()]
    }

    private func buscar(_ cfg: [String: Any], forzar: Bool) async -> String {
        if let t = enCurso { return await t.value }
        let firma = (try? JSONSerialization.data(withJSONObject: cfg, options: .sortedKeys)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
        if !forzar, !vigia.cambio, firma == ultimaCfg, let u = ultimo { return u }
        guard [.authorized, .limited].contains(PHPhotoLibrary.authorizationStatus(for: .readWrite)) else { return "null" }
        vigia.empezar()
        UIApplication.shared.isIdleTimerDisabled = true
        let fondo = UIApplication.shared.beginBackgroundTask()
        let b = buscador
        let t = Task<String, Never> {
            await withCheckedContinuation { c in
                DispatchQueue.global(qos: .userInitiated).async {
                    let r = b.buscar(Cfg(cfg)) { p in
                        Task { @MainActor in
                            switch p {
                            case let .leyendo(a, t): self.avisar("avance", ["a": a, "t": t])
                            case .comparando: self.avisar("avance", ["a": -1, "t": -1])
                            }
                        }
                    }
                    c.resume(returning: r)
                }
            }
        }
        enCurso = t
        let r = await t.value
        enCurso = nil
        ultimo = r
        ultimaCfg = firma
        #if targetEnvironment(simulator)
        if let r1 = ProcessInfo.processInfo.environment["ESPACIO_VOLCAR"] { try? r.write(toFile: r1, atomically: true, encoding: .utf8) }
        #endif
        UIApplication.shared.isIdleTimerDisabled = false
        UIApplication.shared.endBackgroundTask(fondo)
        return r
    }

    private static func assets(_ ids: [String]) -> [PHAsset] {
        var r: [PHAsset] = []
        PHAsset.fetchAssets(withLocalIdentifiers: ids, options: nil).enumerateObjects { a, _, _ in r.append(a) }
        return r
    }

    private func cambiar(_ f: @escaping () -> Void) async -> [String: Any] {
        do { try await PHPhotoLibrary.shared().performChanges(f); return ["ok": true] } catch {
            let no = (error as NSError).code == PHPhotosError.Code.userCancelled.rawValue
            return no ? ["ok": false, "cancelado": true] : ["ok": false, "error": error.localizedDescription]
        }
    }

    /// iOS siempre pregunta antes de borrar, y lo borrado se queda 30 días en "Eliminado"
    private func borrar(_ ids: [String]) async -> [String: Any] {
        let a = Self.assets(ids)
        guard !a.isEmpty else { return ["ok": false, "error": "Ya no están"] }
        // antes de borrarlas: en qué archivos viven, para que tu PC pueda vaciar justo esas de la papelera
        let rutas = a.map { [$0.localIdentifier, Self.archivos($0)] as [Any] }
        var r = await cambiar { PHAssetChangeRequest.deleteAssets(a as NSArray) }
        r["n"] = a.count
        if r["ok"] as? Bool == true { r["rutas"] = rutas.filter { !(($0[1] as? [String]) ?? []).isEmpty } }
        return r
    }

    /// Hace ligeras las que te quedas y quita lo que sobra, todo en un solo permiso de iOS.
    /// Si dices que no, o si algo falla, la fototeca se queda exactamente como estaba.
    private func optimizar(_ ids: [String], _ quita: [String], _ cfg: [String: Any]) async -> [String: Any] {
        let c = Encogedor.Ajuste(cfg), van = Self.assets(ids).filter { $0.canPerform(.delete) && !$0.isFavorite }, sobra = Self.assets(quita)
        UIApplication.shared.isIdleTimerDisabled = true
        let fondo = UIApplication.shared.beginBackgroundTask()
        defer { UIApplication.shared.isIdleTimerDisabled = false; UIApplication.shared.endBackgroundTask(fondo); Encogedor.limpiar() }
        Encogedor.limpiar()
        var l: [Encogedor.Nueva] = [], iguales: [String] = [], lleno = false
        for (i, a) in van.enumerated() {
            let libre = (try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: [.volumeAvailableCapacityKey]))?.volumeAvailableCapacity ?? 0
            if libre < 300_000_000 { lleno = true; break }      // las que falten se hacen en la siguiente vuelta
            if let n = await Encogedor.una(a, c) { l.append(n) } else { iguales.append(a.localIdentifier) }
            avisar("ligera", ["a": i + 1, "t": van.count])
        }
        let todas = l.map(\.a) + sobra
        guard !todas.isEmpty else { return ["ok": true, "n": 0, "iguales": iguales, "cambiadas": [String](), "nuevas": [String](), "rutas": [Any](), "ahorro": 0, "lleno": lleno] }
        let rutas = todas.map { [$0.localIdentifier, Self.archivos($0)] as [Any] }
        let albumes = l.map { n -> [PHAssetCollection] in
            var r: [PHAssetCollection] = []
            PHAssetCollection.fetchAssetCollectionsContaining(n.a, with: .album, options: nil).enumerateObjects { x, _, _ in if x.canPerform(.addContent) { r.append(x) } }
            return r
        }
        let nuevas = Lista()
        var r = await cambiar {
            nuevas.l = []
            for (n, al) in zip(l, albumes) {
                let q = PHAssetCreationRequest.forAsset(), o = PHAssetResourceCreationOptions()
                o.originalFilename = n.nombre
                q.addResource(with: n.a.mediaType == .video ? .video : .photo, fileURL: n.u, options: o)
                q.creationDate = n.a.creationDate
                q.location = n.a.location
                q.isHidden = n.a.isHidden
                if let p = q.placeholderForCreatedAsset {
                    nuevas.l.append(p.localIdentifier)
                    for x in al { PHAssetCollectionChangeRequest(for: x)?.addAssets([p] as NSArray) }
                }
            }
            PHAssetChangeRequest.deleteAssets(todas as NSArray)
        }
        r["n"] = todas.count
        r["iguales"] = iguales
        r["lleno"] = lleno
        if r["ok"] as? Bool == true {
            r["cambiadas"] = l.map(\.a.localIdentifier)
            r["nuevas"] = nuevas.l
            r["ahorro"] = l.reduce(Int64(0)) { $0 + $1.antes - $1.ahora }
            r["rutas"] = rutas.filter { !(($0[1] as? [String]) ?? []).isEmpty }
        }
        return r
    }

    nonisolated private static func archivos(_ a: PHAsset) -> [String] {
        func dato(_ k: String) -> String? { a.responds(to: NSSelectorFromString(k)) ? a.value(forKey: k) as? String : nil }
        guard let d = dato("directory"), let f = dato("filename"), d.hasPrefix("DCIM/"), !f.isEmpty else { return [] }
        let raiz = d + "/" + (f as NSString).deletingPathExtension
        var l = [d + "/" + f]
        if a.mediaSubtypes.contains(.photoLive) { l.append(raiz + ".MOV") }
        if a.hasAdjustments { l.append(raiz + ".AAE") }
        return l
    }

    private func album(_ ids: [String], _ nombre: String) async -> [String: Any] {
        let o = PHFetchOptions()
        o.predicate = NSPredicate(format: "localizedTitle = %@", nombre)
        let ya = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .albumRegular, options: o).firstObject
        let a = Self.assets(ids) as NSArray
        return await cambiar {
            let r = ya.flatMap { PHAssetCollectionChangeRequest(for: $0) } ?? PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: nombre)
            r.addAssets(a)
        }
    }

    private func ver(_ id: String) async {
        guard let a = Self.assets([id]).first, a.mediaType == .video else { return }
        let o = PHVideoRequestOptions()
        o.isNetworkAccessAllowed = true
        let item: AVPlayerItem? = await withCheckedContinuation { c in
            PHImageManager.default().requestPlayerItem(forVideo: a, options: o) { i, _ in c.resume(returning: i) }
        }
        guard let item, let vc = Self.arriba() else { return }
        let p = AVPlayerViewController()
        p.player = AVPlayer(playerItem: item)
        vc.present(p, animated: true) { p.player?.play() }
    }

    /// iCloud Drive: quita la copia que ocupa el iPhone. El archivo sigue en la nube y se baja solo al abrirlo
    private func icloud() async -> [String: Any] {
        guard let u = await carpetas.elegir() else { return ["ok": false, "cancelado": true] }
        let r = await Task.detached(priority: .userInitiated) { Carpetas.quitarCopias(u) }.value
        return ["ok": r.n > 0, "n": r.n, "b": r.b, "nube": r.nube, "e": r.e]
    }

    /// Recordatorio en el iPhone, por ejemplo "toca limpiar" cada mes
    private func recordar(_ d: [String: Any]) async -> Bool {
        let n = UNUserNotificationCenter.current()
        let id = "p." + (d["id"] as? String ?? "aviso")
        n.removePendingNotificationRequests(withIdentifiers: [id])
        guard let seg = d["seg"] as? Double, seg >= 60 else { return true }
        guard (try? await n.requestAuthorization(options: [.alert, .sound])) == true else { return false }
        let c = UNMutableNotificationContent()
        c.title = d["titulo"] as? String ?? "Mi espacio"
        c.body = d["texto"] as? String ?? ""
        c.sound = .default
        let t = UNTimeIntervalNotificationTrigger(timeInterval: seg, repeats: d["repetir"] as? Bool ?? false)
        return (try? await n.add(UNNotificationRequest(identifier: id, content: c, trigger: t))) != nil
    }

    static func arriba() -> UIViewController? {
        let w = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }.first { $0.isKeyWindow }
        var v = w?.rootViewController
        while let p = v?.presentedViewController { v = p }
        return v
    }
}

/// El selector de Archivos: tú eliges la carpeta, la app solo ve esa
@MainActor
final class Carpetas: NSObject, UIDocumentPickerDelegate, UIAdaptivePresentationControllerDelegate {
    private var sigue: CheckedContinuation<URL?, Never>?

    func elegir() async -> URL? {
        guard sigue == nil, let vc = Puente.arriba() else { return nil }
        return await withCheckedContinuation { c in
            sigue = c
            let p = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
            p.delegate = self
            p.presentationController?.delegate = self      // cerrarlo arrastrando también es cancelar
            vc.present(p, animated: true)
        }
    }

    private func fin(_ u: URL?) { let s = sigue; sigue = nil; s?.resume(returning: u) }
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) { fin(urls.first) }
    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { fin(nil) }
    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) { fin(nil) }

    /// Solo toca archivos que ya están completos en iCloud; nunca borra nada
    nonisolated static func quitarCopias(_ u: URL) -> (n: Int, b: Int, nube: Int, e: String) {
        let si = u.startAccessingSecurityScopedResource()
        defer { if si { u.stopAccessingSecurityScopedResource() } }
        let k: Set<URLResourceKey> = [.isRegularFileKey, .isUbiquitousItemKey, .totalFileAllocatedSizeKey, .ubiquitousItemDownloadingStatusKey, .ubiquitousItemIsUploadedKey]
        let fm = FileManager.default
        var n = 0, b = 0, nube = 0, e = ""
        guard let l = fm.enumerator(at: u, includingPropertiesForKeys: Array(k)) else { return (0, 0, 0, "") }
        while let f = l.nextObject() as? URL {
            guard let v = try? f.resourceValues(forKeys: k), v.isRegularFile == true, v.isUbiquitousItem == true, v.ubiquitousItemIsUploaded == true,
                  v.ubiquitousItemDownloadingStatus == .current, let t = v.totalFileAllocatedSize, t > 0 else { continue }
            nube += 1
            do { try fm.evictUbiquitousItem(at: f); n += 1; b += t } catch let x { e = x.localizedDescription }
        }
        return (n, b, nube, e)
    }
}

final class Lista: @unchecked Sendable { var l: [String] = [] }

/// Se entera de si agregaste o quitaste fotos mientras tanto
final class Vigia: NSObject, PHPhotoLibraryChangeObserver, @unchecked Sendable {
    private let c = NSLock()
    private var hay = false
    private var puesto = false
    var cambio: Bool { c.lock(); defer { c.unlock() }; return hay }

    func empezar() {
        c.lock(); hay = false; let ya = puesto; puesto = true; c.unlock()
        if !ya { PHPhotoLibrary.shared().register(self) }
    }

    func photoLibraryDidChange(_ changeInstance: PHChange) { c.lock(); hay = true; c.unlock() }
}
