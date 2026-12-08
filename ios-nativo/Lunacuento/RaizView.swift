import SwiftUI
import Contenido
import Diseno
import Puzzle
import Lector

/// Pantallas que se pueden abrir directo con el argumento `-pantalla` (las capturas de CI lo usan).
enum Pantalla: String {
    case inicio, estante, lector, dormir, final, diseno, puzzle, puzzlejuego

    static var inicial: Pantalla {
        UserDefaults.standard.string(forKey: "pantalla").flatMap(Pantalla.init(rawValue:)) ?? .inicio
    }
}

struct RaizView: View {
    @AppStorage("nombre") private var nombreGuardado = ""
    @State private var pestana = 0

    private let catalogo = Biblioteca.catalogo
    private let idioma = Idioma.actual

    private var nombre: String {
        nombreGuardado.isEmpty ? catalogo.nombrePorDefecto[idioma] : nombreGuardado
    }

    var body: some View {
        contenido
            #if DEBUG
            .onAppear(perform: girarSiPiden)
            #endif
    }

    #if DEBUG
    /// Solo para CI: "-orientacion landscape" gira la escena (capturas del iPad horizontal).
    private func girarSiPiden() {
        guard UserDefaults.standard.string(forKey: "orientacion") == "landscape" else { return }
        // La escena tarda en existir: se reintenta unos segundos.
        for retraso in [0.5, 1.5, 3.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + retraso) {
                guard let escena = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return }
                escena.keyWindow?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
                escena.requestGeometryUpdate(.iOS(interfaceOrientations: .landscape)) { _ in }
            }
        }
    }
    #endif

    @ViewBuilder
    private var contenido: some View {
        switch Pantalla.inicial {
        case .inicio, .estante:
            TabView(selection: $pestana) {
                InicioView(pestana: $pestana, nombre: nombre)
                    .tabItem { Label(L("nav.home"), systemImage: "house.fill") }
                    .tag(0)
                EstanteView(nombre: nombre)
                    .tabItem { Label(L("nav.stories"), systemImage: "books.vertical.fill") }
                    .tag(1)
                PuzzleRaizView()
                    .tabItem { Label(L("puzzle.nav"), systemImage: "puzzlepiece.extension.fill") }
                    .tag(2)
            }
            .tint(Paleta.violetInk)
            .onAppear { if Pantalla.inicial == .estante { pestana = 1 } }
        case .puzzle:
            PuzzleRaizView()
        case .puzzlejuego:
            puzzleDirecto
        case .lector, .dormir, .final:
            lectorDirecto
        case .diseno:
            DisenoView()
        }
    }

    /// Puzzle abierto directo para capturas: -puzzleImagen id, -dificultad N, -piezasColocadas N.
    private var puzzleDirecto: some View {
        let ud = UserDefaults.standard
        let imagen = ud.string(forKey: "puzzleImagen") ?? CatalogoPuzzle.imagenes()[0].id
        let dificultad = ud.integer(forKey: "dificultad") == 0 ? 9 : ud.integer(forKey: "dificultad")
        return PuzzleRaizView(demo: (imagen, dificultad, ud.integer(forKey: "piezasColocadas")))
    }

    /// Lector abierto directo para capturas: -pagina N, -cuento id.
    private var lectorDirecto: some View {
        let ud = UserDefaults.standard
        let cuento = ud.string(forKey: "cuento").flatMap(Biblioteca.cuento(id:)) ?? catalogo.cuentos[0]
        let pagina = Pantalla.inicial == .final ? cuento.paginas.count : ud.integer(forKey: "pagina")
        return LectorView(
            cuento: cuento, nombre: nombre, paginaInicial: pagina,
            dormirInicial: Pantalla.inicial == .dormir, conApertura: false
        )
    }
}
