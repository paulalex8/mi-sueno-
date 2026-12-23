import SwiftUI
import WebKit

/// La app instalada es solo la base: lee la fototeca, borra con tu permiso y enseña la página.
/// Todo lo que se ve (y cómo se ordena) vive en web/pagina.html y se actualiza solo desde GitHub, sin reinstalar.
@main
struct MiEspacioApp: App {
    var body: some Scene {
        WindowGroup {
            Pantalla()
                .ignoresSafeArea()
                .background(Color(uiColor: Puente.fondo).ignoresSafeArea())
                .preferredColorScheme(.dark)
                .onOpenURL { if $0.scheme == "miespacio", $0.host == "camara" { Puente.shared.camara() } }
        }
    }
}

struct Pantalla: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView { Puente.shared.crear() }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
