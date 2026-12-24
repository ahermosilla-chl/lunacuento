import Contenido
import Diseno
import SwiftUI

/// Mi biblioteca: sigue leyendo, favoritos y leídos, con portadas grandes. Todo se guarda solo en el dispositivo.
struct MiBibliotecaView: View {
    let alCerrar: () -> Void

    @State private var ruta: [String] = []
    @ObservedObject private var acceso = EstadoAcceso.compartido
    @State private var ultimo: (cuento: Cuento, pagina: Int)?
    @State private var favoritos: [Cuento] = []
    @State private var leidos: [Cuento] = []
    @Namespace private var espacio
    @Environment(\.horizontalSizeClass) private var clase

    private var grande: Bool { clase == .regular }
    private let idioma = Idioma.actual

    var body: some View {
        NavigationStack(path: $ruta) {
            ScrollView {
                VStack(alignment: .leading, spacing: grande ? 32 : 24) {
                    if ultimo == nil, favoritos.isEmpty, leidos.isEmpty {
                        vacio
                    } else {
                        if let u = ultimo {
                            seccion(L("library.continue"), simbolo: "bookmark.fill", color: Paleta.violetInk, cuentos: [u.cuento])
                        }
                        if !favoritos.isEmpty {
                            seccion(L("library.favs"), simbolo: "heart.fill", color: Paleta.rose, cuentos: favoritos)
                        }
                        if !leidos.isEmpty {
                            seccion(L("library.read"), simbolo: "checkmark.circle.fill", color: Paleta.mint, cuentos: leidos)
                        }
                    }
                    Text(verbatim: L("library.privacy"))
                        .font(.nunito(14, .semi, relativoA: .footnote))
                        .foregroundStyle(Paleta.muted)
                }
                .padding(.horizontal, grande ? 40 : 20)
                .padding(.vertical, 20)
                .frame(maxWidth: 1100, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(Paleta.bg.ignoresSafeArea())
            .navigationTitle(L("library.title"))
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        Sonidos.tocar(.click)
                        alCerrar()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(Paleta.violetInk)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel(L("reader.close"))
                }
            }
            .navigationDestination(for: String.self) { id in
                if let cuento = Biblioteca.cuento(id: id) { LectorDestino(cuento: cuento, espacio: espacio, alPintar: nil) }
            }
            .onAppear(perform: cargar)
            .onChange(of: ruta) { _, nueva in if nueva.isEmpty { cargar() } }
        }
        .tint(Paleta.violetInk)
    }

    private func cargar() {
        let a = AlmacenProgreso()
        ultimo = a.ultimo().flatMap { u in Biblioteca.cuento(id: u.cuentoId).map { ($0, u.pagina) } }
        favoritos = a.favoritos().compactMap(Biblioteca.cuento(id:))
        leidos = a.leidos().compactMap(Biblioteca.cuento(id:))
    }

    private var vacio: some View {
        VStack(spacing: 16) {
            Image(systemName: "books.vertical.fill")
                .font(.system(size: 64))
                .foregroundStyle(Paleta.violet)
                .accessibilityHidden(true)
            Text(verbatim: L("library.emptyTitle"))
                .font(.baloo(28, .negrita, relativoA: .title2))
                .foregroundStyle(Paleta.ink)
                .multilineTextAlignment(.center)
            Text(verbatim: L("library.emptyText"))
                .font(.nunito(18, .semi, relativoA: .body))
                .foregroundStyle(Paleta.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }

    private func seccion(_ titulo: String, simbolo: String, color: Color, cuentos: [Cuento]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: simbolo).font(.system(size: 22, weight: .bold)).foregroundStyle(color)
                    .accessibilityHidden(true)
                Text(verbatim: titulo)
                    .font(.baloo(grande ? 30 : 24, .negrita, relativoA: .title2))
                    .foregroundStyle(Paleta.ink)
                    .accessibilityAddTraits(.isHeader)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(cuentos) { c in portada(c) }
                }
                .padding(.vertical, 6)
            }
        }
    }

    private func portada(_ c: Cuento) -> some View {
        let ancho: CGFloat = grande ? 170 : 128
        let bloqueado = !acceso.cuentoAbierto(c.id)
        return Button {
            if bloqueado { EstadoAcceso.tocarBloqueado(); return }
            Sonidos.tocar(.chispa)
            ruta.append(c.id)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Group {
                    if let ui = Ilustraciones.imagen(c.portada) {
                        Color.clear.overlay { Image(uiImage: ui).resizable().scaledToFill() }
                    } else {
                        PortadaRespaldo(titulo: c.titulo[idioma], colorHex: c.color, temas: c.temas, conTitulo: false)
                    }
                }
                .frame(width: ancho, height: ancho * 1.4)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: Paleta.ink.opacity(0.15), radius: 8, y: 5)
                .candado(bloqueado, etiqueta: EstadoAcceso.etiquetaBloqueado)
                .matchedTransitionSource(id: c.id, in: espacio)
                Text(verbatim: c.titulo[idioma])
                    .font(.nunito(15, .extra, relativoA: .subheadline))
                    .foregroundStyle(Paleta.ink)
                    .lineLimit(2)
                    .frame(width: ancho, alignment: .leading)
            }
        }
        .buttonStyle(PulsarEscala(sonido: nil))
        .accessibilityLabel(c.titulo[idioma])
    }
}
