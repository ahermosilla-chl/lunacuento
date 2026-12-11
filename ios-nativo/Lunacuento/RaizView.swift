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
    case inicio, estante, lector, dormir, final, diseno, puzzle, puzzlejuego, dibujo, mates, comprension, dormirsonidos, memorice, letras, biblioteca

    static var inicial: Pantalla {
        UserDefaults.standard.string(forKey: "pantalla").flatMap(Pantalla.init(rawValue:)) ?? .inicio
    }
}

struct RaizView: View {
    @AppStorage("nombre") private var nombreGuardado = ""
    @State private var pestana = 0
    @State private var rutaJuegos: [Juego] = []
    /// Pantalla de arranque: solo al abrir la app (no al volver de segundo plano) y no en capturas de CI.
    @State private var arrancando = UserDefaults.standard.string(forKey: "pantalla") == nil
    @State private var entradaVisible = UserDefaults.standard.string(forKey: "pantalla") != nil
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    private let catalogo = Biblioteca.catalogo
    private let idioma = Idioma.actual

    private var nombre: String {
        nombreGuardado.isEmpty ? catalogo.nombrePorDefecto[idioma] : nombreGuardado
    }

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

    /// Inicio y Cuentos: cálida. Puzzle y Juegos: juguetona. Dibujo: tranquila.
    static func seccionMusical(pestana: Int) -> SeccionMusical {
        switch pestana {
        case 2, 4: return .juguetona
        case 3: return .tranquila
        default: return .calida
        }
    }

    /// Etiqueta de pestaña: el ícono de la activa da un saltito al cambiar.
    private func etiqueta(_ titulo: String, _ simbolo: String, _ tag: Int) -> some View {
        Label {
            Text(verbatim: titulo)
        } icon: {
            Image(systemName: simbolo).saltitoSimbolo(activo: pestana == tag)
        }
    }

    @ViewBuilder
    private var contenido: some View {
        switch Pantalla.inicial {
        case .inicio, .estante:
            TabView(selection: $pestana) {
                InicioView(pestana: $pestana, rutaJuegos: $rutaJuegos, nombre: nombre)
                    .tabItem { etiqueta(L("nav.home"), "house.fill", 0) }
                    .tag(0)
                EstanteView(nombre: nombre)
                    .tabItem { etiqueta(L("nav.stories"), "books.vertical.fill", 1) }
                    .tag(1)
                PuzzleRaizView()
                    .tabItem { etiqueta(L("inicio.puzzle"), "puzzlepiece.extension.fill", 2) }
                    .tag(2)
                DibujoRaizView()
                    .tabItem { etiqueta(L("inicio.dibujo"), "paintbrush.pointed.fill", 3) }
                    .tag(3)
                JuegosRaizView(ruta: $rutaJuegos)
                    .tabItem { etiqueta(L("inicio.juegos"), "gamecontroller.fill", 4) }
                    .tag(4)
            }
            .tint(Paleta.violetInk)
            .environment(\.entradaVisible, entradaVisible)
            .overlay {
                if arrancando {
                    ArranqueView {
                        withAnimation(reducirMovimiento ? nil : .easeOut(duration: 0.45)) { arrancando = false }
                        entradaVisible = true // el Inicio entra en cascada
                        MusicaFondo.iniciar()
                    }
                    .transition(.opacity)
                    .zIndex(1)
                }
            }
            .onChange(of: pestana) { _, nueva in
                Sonidos.tocar(.click)
                if let clip = VozJuegos.clipPestana(nueva) { VozJuegos.decir(clip) } // nombre de la pestaña
                MusicaFondo.seccion(Self.seccionMusical(pestana: nueva)) // el color cambia suave en el próximo compás
            }
            .atenderCompra(ingles: Idioma.actual == .en) // candado → portón → compra
            .onAppear {
                if Pantalla.inicial == .estante { pestana = 1 }
                MusicaFondo.seccion(Self.seccionMusical(pestana: pestana))
                if !arrancando { MusicaFondo.iniciar() } // con arranque, la música entra al terminar el logo
            }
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
            MiBibliotecaView(nombre: nombre) {}
        case .dormirsonidos:
            DormirView(nombre: nombre) {}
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

/// Marcador de las pestañas Puzzle y Dibujo hasta que lleguen sus módulos (F3 y F2).
struct PestanaPronto: View {
    let acceso: Acceso

    var body: some View {
        VStack(spacing: 18) {
            if let ui = Ilustraciones.imagen(acceso.imagen) {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 260)
                    .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            }
            Text(verbatim: L(acceso.clave))
                .font(.baloo(34, .negrita, relativoA: .largeTitle))
                .foregroundStyle(Paleta.ink)
            CintaPronto(L("inicio.pronto"))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Paleta.bg)
    }
}
