import SwiftUI
import Contenido
import Diseno
import Puzzle
import Dibujo
import Lector
import Juegos
import Dormir
import Compras

/// Pantallas que se pueden abrir directo con el argumento `-pantalla` (las capturas de CI lo usan).
enum Pantalla: String {
    case inicio, estante, lector, dormir, final, diseno, puzzle, puzzlejuego, dibujo, mates, comprension, dormirsonidos, memorice, letras, biblioteca, jugar, lunas, ajustes

    static var inicial: Pantalla {
        UserDefaults.standard.string(forKey: "pantalla").flatMap(Pantalla.init(rawValue:)) ?? .inicio
    }
}

/// Raíz (1.3): sin barra de pestañas. El Inicio es la portada de un cuento; Cuentos, Pintar y Jugar se abren
/// desde ahí a pantalla completa.
struct RaizView: View {
    /// Pantalla de arranque: solo al abrir la app (no al volver de segundo plano) y no en capturas de CI.
    @State private var arrancando = UserDefaults.standard.string(forKey: "pantalla") == nil
    @State private var entradaVisible = UserDefaults.standard.string(forKey: "pantalla") != nil
    @State private var rutaJuegos: [Juego] = []
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    private let catalogo = Biblioteca.catalogo

    var body: some View {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "forzarHorizontal") {
            // Solo CI: el simulador no gira, así que se dibuja la app en un lienzo horizontal (alto×ancho)
            // girado 90°; capturas.sh endereza luego el PNG. Así se ve la disposición horizontal real.
            GeometryReader { geo in
                contenido
                    .frame(width: geo.size.height, height: geo.size.width)
                    .rotationEffect(.degrees(90))
                    .frame(width: geo.size.width, height: geo.size.height)
            }
            .ignoresSafeArea()
        } else {
            contenido.onAppear(perform: girarSiPiden)
        }
        #else
        contenido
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
        case .inicio:
            InicioView()
                .environment(\.entradaVisible, entradaVisible)
                .overlay {
                    if arrancando {
                        ArranqueView {
                            withAnimation(reducirMovimiento ? nil : .easeOut(duration: 0.45)) { arrancando = false }
                            entradaVisible = true
                            MusicaFondo.iniciar()
                        }
                        .transition(.opacity)
                        .zIndex(1)
                    }
                }
                .atenderCompra(ingles: Idioma.actual == .en) // candado → portón → compra
                .onAppear {
                    MusicaFondo.ambito(.inicio)
                    if !arrancando { MusicaFondo.iniciar() } // con arranque, la música entra al terminar el logo
                }
        case .estante:
            EstanteView().atenderCompra(ingles: Idioma.actual == .en)
        case .jugar:
            JuegosRaizView(ruta: $rutaJuegos, puzzle: { AnyView(PuzzleRaizView()) })
        case .puzzle:
            PuzzleRaizView()
        case .puzzlejuego:
            puzzleDirecto
        case .dibujo:
            // Capturas: -dibujoDemo libre | galeria | <id de lámina>.
            DibujoRaizView(demo: UserDefaults.standard.string(forKey: "dibujoDemo"))
        case .lector, .dormir, .final:
            lectorDirecto
        case .diseno:
            DisenoView()
        case .mates:
            MatesRaizView()
        case .comprension:
            ComprensionRaizView()
        case .memorice:
            NavigationStack { MemoriceRaizView(semilla: 7) }
        case .letras:
            NavigationStack { LetrasRaizView(letraInicial: UserDefaults.standard.string(forKey: "letra")) }
        case .biblioteca:
            MiBibliotecaView {}
        case .dormirsonidos:
            DormirView {}
        case .lunas:
            TreintaLunasView()
        case .ajustes:
            AjustesView()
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
            cuento: cuento, paginaInicial: pagina,
            // -dormirDemo YES con -pantalla final: la pantalla "Buenas noches" (capturas).
            dormirInicial: Pantalla.inicial == .dormir || ud.bool(forKey: "dormirDemo"), conApertura: false
        )
    }
}
