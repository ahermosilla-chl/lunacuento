import SwiftUI
import Contenido
import Diseno
import Lector

/// Estante: cielo con título y filtros, y filas de libros parados sobre tablones de madera
/// (el título y la edad van debajo de la madera).
struct EstanteView: View {
    let nombre: String

    @Environment(\.horizontalSizeClass) private var claseAncho
    @State private var ruta: [String] = []
    @State private var filtro = FiltroEstante()
    @State private var aviso: String?
    @State private var chispas: [String: Int] = [:]
    @State private var anchoVista: CGFloat = 390
    @State private var asomado: String?
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @Namespace private var espacio

    private let catalogo = Biblioteca.catalogo
    private let idioma = Idioma.actual
    private let separacion: CGFloat = 18
    private let margen: CGFloat = 20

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

    private var visibles: [Item] {
        let cuentos = catalogo.cuentos.map {
            Item(id: $0.id, titulo: $0.titulo[idioma], edad: $0.edad, minutos: $0.minutos,
                 portada: $0.portada, pronto: false, premium: $0.premium, temas: $0.temas)
        }
        let pronto = catalogo.pronto.map {
            Item(id: $0.id, titulo: $0.titulo[idioma], edad: $0.edad, minutos: nil,
                 portada: $0.portada, pronto: true, premium: false, temas: $0.temas)
        }
        return (cuentos + pronto).filter { filtro.admite(temas: $0.temas, edad: $0.edad) }
    }

    private var regular: Bool { claseAncho == .regular }
    private var porFila: Int { regular ? 3 : 2 }
    /// Ancho de cada portada: reparte el ancho disponible (con tope) para que el estante llene la pantalla.
    private var anchoPortada: CGFloat {
        let libre = anchoVista - margen * 2 - separacion * CGFloat(porFila - 1)
        return min(max(libre / CGFloat(porFila), 110), 280)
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
            .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { anchoVista = $0 }
            .toolbar(.hidden, for: .navigationBar)
            .destinoLector(nombre: nombre, espacio: espacio)
            .task { await asomarLibros() }
        }
        .avisoCorto($aviso)
    }

    /// Cada pocos segundos un libro al azar se asoma un poco y vuelve. Quieto con "Reducir movimiento".
    private func asomarLibros() async {
        guard !reducirMovimiento else { return }
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: 3_500_000_000)
            guard let id = visibles.filter({ !$0.pronto }).randomElement()?.id else { continue }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) { asomado = id }
            try? await Task.sleep(nanoseconds: 1_100_000_000)
            withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) { asomado = nil }
        }
    }

    // MARK: Cabecera con filtros

    private var cabecera: some View {
        ZStack(alignment: .bottomLeading) {
            // En iPhone el enfoque va a la derecha (castillo y luna): el título no cae sobre la cara del niño.
            CieloNocturno(enfoqueX: regular ? 0 : 1, fraccionSuperior: regular ? 0.33 : nil)
            if regular {
                // iPad: el bloque va abajo a la derecha, sobre la colina (no tapa la cara del niño ni el castillo).
                VStack(alignment: .trailing, spacing: 10) {
                    titulo
                    chipsTema
                    menuEdad
                }
                .frame(maxWidth: 600)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(.horizontal, margen)
                .padding(.bottom, 22)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    titulo
                    Spacer(minLength: 0)
                    chipsTema
                    menuEdad
                }
                .padding(.horizontal, margen)
                .padding(.top, 64)
                .padding(.bottom, 18)
            }
        }
        .overlay(alignment: .topTrailing) {
            HStack(spacing: 8) {
                botonNoche
                MenuPistas(enLector: false)
                BotonMusica(etiquetaActiva: L("musica.activada"), etiquetaApagada: L("musica.apagada"))
                BotonSonido(etiquetaActivo: L("sonido.activado"), etiquetaApagado: L("sonido.apagado"))
            }
            .padding(.top, regular ? 16 : 56)
                .padding(.trailing, margen)
        }
        .frame(height: regular ? min(max(anchoVista * 0.37, 340), 520) : 330)
        .clipped()
    }

    private var titulo: some View {
        Text(verbatim: personalizar(L("estante.titulo"), nombre: nombre))
            .font(.baloo(regular ? 40 : 30, .negrita, relativoA: .largeTitle))
            .foregroundStyle(Paleta.moonText)
            .shadow(color: Paleta.night3.opacity(0.9), radius: 8, x: 0, y: 2)
            .minimumScaleFactor(0.7)
            .accessibilityAddTraits(.isHeader)
    }

    /// Una sola fila de temas, con scroll horizontal.
    private var chipsTema: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ChipFiltro(titulo: L("shelf.all"), activo: filtro.tema == nil, sobreCielo: true) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { filtro.tema = nil }
                }
                ForEach(catalogo.filtros, id: \.self) { id in
                    if let nombreTema = catalogo.temas[id] {
                        ChipFiltro(titulo: nombreTema[idioma], activo: filtro.tema == id, sobreCielo: true) {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { filtro.tema = id }
                        }
                    }
                }
            }
        }
    }

    /// Edad como selector secundario compacto.
    private var menuEdad: some View {
        Menu {
            Button(L("shelf.all")) { filtro.edad = nil }
            ForEach(GrupoEdad.allCases, id: \.self) { grupo in
                Button(L(grupo.claveTexto)) { filtro.edad = grupo }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "figure.child")
                Text(verbatim: filtro.edad.map { L($0.claveTexto) } ?? L("shelf.ageFilter"))
                Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold))
            }
            .font(.nunito(14, .extra, relativoA: .footnote))
            .foregroundStyle(filtro.edad == nil ? Paleta.moonText : Paleta.sunInk)
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .background(Capsule().fill(filtro.edad == nil ? Paleta.night2 : Paleta.sun))
        }
        .accessibilityLabel(L("shelf.ageFilter"))
    }

    // MARK: Estantes de madera

    private var estantes: some View {
        let filas = stride(from: 0, to: visibles.count, by: porFila).map {
            Array(visibles[$0 ..< min($0 + porFila, visibles.count)])
        }
        return VStack(spacing: 28) {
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
        .padding(.top, 36)
        // Margen inferior: en iPhone la barra de pestañas flota sobre el último libro.
        .padding(.bottom, regular ? 48 : 120)
    }

    /// Libros sobre el tablón, y debajo de la madera su título y edad.
    private func filaEstante(_ fila: [Item]) -> some View {
        let vacios = porFila - fila.count
        return VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: separacion) {
                ForEach(fila) { libro in portada(libro).frame(maxWidth: .infinity) }
                ForEach(0 ..< vacios, id: \.self) { _ in Color.clear.frame(maxWidth: .infinity) }
            }
            .padding(.horizontal, margen)
            TablonMadera()
            HStack(alignment: .top, spacing: separacion) {
                ForEach(fila) { libro in rotulo(libro).frame(maxWidth: .infinity) }
                ForEach(0 ..< vacios, id: \.self) { _ in Color.clear.frame(maxWidth: .infinity) }
            }
            .padding(.horizontal, margen)
            .padding(.top, 14)
        }
    }

    @ViewBuilder
    private func portada(_ libro: Item) -> some View {
        let imagen = LibroPortada(imagen: libro.portada, ancho: anchoPortada, pronto: libro.pronto, premium: libro.premium)
        if libro.pronto {
            imagen
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(libro.titulo + ". " + L("shelf.soon"))
        } else {
            Button {
                if libro.premium { aviso = L("cuento.bloqueadoAviso") } else {
                    chispas[libro.id, default: 0] += 1
                    ruta.append(libro.id)
                }
            } label: {
                imagen
                    .overlay { RafagaEstrellas(disparo: chispas[libro.id, default: 0]).frame(width: anchoPortada * 1.4, height: anchoPortada * 1.4) }
                    .respirar(fase: Double(libro.id.utf8.reduce(0) { $0 + Int($1) } % 30) / 10)
                    .flotar(amplitud: 0, grados: 1.0, periodo: 3.6, fase: Double(libro.id.utf8.reduce(0) { $0 + Int($1) } % 20) / 10)
                    .offset(y: asomado == libro.id ? -8 : 0)
                    .matchedTransitionSource(id: libro.id, in: espacio)
            }
            .buttonStyle(LevantarLibro())
            .accessibilityLabel(libro.titulo + ", " + etiquetaEdad(libro) + (libro.premium ? ". " + L("cuento.premium") : ""))
        }
    }

    private func rotulo(_ libro: Item) -> some View {
        VStack(spacing: 2) {
            Text(verbatim: libro.titulo)
                .font(.baloo(17, .semi, relativoA: .callout))
                .foregroundStyle(Paleta.ink)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Text(verbatim: etiquetaEdad(libro))
                .font(.nunito(13, .semi, relativoA: .caption))
                .foregroundStyle(Paleta.muted)
                .lineLimit(1)
        }
        .frame(maxWidth: anchoPortada)
        .accessibilityHidden(true)
    }

    private func etiquetaEdad(_ libro: Item) -> String {
        guard let min = libro.minutos else { return libro.edad }
        return libro.edad + " · " + String(min) + " min"
    }

}

extension EstanteView {
    private func abrirNoche(_ id: String) { ruta.append(LectorDestino.prefijoNoche + id) }

    /// "Noche de cuentos": playlist en modo dormir desde el último cuento leído (o el primero desbloqueado).
    var botonNoche: some View {
        Button {
            Sonidos.tocar(.click)
            let ultimo = AlmacenProgreso().ultimo().flatMap { Biblioteca.cuento(id: $0.cuentoId) }
            let inicio = ultimo.flatMap { $0.premium ? nil : $0 } ?? ColaNoche.disponibles(Biblioteca.catalogo.cuentos).first
            if let c = inicio { abrirNoche(c.id) }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "moon.stars.fill").font(.system(size: 15, weight: .bold))
                Text(verbatim: L("reader.storyNight")).font(.nunito(15, .extra, relativoA: .callout)).lineLimit(1)
            }
            .foregroundStyle(Paleta.sunInk)
            .padding(.horizontal, 14)
            .frame(minHeight: 48)
            .background(Capsule().fill(Paleta.sun))
        }
        .buttonStyle(PulsarEscala(sonido: nil))
        .accessibilityLabel(L("reader.storyNight"))
    }
}

