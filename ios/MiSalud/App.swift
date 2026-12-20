import SwiftUI
import WebKit

@main
struct MiSaludApp: App {
    @UIApplicationDelegateAdaptor(Arranque.self) var arranque

    var body: some Scene {
        WindowGroup {
            WebPantalla()
                .ignoresSafeArea(.container, edges: .bottom)
                .background(Color(red: 18 / 255, green: 10 / 255, blue: 34 / 255).ignoresSafeArea())
                .onOpenURL { Puente.shared.abrir($0) }
        }
    }
}

/// Arranca el rastreo en cuanto iOS abre la app, también cuando la despierta en segundo plano
final class Arranque: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        Rastreo.shared.iniciar()
        Motor.shared.iniciar()
        return true
    }
}

struct WebPantalla: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView { Puente.shared.crear() }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
