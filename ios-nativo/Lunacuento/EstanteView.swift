import SwiftUI
import Contenido
import Diseno

/// Estante: cielo con título, filtros por tema y edad, y filas de libros sobre tablones de madera.
struct EstanteView: View {
    let nombre: String

    @Environment(\.horizontalSizeClass) private var claseAncho
    @State private var ruta: [String] = []
    @State private var filtro = FiltroEstante()
    @State private var aviso: String?
    @Namespace private var espacio

    private let catalogo = Biblioteca.catalogo
    private let idioma = Idioma.actual

    private var visibles: [Item] {
        let cuentos = catalogo.cuentos.map {
            Item(id: $0.id, titulo: $0.titulo[idioma], edad: $0.edad, minutos: $0.minutos,
                 portada: $0.portada, pronto: false, premium: $0.premium,
                 temas: $0.temas)
        }
        let pronto = catalogo.pronto.map {
            Item(id: $0.id, titulo: $0.titulo[idioma], edad: $0.edad, minutos: nil,
                 portada: $0.portada, pronto: true, premium: false, temas: $0.temas)
        }
        return (cuentos + pronto).filter { filtro.admite(temas: $0.temas, edad: $0.edad) }
    }

    private struct Item: Identifiable {
        let id: String
        let titulo: String
        let edad: String
        let minutos: Int?
        let portada: String
        let pronto: Bool
        let premium: Bool
        let temas: [String]
    }

    var body: some View {
        NavigationStack(path: $ruta) {
            ScrollView {
                VStack(spacing: 0) {
                    cabecera
                    estantes
                }
            }
            .background(Paleta.bg)
            .ignoresSafeArea(edges: .top)
            .toolbar(.hidden, for: .navigationBar)
            .destinoLector(nombre: nombre, espacio: espacio)
        }
        .avisoCorto($aviso)
    }

    // MARK: Cabecera con filtros

    private var cabecera: some View {
        ZStack(alignment: .bottomLeading) {
            CieloNocturno(enfoqueX: 0.5)
            VStack(alignment: .leading, spacing: 14) {
                Text(verbatim: personalizar(L("estante.titulo"), nombre: nombre))
                    .font(.baloo(34, .negrita, relativoA: .largeTitle))
                    .foregroundStyle(Paleta.moonText)
                    .shadow(color: Paleta.night3.opacity(0.9), radius: 8, x: 0, y: 2)
                    .accessibilityAddTraits(.isHeader)
                filaChips(
                    opciones: [(nil, L("shelf.all"))] + catalogo.filtros.compactMap { id in
                        catalogo.temas[id].map { (id as String?, $0[idioma]) }
                    },
                    activo: filtro.tema,
                    cambiar: { filtro.tema = $0 }
                )
                filaChips(
                    opciones: [(nil, L("shelf.all"))] + GrupoEdad.allCases.map { ($0 as GrupoEdad?, L($0.claveTexto)) },
                    activo: filtro.edad,
                    cambiar: { filtro.edad = $0 }
                )
            }
            .padding(.horizontal, 20)
            .padding(.top, 70)
            .padding(.bottom, 22)
        }
        .frame(minHeight: 330)
        .clipped()
    }

    private func filaChips<T: Hashable>(opciones: [(T?, String)], activo: T?, cambiar: @escaping (T?) -> Void) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(Array(opciones.enumerated()), id: \.offset) { _, op in
                    ChipFiltro(titulo: op.1, activo: op.0 == activo, sobreCielo: true) {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { cambiar(op.0) }
                    }
                }
            }
        }
    }

    // MARK: Estantes de madera

    private var porFila: Int { claseAncho == .regular ? 4 : 2 }

    private var estantes: some View {
        let filas = stride(from: 0, to: visibles.count, by: porFila).map {
            Array(visibles[$0 ..< min($0 + porFila, visibles.count)])
        }
        return VStack(spacing: 8) {
            if filas.isEmpty {
                Text(verbatim: L("shelf.empty"))
                    .font(.nunito(18, .semi, relativoA: .body))
                    .foregroundStyle(Paleta.muted)
                    .padding(.vertical, 60)
            }
            ForEach(Array(filas.enumerated()), id: \.offset) { _, fila in
                filaEstante(fila)
            }
        }
        .padding(.top, 24)
        .padding(.bottom, 40)
    }

    private func filaEstante(_ fila: [Item]) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 18) {
                ForEach(fila) { libro in
                    celda(libro)
                }
                if fila.count < porFila {
                    ForEach(0 ..< (porFila - fila.count), id: \.self) { _ in
                        Color.clear.frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 0)
            Rectangle().fill(Paleta.woodEdge).frame(height: 5)
            Rectangle().fill(Paleta.wood).frame(height: 14)
        }
    }

    private func celda(_ libro: Item) -> some View {
        let contenido = VStack(spacing: 6) {
            LibroPortada(imagen: libro.portada, ancho: 132, pronto: libro.pronto, premium: libro.premium)
                .matchedTransitionSource(id: libro.id, in: espacio)
            VStack(spacing: 2) {
                Text(verbatim: libro.titulo)
                    .font(.baloo(16, .semi, relativoA: .callout))
                    .foregroundStyle(Paleta.ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(verbatim: etiquetaEdad(libro))
                    .font(.nunito(13, .semi, relativoA: .caption))
                    .foregroundStyle(Paleta.muted)
                    .lineLimit(1)
            }
            .padding(.bottom, 8)
        }
        .frame(maxWidth: .infinity)
        return Group {
            if libro.pronto {
                contenido
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(libro.titulo + ". " + L("shelf.soon"))
            } else {
                Button {
                    if libro.premium { aviso = L("cuento.bloqueadoAviso") } else { ruta.append(libro.id) }
                } label: { contenido }
                    .buttonStyle(LevantarLibro())
                    .accessibilityLabel(libro.titulo + ", " + etiquetaEdad(libro) + (libro.premium ? ". " + L("cuento.premium") : ""))
            }
        }
    }

    private func etiquetaEdad(_ libro: Item) -> String {
        guard let min = libro.minutos else { return libro.edad }
        return libro.edad + " · " + String(min) + " min"
    }
}
