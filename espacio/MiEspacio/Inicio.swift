import Photos
import SwiftUI

struct Inicio: View {
    @EnvironmentObject var m: Modelo
    @State private var ruta: [Clase] = []

    var clases: [Clase] { Clase.allCases.filter { !m.sobrantes($0).isEmpty } }

    var body: some View {
        NavigationStack(path: $ruta) {
            ZStack(alignment: .bottom) {
                Tono.fondo.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 22) {
                        Anillo().padding(.top, 8)
                        estado
                        if m.permiso == .limited { limitado }
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                            ForEach(clases) { c in
                                NavigationLink(value: c) { Tarjeta(c: c) }.buttonStyle(.plain).accessibilityIdentifier("t-" + c.rawValue)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 120)
                }
                if !m.elegidas(.repetidas).isEmpty {
                    BotonBorrar(ids: m.elegidas(.repetidas), icono: "square.on.square", texto: "repetidas")
                }
            }
            .navigationTitle("Mi espacio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { Task { await m.buscar() } } label: { Image(systemName: "arrow.clockwise") }.disabled(m.trabajando)
                        .accessibilityLabel("Buscar otra vez")
                }
            }
            .navigationDestination(for: Clase.self) { Detalle(c: $0) }
        }
        .task { if m.fase == .quieto { await m.buscar() } }
        .sheet(isPresented: Binding(get: { m.liberado != nil }, set: { if !$0 { m.liberado = nil } })) {
            Listo(bytes: m.liberado ?? 0).presentationDetents([.height(430)]).presentationDragIndicator(.visible)
        }
        .alert("No se pudo borrar", isPresented: Binding(get: { m.error != nil }, set: { if !$0 { m.error = nil } })) { Button("OK") {} } message: { Text(m.error ?? "") }
    }

    @ViewBuilder var estado: some View {
        switch m.fase {
        case let .leyendo(a, t):
            VStack(spacing: 8) {
                ProgressView(value: t > 0 ? Double(a) / Double(t) : 0).tint(Tono.cian)
                HStack { Image(systemName: "photo.on.rectangle.angled"); Text(t > 0 ? "\(a) / \(t)" : "…").monospacedDigit() }
                    .font(.footnote.weight(.semibold)).foregroundColor(Tono.gris)
            }.padding(.horizontal, 30)
        case .comparando:
            HStack(spacing: 10) { ProgressView().tint(Tono.cian); Text("Comparando").foregroundColor(Tono.gris) }.font(.footnote.weight(.semibold))
        case .listo where m.recuperable > 0:
            Label(tamano(m.recuperable) + " por revisar", systemImage: "sparkles")
                .font(.headline).foregroundColor(Tono.cian)
                .padding(.horizontal, 18).padding(.vertical, 10)
                .background(Tono.cian.opacity(0.12), in: Capsule())
                .accessibilityIdentifier("listo")
        case .listo:
            Label("Todo limpio", systemImage: "checkmark.seal.fill").font(.headline).foregroundColor(Tono.verde).accessibilityIdentifier("listo")
        case .quieto: EmptyView()
        }
    }

    var limitado: some View {
        Button { abrirAjustes() } label: {
            HStack {
                Image(systemName: "eye.slash.fill")
                Text("Solo veo algunas fotos").fontWeight(.semibold)
                Spacer()
                Image(systemName: "gearshape.fill")
            }
            .foregroundColor(Tono.ambar).padding(14)
            .background(Tono.ambar.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
        }
    }
}

/// Lo usado en azul; en rosa, la parte que podrías recuperar
struct Anillo: View {
    @EnvironmentObject var m: Modelo

    var body: some View {
        let usado = m.disco.usado
        let rec = m.disco.total > 0 ? min(usado, Double(m.recuperable) / Double(m.disco.total)) : 0
        let visto = rec > 0 ? max(rec, 0.012) : 0
        ZStack {
            Circle().stroke(Tono.placa, lineWidth: 22)
            Circle().trim(from: 0, to: max(0, usado - visto))
                .stroke(AngularGradient(colors: [Tono.azul.opacity(0.55), Tono.azul, Tono.cian], center: .center, startAngle: .degrees(0), endAngle: .degrees(360 * max(0.01, usado))),
                        style: StrokeStyle(lineWidth: 22, lineCap: .round))
                .shadow(color: Tono.azul.opacity(0.55), radius: 12)
            if visto > 0 {
                Circle().trim(from: usado - visto, to: usado).stroke(Tono.rosa, style: StrokeStyle(lineWidth: 22, lineCap: .round))
                    .shadow(color: Tono.rosa.opacity(0.8), radius: 10)
            }
        }
        .rotationEffect(.degrees(-90))
        .overlay {
            VStack(spacing: 2) {
                Text(tamano(m.disco.libre)).font(.system(size: 40, weight: .bold, design: .rounded)).monospacedDigit()
                    .contentTransition(.numericText())
                Text("libres de " + tamano(m.disco.total)).font(.subheadline).foregroundColor(Tono.gris)
            }
        }
        .frame(width: 216, height: 216)
        .padding(14)
        .animation(.spring(response: 0.8), value: rec)
        .accessibilityElement(children: .combine)
    }
}

struct Tarjeta: View {
    @EnvironmentObject var m: Modelo
    let c: Clase

    var body: some View {
        let s = m.sobrantes(c)
        VStack(alignment: .leading, spacing: 10) {
            GeometryReader { g in
                let w = (g.size.width - 8) / 3
                HStack(spacing: 4) {
                    ForEach(0..<3, id: \.self) { i in
                        if i < s.count, let a = m.fotos[s[i]]?.asset {
                            Mini(asset: a, ancho: w, alto: 62).id(s[i])
                        } else {
                            Rectangle().fill(Color.white.opacity(0.04)).frame(width: w, height: 62)
                        }
                    }
                }
            }
            .frame(height: 62).clipShape(RoundedRectangle(cornerRadius: 12))
            HStack(spacing: 7) {
                Image(systemName: c.icono).foregroundColor(c.color)
                Text(c.nombre).fontWeight(.semibold).lineLimit(1).minimumScaleFactor(0.75)
            }.font(.subheadline)
            HStack(alignment: .firstTextBaseline) {
                Text(tamano(m.peso(s))).font(.system(size: 21, weight: .bold, design: .rounded))
                Spacer()
                Text("\(s.count)").font(.footnote.weight(.bold)).foregroundColor(c.color)
                    .padding(.horizontal, 8).padding(.vertical, 3).background(c.color.opacity(0.16), in: Capsule())
            }
        }
        .padding(12)
        .background(Tono.placa, in: RoundedRectangle(cornerRadius: 22))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

struct BotonBorrar: View {
    @EnvironmentObject var m: Modelo
    let ids: Set<String>
    let icono: String
    let texto: String
    @State private var ocupado = false

    var body: some View {
        Button {
            ocupado = true
            Task { await m.borrar(ids); ocupado = false }
        } label: {
            HStack(spacing: 10) {
                if ocupado { ProgressView().tint(.white) } else { Image(systemName: "trash.fill") }
                Text("Borrar \(ids.count) \(texto)").lineLimit(1).minimumScaleFactor(0.8)
                Spacer()
                Text(tamano(m.peso(ids))).monospacedDigit()
            }
            .font(.headline).foregroundColor(.white)
            .padding(.horizontal, 22).padding(.vertical, 18)
            .background(Tono.rosa, in: Capsule())
            .shadow(color: Tono.rosa.opacity(0.5), radius: 18, y: 6)
        }
        .disabled(ocupado || m.trabajando)
        .opacity(m.trabajando ? 0.5 : 1)
        .padding(.horizontal, 16).padding(.top, 26).padding(.bottom, 8)
        .background(LinearGradient(colors: [Tono.fondo.opacity(0), Tono.fondo], startPoint: .top, endPoint: .center).ignoresSafeArea())
        .accessibilityIdentifier("borrar")
    }
}

/// Lo borrado sigue ocupando hasta vaciar "Eliminado": solo tú lo puedes vaciar, desde Fotos
struct Listo: View {
    @EnvironmentObject var m: Modelo
    let bytes: Int64

    var body: some View {
        ZStack {
            Tono.placa.ignoresSafeArea()
            VStack(spacing: 18) {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 58)).foregroundColor(Tono.verde).shadow(color: Tono.verde.opacity(0.6), radius: 16)
                Text(tamano(bytes)).font(.system(size: 42, weight: .bold, design: .rounded)).accessibilityIdentifier("liberado")
                Text("Falta un paso para recuperar el espacio:").foregroundColor(Tono.gris)
                HStack(spacing: 10) {
                    paso("photo.on.rectangle", "Fotos"); flecha
                    paso("trash", "Eliminado"); flecha
                    paso("trash.slash.fill", "Eliminar todo")
                }
                Button {
                    if let u = URL(string: "photos-redirect://") { UIApplication.shared.open(u) }
                } label: {
                    Label("Abrir Fotos", systemImage: "arrow.up.forward.app.fill").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(Tono.azul, in: Capsule()).foregroundColor(.white)
                }
            }
            .padding(24)
        }
    }

    var flecha: some View { Image(systemName: "chevron.right").foregroundColor(Tono.gris).font(.footnote.weight(.bold)) }
    func paso(_ i: String, _ t: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: i).font(.title2).foregroundColor(Tono.cian).frame(height: 28)
            Text(t).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 12).background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
    }
}
