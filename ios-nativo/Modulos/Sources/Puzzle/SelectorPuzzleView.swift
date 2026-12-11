import SwiftUI
import Contenido
import Diseno

/// Valor de navegación hacia el tablero.
struct SeleccionPuzzle: Hashable {
    let imagenId: String
    let dificultad: Dificultad
}

/// Entrada del módulo Puzzle: elige la dificultad (por edad) y la imagen.
public struct PuzzleRaizView: View {
    private let imagenes = CatalogoPuzzle.imagenes()
    private let idioma = Idioma.actual
    private let almacen = AlmacenPuzzle()
    private let demo: (imagen: String, dificultad: Dificultad, colocadas: Int)?

    @AppStorage("puzzle.dificultad") private var dificultadGuardada = Dificultad.piezas9.rawValue
    @State private var ruta: [SeleccionPuzzle] = []
    @ObservedObject private var acceso = EstadoAcceso.compartido
    @Environment(\.horizontalSizeClass) private var claseAncho

    public init(demo: (imagen: String, dificultad: Int, colocadas: Int)? = nil) {
        self.demo = demo.flatMap { d in
            Dificultad(rawValue: d.dificultad).map { (imagen: d.imagen, dificultad: $0, colocadas: d.colocadas) }
        }
    }

    private var dificultad: Dificultad { Dificultad(rawValue: dificultadGuardada) ?? .piezas9 }

    public var body: some View {
        NavigationStack(path: $ruta) {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    cabecera
                    selectorDificultad
                    Text(verbatim: L("puzzle.elige"))
                        .font(.baloo(22, .semi, relativoA: .title2))
                        .foregroundStyle(Paleta.ink)
                        .accessibilityAddTraits(.isHeader)
                    rejilla
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .frame(maxWidth: 900)
                .frame(maxWidth: .infinity)
            }
            .background(FondoDecorado(.puzzle))
            .navigationDestination(for: SeleccionPuzzle.self) { s in
                if let imagen = imagenes.first(where: { $0.id == s.imagenId }) {
                    let esDemo = demo?.imagen == imagen.id && demo?.dificultad == s.dificultad
                    TableroPuzzleView(imagen: imagen, dificultad: s.dificultad, colocadasDemo: esDemo ? (demo?.colocadas ?? 0) : 0)
                }
            }
            .task {
                // Abrir el tablero directo (-pantalla puzzlejuego): se empuja después del primer cuadro. Empujado en el
                // mismo onAppear del arranque, la escena aún no tiene su área segura y la cabecera quedaba bajo la isla.
                guard let d = demo, ruta.isEmpty else { return }
                await Task.yield()
                ruta = [SeleccionPuzzle(imagenId: d.imagen, dificultad: d.dificultad)]
            }
        }
    }

    // MARK: Partes

    private var cabecera: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: L("puzzle.titulo"))
                .font(.baloo(34, .negrita, relativoA: .largeTitle))
                .foregroundStyle(Paleta.ink)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: L("puzzle.subtitulo"))
                .font(.nunito(16, .semi, relativoA: .body))
                .foregroundStyle(Paleta.muted)
        }
    }

    private var selectorDificultad: some View {
        HStack(spacing: 10) {
            ForEach(Dificultad.allCases) { d in
                let activa = d == dificultad
                Button { dificultadGuardada = d.rawValue } label: {
                    VStack(spacing: 2) {
                        Text(verbatim: "\(d.piezas)")
                            .font(.baloo(24, .negrita, relativoA: .title2))
                        Text(verbatim: sustituir(L("cuento.edad"), ["e": d.edades]))
                            .font(.nunito(12, .negrita, relativoA: .caption))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity, minHeight: 64)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(activa ? Paleta.violet : Paleta.violetSoft))
                    .foregroundStyle(activa ? Color.white : Paleta.violetInk)
                }
                .buttonStyle(PulsarEscala())
                .accessibilityLabel(sustituir(L("puzzle.piezasEdad"), ["n": "\(d.piezas)", "e": d.edades]))
                .accessibilityAddTraits(activa ? .isSelected : [])
            }
        }
    }

    private var rejilla: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: claseAncho == .regular ? 190 : 150), spacing: 14)], spacing: 14) {
            ForEach(Array(imagenes.enumerated()), id: \.element.id) { i, imagen in
                // En gratis, el primer puzzle de cada nivel.
                let bloqueado = !acceso.abierto(.puzzlesPorNivel, i)
                tarjeta(imagen, bloqueado: bloqueado)
                    .candado(bloqueado, etiqueta: EstadoAcceso.etiquetaBloqueado)
            }
        }
    }

    private func tarjeta(_ imagen: ImagenPuzzle, bloqueado: Bool) -> some View {
        let hecho = almacen.estaCompleto(imagen: imagen.id, dificultad: dificultad)
        let avance = almacen.hayAvance(imagen: imagen.id, dificultad: dificultad)
        let titulo = imagen.pagina.map { sustituir(L("puzzle.paginaDe"), ["t": imagen.titulo[idioma], "n": "\($0)"]) }
            ?? sustituir(L("cuento.portada"), ["t": imagen.titulo[idioma]])
        return Button {
            if bloqueado { EstadoAcceso.tocarBloqueado(); return }
            ruta.append(SeleccionPuzzle(imagenId: imagen.id, dificultad: dificultad))
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Color.clear
                    .aspectRatio(CGFloat(dificultad.columnas) / CGFloat(dificultad.filas), contentMode: .fit)
                    .overlay {
                        if let ui = Ilustraciones.imagen(imagen.recurso) {
                            Image(uiImage: ui).resizable().scaledToFill()
                        } else {
                            Paleta.violetSoft
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(alignment: .topTrailing) { insignia(hecho: hecho, avance: avance).padding(8) }
                Text(verbatim: titulo)
                    .font(.nunito(13, .negrita, relativoA: .footnote))
                    .foregroundStyle(Paleta.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Paleta.surface))
            .shadow(color: Paleta.ink.opacity(0.1), radius: 8, y: 4)
        }
        .buttonStyle(PulsarEscala())
        .accessibilityLabel(titulo)
        .accessibilityValue(hecho ? L("puzzle.hecho") : (avance ? L("puzzle.enCurso") : ""))
    }

    @ViewBuilder
    private func insignia(hecho: Bool, avance: Bool) -> some View {
        let simbolo: String? = hecho ? "checkmark" : (avance ? "ellipsis" : nil)
        if let simbolo {
            Image(systemName: simbolo)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.white)
                .frame(width: 28, height: 28)
                .background(Circle().fill(hecho ? Paleta.mint : Paleta.violet))
                .accessibilityHidden(true)
        }
    }
}
