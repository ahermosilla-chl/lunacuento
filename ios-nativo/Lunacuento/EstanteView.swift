import SwiftUI
import Dormir
import Contenido
import Diseno
import Lector

/// Estante: cielo con título y filtros, y filas de libros parados sobre tablones de madera
/// (el título y la edad van debajo de la madera).
struct EstanteView: View {
    let nombre: String

    @Environment(\.horizontalSizeClass) private var claseAncho
    @State private var ruta: [String] = []
    @ObservedObject private var acceso = EstadoAcceso.compartido
    @State private var filtro = FiltroEstante()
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
        let color: String
        let pronto: Bool
        let temas: [String]
    }

    private var visibles: [Item] {
        let cuentos = catalogo.cuentos.map {
            Item(id: $0.id, titulo: $0.titulo[idioma], edad: $0.edad, minutos: $0.minutos,
                 portada: $0.portada, color: $0.color, pronto: false, temas: $0.temas)
        }
        let pronto = catalogo.pronto.map {
            Item(id: $0.id, titulo: $0.titulo[idioma], edad: $0.edad, minutos: nil,
                 portada: $0.portada, color: $0.color, pronto: true, temas: $0.temas)
        }
        return (cuentos + pronto).filter { filtro.admite(temas: $0.temas, edad: $0.edad) }
    }

    private var regular: Bool { claseAncho == .regular }
    /// Alto de la barra de estado / isla (la cabecera ignora el área segura para que el cielo llegue arriba).
    @State private var margenSuperior: CGFloat = 50
    @State private var dormirAbierto = false
    @State private var bibliotecaAbierta = false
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
            .background(FondoDecorado(.cuentos))
            .ignoresSafeArea(edges: .top)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { anchoVista = $0 }
            .toolbar(.hidden, for: .navigationBar)
            .onGeometryChange(for: CGFloat.self, of: { $0.safeAreaInsets.top }) { margenSuperior = $0 }
            .destinoLector(nombre: nombre, espacio: espacio)
            .task { await asomarLibros() }
        }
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

    /// Los botones (Noche de cuentos, pistas, música, sonido) van en una fila propia ARRIBA del título:
    /// nunca lo pisan. Con letra grande, si no caben en una fila, la Noche baja a una segunda.
    private var cabecera: some View {
        VStack(alignment: regular ? .trailing : .leading, spacing: 10) {
            botonera
            if regular {
                // iPad: el bloque va abajo a la derecha, sobre la colina (no tapa la cara del niño ni el castillo).
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 10) {
                    titulo
                    chipsTema
                    menuEdad
                }
                .frame(maxWidth: 600, alignment: .trailing)
            } else {
                titulo
                Spacer(minLength: 0)
                chipsTema
                menuEdad
            }
        }
        .frame(maxWidth: .infinity, alignment: regular ? .trailing : .leading)
        .padding(.horizontal, margen)
        .padding(.top, margenSuperior + (regular ? 16 : 6))
        .padding(.bottom, regular ? 22 : 18)
        .frame(minHeight: regular ? min(max(anchoVista * 0.37, 340), 520) : 330)
        // En iPhone el enfoque va a la derecha (castillo y luna): el título no cae sobre la cara del niño.
        .background { CieloNocturno(enfoqueX: regular ? 0 : 1, fraccionSuperior: regular ? 0.33 : nil) }
        .clipped()
    }

    private var iconosAudio: some View {
        HStack(spacing: 8) {
            MenuPistas(enLector: false)
            BotonMusica(etiquetaActiva: L("musica.activada"), etiquetaApagada: L("musica.apagada"))
            BotonSonido(etiquetaActivo: L("sonido.activado"), etiquetaApagado: L("sonido.apagado"))
        }
    }

    private var botonera: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                Spacer(minLength: 0)
                botonNoche
                botonBiblioteca
                botonDormir
                iconosAudio
            }
            VStack(alignment: .trailing, spacing: 8) {
                iconosAudio
                HStack(spacing: 8) { botonNoche; botonBiblioteca; botonDormir }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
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
        .scrollClipDisabled() // los chips llegan al borde de la pantalla en vez de cortarse en el margen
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
        let imagen = LibroPortada(imagen: libro.portada, ancho: anchoPortada, pronto: libro.pronto,
                                  titulo: libro.titulo, color: libro.color, temas: libro.temas)
        if libro.pronto {
            imagen
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(libro.titulo + ". " + L("shelf.soon"))
        } else {
            let bloqueado = !acceso.cuentoAbierto(libro.id)
            Button {
                if bloqueado { EstadoAcceso.tocarBloqueado(); return }
                chispas[libro.id, default: 0] += 1
                ruta.append(libro.id)
            } label: {
                imagen
                    .candado(bloqueado, tamano: 34, etiqueta: EstadoAcceso.etiquetaBloqueado)
                    .overlay { RafagaEstrellas(disparo: chispas[libro.id, default: 0]).frame(width: anchoPortada * 1.4, height: anchoPortada * 1.4) }
                    .respirar(fase: Double(libro.id.utf8.reduce(0) { $0 + Int($1) } % 30) / 10)
                    .flotar(amplitud: 0, grados: 1.0, periodo: 3.6, fase: Double(libro.id.utf8.reduce(0) { $0 + Int($1) } % 20) / 10)
                    .offset(y: asomado == libro.id ? -8 : 0)
                    .matchedTransitionSource(id: libro.id, in: espacio)
            }
            .buttonStyle(LevantarLibro())
            .accessibilityLabel(libro.titulo + ", " + etiquetaEdad(libro))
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

    /// "Noche de cuentos": playlist en modo dormir desde el último cuento leído (o el primero).
    /// Libros: abre Mi biblioteca (sigue leyendo, favoritos y leídos).
    var botonBiblioteca: some View {
        Button {
            Sonidos.tocar(.click)
            bibliotecaAbierta = true
        } label: {
            Image(systemName: "books.vertical.fill")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Paleta.moonText)
                .frame(width: 48, height: 48)
                .background(Circle().fill(Paleta.night2))
        }
        .buttonStyle(PulsarEscala(sonido: nil))
        .accessibilityLabel(L("library.title"))
        .fullScreenCover(isPresented: $bibliotecaAbierta) {
            MiBibliotecaView(nombre: nombre) { bibliotecaAbierta = false }
        }
    }

    /// Luna: abre los sonidos para dormir.
    var botonDormir: some View {
        Button {
            Sonidos.tocar(.click)
            dormirAbierto = true
        } label: {
            Image(systemName: "moon.zzz.fill")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Paleta.sunInk)
                .frame(width: 48, height: 48)
                .background(Circle().fill(Paleta.sun))
        }
        .buttonStyle(PulsarEscala(sonido: nil))
        .accessibilityLabel(L("dormir.abrir"))
        .fullScreenCover(isPresented: $dormirAbierto) {
            DormirView(nombre: nombre) { dormirAbierto = false }
        }
    }

    var botonNoche: some View {
        Button {
            Sonidos.tocar(.click)
            // En gratis, la Noche de cuentos recorre solo los cuentos abiertos.
            let ultimo = AlmacenProgreso().ultimo().flatMap { Biblioteca.cuento(id: $0.cuentoId) }.flatMap {
                EstadoAcceso.compartido.cuentoAbierto($0.id) ? $0 : nil
            }
            let inicio = ultimo ?? EstadoAcceso.compartido.cuentosAbiertos.first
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

