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
    private let acceso: any AccesoPuzzles
    private let imagenes = CatalogoPuzzle.imagenes()
    private let idioma = Idioma.actual
    private let almacen = AlmacenPuzzle()
    private let demo: (imagen: String, dificultad: Dificultad, colocadas: Int)?

    @AppStorage("puzzle.dificultad") private var dificultadGuardada = Dificultad.piezas9.rawValue
    @State private var ruta: [SeleccionPuzzle] = []
    @State private var aviso: String?
    @Environment(\.horizontalSizeClass) private var claseAncho
    @Environment(\.accessibilityReduceMotion) private var reducir

    public init(acceso: any AccesoPuzzles = AccesoPuzzlesTemporal(), demo: (imagen: String, dificultad: Int, colocadas: Int)? = nil) {
        self.acceso = acceso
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
            .background(Paleta.bg.ignoresSafeArea())
            .navigationDestination(for: SeleccionPuzzle.self) { s in
                if let imagen = imagenes.first(where: { $0.id == s.imagenId }) {
                    let esDemo = demo?.imagen == imagen.id && demo?.dificultad == s.dificultad
                    TableroPuzzleView(imagen: imagen, dificultad: s.dificultad, colocadasDemo: esDemo ? (demo?.colocadas ?? 0) : 0)
                }
            }
            .overlay(alignment: .bottom) { avisoView }
            .onAppear {
                if let d = demo, ruta.isEmpty { ruta = [SeleccionPuzzle(imagenId: d.imagen, dificultad: d.dificultad)] }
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
            ForEach(imagenes) { imagen in
                tarjeta(imagen)
            }
        }
    }

    private func tarjeta(_ imagen: ImagenPuzzle) -> some View {
        let permitido = acceso.puedeJugar(imagen)
        let hecho = almacen.estaCompleto(imagen: imagen.id, dificultad: dificultad)
        let avance = almacen.hayAvance(imagen: imagen.id, dificultad: dificultad)
        let titulo = imagen.pagina.map { sustituir(L("puzzle.paginaDe"), ["t": imagen.titulo[idioma], "n": "\($0)"]) }
            ?? sustituir(L("cuento.portada"), ["t": imagen.titulo[idioma]])
        return Button {
            if permitido {
                ruta.append(SeleccionPuzzle(imagenId: imagen.id, dificultad: dificultad))
            } else {
                mostrarAviso(L("puzzle.bloqueado"))
            }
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
                    .overlay(alignment: .topTrailing) { insignia(permitido: permitido, hecho: hecho, avance: avance).padding(8) }
                    .saturation(permitido ? 1 : 0.5)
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
        .accessibilityValue(permitido ? (hecho ? L("puzzle.hecho") : (avance ? L("puzzle.enCurso") : "")) : L("puzzle.bloqueadoCorto"))
    }

    @ViewBuilder
    private func insignia(permitido: Bool, hecho: Bool, avance: Bool) -> some View {
        let simbolo: String? = !permitido ? "lock.fill" : (hecho ? "checkmark" : (avance ? "ellipsis" : nil))
        if let simbolo {
            Image(systemName: simbolo)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(!permitido ? Paleta.sunInk : Color.white)
                .frame(width: 28, height: 28)
                .background(Circle().fill(!permitido ? Paleta.sun : (hecho ? Paleta.mint : Paleta.violet)))
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private var avisoView: some View {
        if let aviso {
            Text(verbatim: aviso)
                .font(.nunito(15, .negrita, relativoA: .callout))
                .foregroundStyle(Paleta.moonText)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(Capsule().fill(Paleta.night))
                .padding(.bottom, 24)
                .transition(reducir ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                .accessibilityAddTraits(.isStaticText)
        }
    }

    private func mostrarAviso(_ texto: String) {
        withAnimation(reducir ? nil : .snappy) { aviso = texto }
        UIAccessibility.post(notification: .announcement, argument: texto)
        Task {
            try? await Task.sleep(nanoseconds: 2_400_000_000)
            withAnimation(reducir ? nil : .snappy) { aviso = nil }
        }
    }
}
