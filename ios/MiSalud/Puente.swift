import UIKit
import WebKit
import CoreLocation
import Network

/* la página y sus ajustes vienen de GitHub (Control.swift): se actualizan sin reinstalar la app */
var BASE: URL { Control.actual.base }
var VACIO: URL { Control.actual.vacio }

/// La página de Mi salud dentro de la app, conectada con lo que mide el iPhone
final class Puente: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    static let shared = Puente()

    private(set) var web: WKWebView?
    private var pendiente: (() -> Void)?
    private var ultimaCarga = Date.distantPast
    private var ultimaGeo = Date.distantPast

    /// La ubicación del GPS del iPhone se le da a la página (en todas sus ventanas), sin pedir permiso a cada rato
    static let geoJS = """
    (function(){
      if (window.__miSaludGeoListo) return; window.__miSaludGeoListo = 1;
      var subs = {}, id = 0, ultimo = null;
      function pos(p){ return { coords: { latitude: p.lat, longitude: p.lon, accuracy: p.acc, altitude: null, altitudeAccuracy: null, heading: null, speed: p.v >= 0 ? p.v : null }, timestamp: p.t }; }
      function dar(p){ ultimo = p; for (var k in subs) { try { subs[k](pos(p)); } catch (e) {} } }
      window.__miSaludGeo = function(p){ dar(p); var fs = document.querySelectorAll('iframe'); for (var i = 0; i < fs.length; i++) { try { fs[i].contentWindow.postMessage({ __miSaludGeo: p }, '*'); } catch (e) {} } };
      window.addEventListener('message', function(e){ if (e.data && e.data.__miSaludGeo) window.__miSaludGeo(e.data.__miSaludGeo); });
      var geo = {
        getCurrentPosition: function(ok){ if (ultimo) { setTimeout(function(){ ok(pos(ultimo)); }, 0); } else { var k = ++id; subs[k] = function(x){ delete subs[k]; ok(x); }; } },
        watchPosition: function(ok){ var k = ++id; subs[k] = ok; if (ultimo) setTimeout(function(){ ok(pos(ultimo)); }, 0); return k; },
        clearWatch: function(k){ delete subs[k]; }
      };
      try { Object.defineProperty(navigator, 'geolocation', { value: geo, configurable: true }); } catch (e) {}
    })();
    """

    func crear() -> WKWebView {
        if let w = web { return w }
        let c = WKWebViewConfiguration()
        c.applicationNameForUserAgent = "MiSaludApp/1.0"
        c.allowsInlineMediaPlayback = true
        c.websiteDataStore = .default()
        /* solo páginas de Mi salud (paulalex8.github.io): así iOS deja que la página guarde su copia y abra sin internet */
        c.limitsNavigationsToAppBoundDomains = true
        let u = WKUserContentController()
        u.add(self, name: "miSalud")
        u.addUserScript(WKUserScript(source: Puente.geoJS, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        c.userContentController = u
        let w = WKWebView(frame: .zero, configuration: c)
        let fondo = UIColor(red: 18 / 255, green: 10 / 255, blue: 34 / 255, alpha: 1)
        w.isOpaque = false
        w.backgroundColor = fondo
        w.scrollView.backgroundColor = fondo
        w.scrollView.contentInsetAdjustmentBehavior = .never
        w.navigationDelegate = self
        w.uiDelegate = self
        if #available(iOS 16.4, *) { w.isInspectable = true }
        web = w
        NotificationCenter.default.addObserver(self, selector: #selector(activa), name: UIApplication.didBecomeActiveNotification, object: nil)
        Rastreo.shared.alMoverse = { [weak self] l in self?.geo(l) }
        Rastreo.shared.alContar = { [weak self] n, m, su, t in self?.pasos(n, m, su, t) }
        Rastreo.shared.pasosEnVivo()
        sincronizar(forzar: true)
        Control.revisar(forzar: true) { [weak self] _ in self?.controlCambio() }
        vigilarRed()
        return w
    }

    // MARK: - Sin internet
    static let DOMINIO = "paulalex8.github.io"
    private let red = NWPathMonitor()
    private var sinRedMostrado = false

    /// Cuando vuelve el internet después de un aviso de "sin internet", carga la página de nuevo
    private func vigilarRed() {
        red.pathUpdateHandler = { [weak self] p in
            guard p.status == .satisfied else { return }
            DispatchQueue.main.async { if self?.sinRedMostrado == true { self?.sinRedMostrado = false; self?.sincronizar(forzar: true) } }
        }
        red.start(queue: DispatchQueue(label: "misalud.red"))
    }

    private static let sinRedHTML = """
    <!doctype html><html lang="es"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
    <body style="margin:0;height:100vh;display:flex;align-items:center;justify-content:center;background:#120a22;color:#fff;font:600 17px/1.4 -apple-system,system-ui;text-align:center">
    <div style="padding:24px"><div style="font-size:64px">📴</div><h2 style="margin:10px 0 6px">Sin internet</h2>
    <p style="opacity:.75;margin:0">Sigo midiendo tus pasos, tu ruta y tu sueño.<br>Abre Mi salud una vez con internet y después abrirá también sin internet.</p></div></body></html>
    """

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        let e = error as NSError
        guard e.domain == NSURLErrorDomain, [NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost, NSURLErrorTimedOut,
              NSURLErrorCannotFindHost, NSURLErrorCannotConnectToHost, NSURLErrorDNSLookupFailed, NSURLErrorDataNotAllowed].contains(e.code) else { return }
        sinRedMostrado = true
        webView.loadHTMLString(Puente.sinRedHTML, baseURL: URL(string: "https://" + Puente.DOMINIO + "/mi-sueno-/salud/sin-internet"))
    }

    @objc private func activa() {
        Motor.shared.revisar(forzar: true)
        Rastreo.shared.permisos()
        Rastreo.shared.pasosEnVivo()
        Rastreo.shared.pasosAhora()
        Control.revisar { [weak self] _ in self?.controlCambio() }
        if Date().timeIntervalSince(ultimaCarga) > Control.actual.recargaSeg { sincronizar(forzar: false) }
    }

    /// control.json cambió: aplica lo nuevo y recarga la página
    private func controlCambio() {
        Rastreo.shared.aplicarControl()
        sincronizar(forzar: true)
    }

    /// Le pasa a la página lo nuevo que midió el iPhone y la vuelve a cargar con todo al día
    func sincronizar(forzar: Bool) {
        let d = UserDefaults.standard
        let ahora = Date()
        let desde = (d.object(forKey: "ultimaSync") as? Date)?.addingTimeInterval(-3600) ?? ahora.addingTimeInterval(-10 * 86400)
        Rastreo.shared.exportar(desde: desde) { [weak self] txt in
            guard let self = self, let w = self.web else { return }
            let hayAlgo = txt.count > 20
            if !hayAlgo && !forzar { return }
            let permitidos = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
            let cod = txt.addingPercentEncoding(withAllowedCharacters: permitidos) ?? ""
            guard let url = URL(string: BASE.absoluteString + (hayAlgo ? "#h=" + cod : "")) else { return }
            self.ultimaCarga = ahora
            w.load(URLRequest(url: url))
            if hayAlgo { d.set(ahora, forKey: "ultimaSync") }
        }
    }

    /// Lo que motor.js le quiera decir a la página: window.__miSaludMotor(objeto)
    func aPagina(_ json: String) {
        guard let w = web, let d = json.data(using: .utf8), (try? JSONSerialization.jsonObject(with: d, options: .fragmentsAllowed)) != nil else { return }
        w.evaluateJavaScript("window.__miSaludMotor&&window.__miSaludMotor(" + json + ")", completionHandler: nil)
    }

    /// Los pasos de hoy en vivo para la página (solo con la app abierta en pantalla)
    private func pasos(_ n: Int, _ m: Double, _ su: Int, _ t: Date) {
        guard let w = web, UIApplication.shared.applicationState == .active else { return }
        let js = String(format: "window.__miSaludPasos&&window.__miSaludPasos({n:%d,d:%.1f,f:%d,t:%.0f})", n, m, su, t.timeIntervalSince1970 * 1000)
        w.evaluateJavaScript(js, completionHandler: nil)
    }

    private func geo(_ l: CLLocation) {
        guard let w = web, UIApplication.shared.applicationState == .active, Date().timeIntervalSince(ultimaGeo) >= 0.9 else { return }
        ultimaGeo = Date()
        let js = String(format: "window.__miSaludGeo&&window.__miSaludGeo({lat:%.7f,lon:%.7f,acc:%.1f,v:%.2f,t:%.0f})",
                        l.coordinate.latitude, l.coordinate.longitude, l.horizontalAccuracy, l.speed, l.timestamp.timeIntervalSince1970 * 1000)
        w.evaluateJavaScript(js, completionHandler: nil)
    }

    /// misalud://importar trae tus datos de Safari (copiados al portapapeles); misalud://actualizar vuelve a leer todo
    func abrir(_ url: URL) {
        guard url.scheme == "misalud", let w = web else { return }
        if url.host == "importar", let s = UIPasteboard.general.string, s.hasPrefix("MISALUD1:") {
            let json = String(s.dropFirst(9))
            guard let lit = try? JSONSerialization.data(withJSONObject: [json]), let litS = String(data: lit, encoding: .utf8) else { return }
            let js = "(function(){var d=JSON.parse(\(litS)[0]),n=0;for(var k in d){try{localStorage.setItem(k,d[k]);n++}catch(e){}}return n})()"
            pendiente = { [weak self] in
                w.evaluateJavaScript(js) { _, _ in
                    UIPasteboard.general.string = ""
                    UserDefaults.standard.removeObject(forKey: "ultimaSync") /* vuelve a mandar lo medido aquí encima de lo de Safari */
                    self?.sincronizar(forzar: true)
                }
            }
            w.load(URLRequest(url: VACIO))
        } else {
            sincronizar(forzar: true)
        }
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        if let d = message.body as? [String: Any], let m = d["motor"] { Motor.shared.dePagina(m) }
        if (message.body as? String) == "actualizar" {
            Control.revisar(forzar: true) { [weak self] _ in self?.controlCambio() }
            sincronizar(forzar: true)
        }
        /* el secreto de la sincronía en vivo: con él la app manda tu ubicación y tus pasos a la PC aunque esté en segundo plano */
        if let d = message.body as? [String: Any], let sec = d["sync"] as? String, sec.count >= 40, sec.count <= 120 {
            Envio.shared.configurar(secreto: sec)
        }
        /* la copia cifrada de tus datos para la PC: la sube la app (el buzón no acepta envíos directos de páginas web) */
        if let d = message.body as? [String: Any], let t = d["subir"] as? String, let datos = d["datos"] as? String,
           t.range(of: "^misueno-[a-z0-9]{8,40}-espejo$", options: .regularExpression) != nil,
           let url = URL(string: "https://ntfy.sh/" + t) {
            var r = URLRequest(url: url)
            r.httpMethod = "PUT"
            r.httpBody = datos.data(using: .utf8)
            r.setValue("espejo.json", forHTTPHeaderField: "Filename")
            r.setValue("MiSaludApp", forHTTPHeaderField: "User-Agent")
            r.timeoutInterval = 90
            URLSession.shared.dataTask(with: r) { [weak self] _, resp, _ in
                let c = (resp as? HTTPURLResponse)?.statusCode ?? 0
                DispatchQueue.main.async { self?.web?.evaluateJavaScript("window.__miSaludSubido&&window.__miSaludSubido(\(c))", completionHandler: nil) }
            }.resume()
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if let p = pendiente, webView.url?.path.hasSuffix("vacio.html") == true { pendiente = nil; p() }
        else { Rastreo.shared.pasosAhora() }
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let u = navigationAction.request.url, let s = u.scheme?.lowercased(), !["http", "https", "about", "blob", "data"].contains(s) {
            UIApplication.shared.open(u)
            decisionHandler(.cancel)
            return
        }
        /* otras páginas de internet se abren en Safari (dentro de la app solo va Mi salud) */
        if let u = navigationAction.request.url, let s = u.scheme?.lowercased(), s == "http" || s == "https",
           u.host?.lowercased() != Puente.DOMINIO {
            if navigationAction.targetFrame?.isMainFrame != false { UIApplication.shared.open(u) }
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let u = navigationAction.request.url { UIApplication.shared.open(u) }
        return nil
    }

    func webView(_ webView: WKWebView, requestDeviceOrientationAndMotionPermissionFor origin: WKSecurityOrigin, initiatedByFrame frame: WKFrameInfo, decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        decisionHandler(.grant)
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        guard let vc = Puente.arriba() else { completionHandler(); return }
        vc.present(a, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Cancelar", style: .cancel) { _ in completionHandler(false) })
        a.addAction(UIAlertAction(title: "Aceptar", style: .default) { _ in completionHandler(true) })
        guard let vc = Puente.arriba() else { completionHandler(false); return }
        vc.present(a, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
        let a = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
        a.addTextField { $0.text = defaultText }
        a.addAction(UIAlertAction(title: "Cancelar", style: .cancel) { _ in completionHandler(nil) })
        a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(a.textFields?.first?.text) })
        guard let vc = Puente.arriba() else { completionHandler(nil); return }
        vc.present(a, animated: true)
    }

    static func arriba() -> UIViewController? {
        let w = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }.first { $0.isKeyWindow }
        var v = w?.rootViewController
        while let p = v?.presentedViewController { v = p }
        return v
    }
}
