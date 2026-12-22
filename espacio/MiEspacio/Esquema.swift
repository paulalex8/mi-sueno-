import Photos
import UIKit
import WebKit

/// Le da a la página lo único que puede leer: ella misma y las miniaturas de tus fotos. No sale a internet.
final class Esquema: NSObject, WKURLSchemeHandler {
    private var vivas = Set<ObjectIdentifier>()
    private let cola = DispatchQueue(label: "miniaturas", qos: .userInitiated, attributes: .concurrent)
    static let reglas = "default-src 'none'; img-src espacio: data: blob:; style-src 'unsafe-inline'; script-src 'unsafe-inline'; font-src data:; connect-src 'none'; frame-src 'none'; form-action 'none'; base-uri 'none'"

    func webView(_ webView: WKWebView, start t: WKURLSchemeTask) {
        let k = ObjectIdentifier(t as AnyObject)
        vivas.insert(k)
        guard let u = t.request.url else { return dar(t, k, nil, "") }
        switch u.host {
        case "app": dar(t, k, Pagina.shared.html, "text/html; charset=utf-8")
        case "foto", "grande":
            let grande = u.host == "grande"
            let lado = grande ? 1800 : min(900, max(60, Int(u.query?.replacingOccurrences(of: "l=", with: "") ?? "") ?? 300))
            let id = String(u.path.dropFirst())
            guard let a = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject else { return dar(t, k, nil, "") }
            let o = PHImageRequestOptions()
            o.isNetworkAccessAllowed = true
            o.deliveryMode = .highQualityFormat
            o.resizeMode = .fast
            PHImageManager.default().requestImage(for: a, targetSize: CGSize(width: lado, height: lado), contentMode: grande ? .aspectFit : .aspectFill, options: o) { [weak self] i, _ in
                self?.cola.async {
                    let d = i?.jpegData(compressionQuality: grande ? 0.85 : 0.72)
                    DispatchQueue.main.async { self?.dar(t, k, d, "image/jpeg") }
                }
            }
        default: dar(t, k, nil, "")
        }
    }

    func webView(_ webView: WKWebView, stop t: WKURLSchemeTask) { vivas.remove(ObjectIdentifier(t as AnyObject)) }

    private func dar(_ t: WKURLSchemeTask, _ k: ObjectIdentifier, _ d: Data?, _ tipo: String) {
        guard vivas.remove(k) != nil, let u = t.request.url else { return }
        guard let d else { t.didFailWithError(URLError(.fileDoesNotExist)); return }
        var h = ["Content-Type": tipo, "Content-Length": String(d.count)]
        if tipo.hasPrefix("text") { h["Content-Security-Policy"] = Self.reglas; h["Cache-Control"] = "no-store" } else { h["Cache-Control"] = "max-age=3600" }
        guard let r = HTTPURLResponse(url: u, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: h) else { return }
        t.didReceive(r)
        t.didReceive(d)
        t.didFinish()
    }
}
