import AVKit
import Photos
import SwiftUI

struct Detalle: View {
    @EnvironmentObject var m: Modelo
    @Environment(\.dismiss) private var cerrar
    let c: Clase
    @State private var viendo: Visto?

    var ids: [String] { (m.grupos[c] ?? []).flatMap(\.ids) }

    var body: some View {
        ZStack(alignment: .bottom) {
            Tono.fondo.ignoresSafeArea()
            ScrollView {
                filtros.padding(.horizontal, 12).padding(.top, 6)
                if c.porGrupos { montones } else { cuadricula }
            }
            if !m.elegidas(c).isEmpty { BotonBorrar(ids: m.elegidas(c), icono: c.icono, texto: "") }
        }
        .navigationTitle(c.nombre)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $viendo) { v in Visor(c: c, id: v.id) }
        .onChange(of: ids.isEmpty) { if $0 { cerrar() } }
    }

    // Un toque para elegir muchas de golpe
    var filtros: some View {
        HStack(spacing: 8) {
            if c.porGrupos {
                filtro("Dejar solo la mejor", "star.fill", m.sobrantes(c).filter { m.fotos[$0]?.asset.isFavorite == false })
            } else {
                filtro("Todas", "checkmark.circle.fill", ids)
                let mes = viejas(30), ano = viejas(365)
                if mes.count < ids.count { filtro("+1 mes", "clock", mes) }
                if ano.count < mes.count { filtro("+1 año", "clock.arrow.circlepath", ano) }
            }
            Spacer(minLength: 0)
        }
    }

    func viejas(_ dias: Double) -> [String] {
        let f = Date(timeIntervalSinceNow: -dias * 86400)
        return ids.filter { (m.fotos[$0]?.asset.creationDate ?? .distantFuture) < f }
    }

    @ViewBuilder func filtro(_ t: String, _ i: String, _ l: [String]) -> some View {
        if !l.isEmpty {
            let puesto = m.elegidas(c) == Set(l)
            Button { m.elegir(c, l) } label: {
                Label(t, systemImage: i).font(.footnote.weight(.semibold)).padding(.horizontal, 13).padding(.vertical, 9)
                    .background(puesto ? c.color : c.color.opacity(0.15), in: Capsule())
                    .foregroundColor(puesto ? Tono.fondo : c.color)
            }
            .accessibilityIdentifier("f-" + t)
        }
    }

    var montones: some View {
        LazyVStack(spacing: 12) {
            ForEach(m.grupos[c] ?? []) { g in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(g.ids, id: \.self) { id in celda(id, 128, 160, mejor: id == g.mejor) }
                    }.padding(10)
                }
                .background(Tono.placa, in: RoundedRectangle(cornerRadius: 22))
                // Aviso ámbar si ibas a borrar todas las copias
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(Tono.ambar, lineWidth: g.ids.allSatisfy { m.elegidas(c).contains($0) } ? 3 : 0))
            }
        }
        .padding(.horizontal, 12).padding(.top, 6).padding(.bottom, 120)
    }

    var cuadricula: some View {
        let lado = (UIScreen.main.bounds.width - 8) / 3
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(lado), spacing: 4), count: 3), spacing: 4) {
            ForEach(ids, id: \.self) { id in celda(id, lado, c == .capturas ? lado * 1.6 : lado, mejor: false) }
        }
        .padding(.top, 6).padding(.bottom, 120)
    }

    @ViewBuilder func celda(_ id: String, _ an: CGFloat, _ al: CGFloat, mejor: Bool) -> some View {
        if let f = m.fotos[id] {
            let si = m.elegidas(c).contains(id)
            Mini(asset: f.asset, ancho: an, alto: al)
                .overlay(si ? Tono.rosa.opacity(0.38) : .clear)
                .overlay(alignment: .topTrailing) {
                    Image(systemName: si ? "trash.circle.fill" : "circle")
                        .font(.system(size: 25, weight: .semibold)).symbolRenderingMode(.palette)
                        .foregroundStyle(.white, si ? Tono.rosa : .white).shadow(radius: 3).padding(6)
                }
                .overlay(alignment: .topLeading) {
                    if mejor && !si { sello("star.fill", Tono.verde) } else if f.asset.isFavorite { sello("heart.fill", Tono.rosa) }
                }
                .overlay(alignment: .bottomLeading) {
                    Text(tamano(f.bytes)).font(.caption2.weight(.bold)).padding(.horizontal, 6).padding(.vertical, 3)
                        .background(.black.opacity(0.6), in: Capsule()).padding(5)
                }
                .clipShape(RoundedRectangle(cornerRadius: c.porGrupos ? 14 : 4))
                .overlay(RoundedRectangle(cornerRadius: c.porGrupos ? 14 : 4).stroke(si ? Tono.rosa : mejor ? Tono.verde : .clear, lineWidth: 2.5))
                .contentShape(Rectangle())
                .onTapGesture { m.alternar(id, c) }
                .overlay(alignment: .bottomTrailing) {
                    Button { viendo = Visto(id: id) } label: {
                        Image(systemName: f.asset.mediaType == .video ? "play.fill" : "arrow.up.left.and.arrow.down.right")
                            .font(.system(size: 12, weight: .bold)).foregroundColor(.white).frame(width: 28, height: 28)
                            .background(.black.opacity(0.6), in: Circle()).padding(5).contentShape(Rectangle())
                    }
                    .accessibilityLabel("Ver grande")
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier((si ? "si-" : "no-") + (mejor ? "mejor" : "otra"))
        }
    }

    func sello(_ i: String, _ co: Color) -> some View {
        Image(systemName: i).font(.system(size: 12, weight: .bold)).foregroundColor(Tono.fondo).frame(width: 25, height: 25)
            .background(co, in: Circle()).padding(6)
    }
}

struct Visto: Identifiable { let id: String }

struct Mini: View {
    let asset: PHAsset
    let ancho: CGFloat
    let alto: CGFloat
    @State private var img: UIImage?
    @State private var pedido: PHImageRequestID?

    var body: some View {
        ZStack {
            Color.white.opacity(0.06)
            if let img { Image(uiImage: img).resizable().scaledToFill() }
        }
        .frame(width: ancho, height: alto).clipped()
        .onAppear {
            guard img == nil else { return }
            let o = PHImageRequestOptions()
            o.isNetworkAccessAllowed = true
            o.deliveryMode = .opportunistic
            o.resizeMode = .fast
            let e = UIScreen.main.scale
            pedido = PHCachingImageManager.default().requestImage(for: asset, targetSize: CGSize(width: ancho * e, height: alto * e), contentMode: .aspectFill, options: o) { i, _ in
                if let i { img = i }
            }
        }
        .onDisappear { if let pedido { PHCachingImageManager.default().cancelImageRequest(pedido) } }
    }
}

struct Visor: View {
    @EnvironmentObject var m: Modelo
    @Environment(\.dismiss) private var cerrar
    let c: Clase
    let id: String
    @State private var img: UIImage?
    @State private var video: AVPlayer?

    var body: some View {
        let si = m.elegidas(c).contains(id)
        ZStack {
            Color.black.ignoresSafeArea()
            if let video { VideoPlayer(player: video) } else if let img { Image(uiImage: img).resizable().scaledToFit() } else { ProgressView().tint(.white) }
        }
        .safeAreaInset(edge: .bottom) {
            HStack {
                boton("xmark", .white.opacity(0.16)) { cerrar() }.accessibilityLabel("Cerrar")
                Spacer()
                if let f = m.fotos[id] {
                    VStack(spacing: 2) {
                        Text(tamano(f.bytes)).font(.headline)
                        if let d = f.asset.creationDate { Text(d, format: .dateTime.day().month().year()).font(.caption).foregroundColor(Tono.gris) }
                    }
                }
                Spacer()
                boton(si ? "trash.fill" : "trash", si ? Tono.rosa : .white.opacity(0.16)) { m.alternar(id, c) }.accessibilityLabel(si ? "Quitar de la basura" : "Mandar a la basura")
            }
            .padding(.horizontal, 26).padding(.vertical, 10).background(.black)
        }
        .onAppear(perform: cargar)
        .onDisappear { video?.pause() }
    }

    func boton(_ i: String, _ co: Color, _ f: @escaping () -> Void) -> some View {
        Button(action: f) { Image(systemName: i).font(.title3.weight(.bold)).foregroundColor(.white).frame(width: 58, height: 58).background(co, in: Circle()) }
    }

    func cargar() {
        guard let a = m.fotos[id]?.asset else { return }
        if a.mediaType == .video {
            let o = PHVideoRequestOptions()
            o.isNetworkAccessAllowed = true
            PHImageManager.default().requestPlayerItem(forVideo: a, options: o) { i, _ in
                guard let i else { return }
                DispatchQueue.main.async { video = AVPlayer(playerItem: i); video?.play() }
            }
        } else {
            let o = PHImageRequestOptions()
            o.isNetworkAccessAllowed = true
            PHImageManager.default().requestImage(for: a, targetSize: CGSize(width: 1600, height: 1600), contentMode: .aspectFit, options: o) { i, _ in if let i { img = i } }
        }
    }
}
