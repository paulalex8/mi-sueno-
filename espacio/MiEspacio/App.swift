import SwiftUI

@main
struct MiEspacioApp: App {
    @StateObject private var m = Modelo()
    @Environment(\.scenePhase) private var fase

    var body: some Scene {
        WindowGroup {
            Group {
                if m.permiso == .authorized || m.permiso == .limited { Inicio() } else { Permiso() }
            }
            .environmentObject(m)
            .preferredColorScheme(.dark)
            .tint(Tono.azul)
            .onChange(of: fase) { f in if f == .active { Task { await m.volver() } } }
        }
    }
}

enum Tono {
    static let fondo = Color(red: 0.016, green: 0.035, blue: 0.078)
    static let placa = Color(red: 0.045, green: 0.085, blue: 0.16)
    static let azul = Color(red: 0.12, green: 0.62, blue: 1)
    static let cian = Color(red: 0.44, green: 0.89, blue: 1)
    static let rosa = Color(red: 1, green: 0.25, blue: 0.5)
    static let verde = Color(red: 0.24, green: 0.96, blue: 0.65)
    static let ambar = Color(red: 1, green: 0.69, blue: 0.13)
    static let morado = Color(red: 0.68, green: 0.45, blue: 1)
    static let gris = Color(red: 0.55, green: 0.64, blue: 0.77)
}

extension Clase {
    var nombre: String {
        switch self {
        case .repetidas: return "Repetidas"
        case .parecidas: return "Parecidas"
        case .capturas: return "Capturas"
        case .videos: return "Videos pesados"
        case .grabaciones: return "Grabaciones"
        case .apps: return "WhatsApp y más"
        case .borrosas: return "Borrosas"
        }
    }
    var icono: String {
        switch self {
        case .repetidas: return "square.on.square"
        case .parecidas: return "square.stack.3d.down.right"
        case .capturas: return "iphone"
        case .videos: return "video.fill"
        case .grabaciones: return "record.circle"
        case .apps: return "bubble.left.and.bubble.right.fill"
        case .borrosas: return "drop.halffull"
        }
    }
    var color: Color {
        switch self {
        case .repetidas: return Tono.rosa
        case .parecidas: return Tono.morado
        case .capturas: return Tono.cian
        case .videos: return Tono.ambar
        case .grabaciones: return Tono.rosa
        case .apps: return Tono.verde
        case .borrosas: return Tono.gris
        }
    }
}

struct Permiso: View {
    @EnvironmentObject var m: Modelo
    var negado: Bool { m.permiso == .denied || m.permiso == .restricted }

    var body: some View {
        ZStack {
            Tono.fondo.ignoresSafeArea()
            VStack(spacing: 26) {
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: 26).stroke(Tono.cian.opacity(0.5), style: StrokeStyle(lineWidth: 4, dash: [10, 8]))
                        .frame(width: 130, height: 130).offset(x: 26, y: -26)
                    RoundedRectangle(cornerRadius: 26).fill(Tono.azul).frame(width: 130, height: 130).offset(x: -14, y: 14)
                        .shadow(color: Tono.azul.opacity(0.7), radius: 26)
                    Image(systemName: "sparkles").font(.system(size: 58, weight: .bold)).foregroundColor(.white).offset(x: -14, y: 14)
                }
                Text("Mi espacio").font(.system(size: 34, weight: .bold, design: .rounded))
                Text(negado ? "Dale acceso a todas tus fotos en Ajustes" : "Elige “Permitir acceso total”.\nTodo se revisa dentro de tu iPhone.")
                    .multilineTextAlignment(.center).foregroundColor(Tono.gris)
                Spacer()
                Button {
                    if negado { abrirAjustes() } else { Task { await m.pedirPermiso() } }
                } label: {
                    Label(negado ? "Abrir Ajustes" : "Empezar", systemImage: negado ? "gearshape.fill" : "sparkles")
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 18)
                        .background(Tono.azul, in: Capsule()).foregroundColor(.white)
                }
                .accessibilityIdentifier("empezar")
            }
            .padding(28)
        }
    }
}

@MainActor func abrirAjustes() {
    if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
}
