import SwiftUI
import Contenido
import Diseno

/// Juegos detrás de "Jugar".
public enum Juego: String, Hashable, CaseIterable {
    case mates, comprension, memorice, letras

    public var titulo: String {
        switch self {
        case .mates: return T("Mates", "Math")
        case .comprension: return T("Comprensión", "Quiz")
        case .memorice: return T("Memorice", "Memory")
        case .letras: return T("Letras", "Letters")
        }
    }

    /// Ilustraciones del paquete que representan el juego (nada de dibujos planos ni recuadros de color):
    /// portadas para Memorice (son sus figuras) y fichas de fondo blanco para los demás.
    var ilustraciones: [String] {
        switch self {
        case .mates: return ["item-manzana", "item-manzana", "item-manzana"]
        case .comprension: return ["animal-conejo", "item-zanahoria"]
        case .memorice: return ["portada-lampara-de-la-luna", "portada-tilo-y-las-moras", "portada-dragon-que-no-podia-dormir"]
        case .letras: return ["animal-abeja"]
        }
    }

    /// Letra o signo grande junto a las fichas (se reconoce sin leer).
    var signo: String? {
        switch self {
        case .letras: return "A"
        case .comprension: return "?"
        default: return nil
        }
    }
}

/// "Jugar": Puzzle, Memorice, Letras, Mates y Comprensión en tarjetas grandes con ilustraciones de los
/// cuentos. `ruta` permite abrir un juego directo; `puzzle` es la sección Puzzle (otro módulo), que se
/// abre a pantalla completa.
public struct JuegosRaizView: View {
    @Binding var ruta: [Juego]
    private let puzzle: (() -> AnyView)?
    @State private var puzzleAbierto = false
    @Environment(\.horizontalSizeClass) private var clase

    public init(ruta: Binding<[Juego]>, puzzle: (() -> AnyView)? = nil) {
        _ruta = ruta
        self.puzzle = puzzle
    }

    private var grande: Bool { clase == .regular }

    public var body: some View {
        NavigationStack(path: $ruta) {
            ScrollView {
                VStack(alignment: .leading, spacing: grande ? 28 : 20) {
                    CabeceraSeccion(L("jugar.titulo"), volver: L("reader.back"))
                    let columnas = grande ? [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)]
                                          : [GridItem(.flexible())]
                    LazyVGrid(columns: columnas, spacing: grande ? 24 : 16) {
                        if puzzle != nil {
                            tarjeta(L("jugar.puzzle"), ilustraciones: ["acceso-puzzle"]) {
                                VozJuegos.decirYLuego("sec-puzzle") { puzzleAbierto = true }
                            }
                        }
                        ForEach([Juego.memorice, .letras, .mates, .comprension], id: \.self) { juego in
                            tarjeta(juego.titulo, ilustraciones: juego.ilustraciones, signo: juego.signo) {
                                VozJuegos.decirYLuego(juego.clipNombre) { ruta = [juego] }
                            }
                        }
                    }
                }
                .padding(.horizontal, grande ? 40 : 20)
                .padding(.top, grande ? 28 : 16)
                .padding(.bottom, 32)
                .frame(maxWidth: 1000)
                .frame(maxWidth: .infinity)
            }
            .background(FondoDecorado(.juegos))
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Juego.self) { juego in
                Group { switch juego {
                case .mates: MatesRaizView()
                case .comprension: ComprensionRaizView()
                case .memorice: MemoriceRaizView()
                case .letras: LetrasRaizView()
                } }
                .onAppear { PausaDormir.pausarSiSuena() } // juegos con voz: Dormir no suena encima
            }
        }
        .tint(Paleta.violetInk)
        .fullScreenCover(isPresented: $puzzleAbierto) {
            if let puzzle {
                puzzle().environment(\.cerrarSeccion, { puzzleAbierto = false })
            }
        }
    }

    private func tarjeta(_ titulo: String, ilustraciones: [String], signo: String? = nil, accion: @escaping () -> Void) -> some View {
        Button {
            Sonidos.tocar(.chispa)
            accion()
        } label: {
            VStack(spacing: 12) {
                IlustracionJuego(nombres: ilustraciones, signo: signo)
                    .aspectRatio(1.6, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                HStack {
                    Text(verbatim: titulo)
                        .font(.baloo(grande ? 36 : 30, .negrita, relativoA: .title))
                        .foregroundStyle(Paleta.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Spacer(minLength: 0)
                    Image(systemName: "play.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Color.white)
                        .frame(width: 56, height: 56)
                        .background(Circle().fill(Paleta.violet))
                }
                .padding(.horizontal, 6)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Paleta.surface))
            .shadow(color: Paleta.ink.opacity(0.12), radius: 12, y: 8)
        }
        .buttonStyle(PulsarEscala(sonido: nil))
        .accessibilityLabel(titulo)
    }
}

/// Ilustración de una tarjeta de juego: imágenes del paquete en fila. Las ilustraciones de cuento van a
/// sangre; las fichas (animales y objetos, de fondo blanco) van enteras sobre blanco, con su signo al lado.
struct IlustracionJuego: View {
    let nombres: [String]
    var signo: String?

    private var sonFichas: Bool { nombres.allSatisfy { $0.hasPrefix("item-") || $0.hasPrefix("animal-") } }

    var body: some View {
        GeometryReader { g in
            if sonFichas {
                HStack(spacing: g.size.width * 0.02) {
                    if let signo {
                        Text(verbatim: signo)
                            .font(.baloo(g.size.height * 0.62, .negrita))
                            .foregroundStyle(Color(red: 0.31, green: 0.25, blue: 0.84)) // violeta tinta, también de noche (va sobre blanco)
                            .minimumScaleFactor(0.5)
                    }
                    ForEach(Array(nombres.enumerated()), id: \.offset) { _, n in
                        if let ui = Ilustraciones.imagen(n) {
                            Image(uiImage: ui).resizable().scaledToFit()
                        }
                    }
                }
                .padding(.vertical, g.size.height * 0.08)
                .padding(.horizontal, g.size.width * 0.06)
                .frame(width: g.size.width, height: g.size.height)
                .background(Color.white)
            } else {
                let w = g.size.width / CGFloat(max(1, nombres.count))
                HStack(spacing: 0) {
                    ForEach(Array(nombres.enumerated()), id: \.offset) { _, n in
                        ZStack {
                            Paleta.violetSoft
                            if let ui = Ilustraciones.imagen(n) { Image(uiImage: ui).resizable().scaledToFill() }
                        }
                        .frame(width: w, height: g.size.height)
                        .clipped()
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }
}
