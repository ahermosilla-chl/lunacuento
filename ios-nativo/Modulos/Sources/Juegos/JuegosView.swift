import SwiftUI
import Contenido
import Diseno

/// Juegos de la pestaña "Juegos".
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
}

/// Pestaña Juegos: tarjetas grandes (Mates, Comprensión, Memorice, Letras). `ruta` permite abrir un juego desde Inicio.
public struct JuegosRaizView: View {
    @Binding var ruta: [Juego]
    @Environment(\.horizontalSizeClass) private var clase

    public init(ruta: Binding<[Juego]>) { _ruta = ruta }

    private var grande: Bool { clase == .regular }

    public var body: some View {
        NavigationStack(path: $ruta) {
            ScrollView {
                VStack(alignment: .leading, spacing: grande ? 28 : 20) {
                    Text(verbatim: T("¡A jugar!", "Let's play!"))
                        .font(.baloo(grande ? 52 : 40, .negrita, relativoA: .largeTitle))
                        .foregroundStyle(Paleta.ink)
                    let columnas = grande ? [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)]
                                          : [GridItem(.flexible())]
                    LazyVGrid(columns: columnas, spacing: grande ? 24 : 16) {
                        ForEach(Juego.allCases, id: \.self) { tarjeta($0) }
                    }
                }
                .padding(.horizontal, grande ? 40 : 20)
                .padding(.top, grande ? 80 : 24)
                .padding(.bottom, 32)
                .frame(maxWidth: 1000)
                .frame(maxWidth: .infinity)
            }
            .background(FondoDecorado(.juegos))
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
    }

    private func tarjeta(_ juego: Juego) -> some View {
        Button {
            Sonidos.tocar(.chispa)
            VozJuegos.decirYLuego(juego.clipNombre) { ruta = [juego] }
        } label: {
            VStack(spacing: 12) {
                Group {
                    switch juego {
                    case .mates: IlustracionMates()
                    case .comprension: IlustracionComprension()
                    case .memorice: IlustracionMemorice()
                    case .letras: IlustracionLetras()
                    }
                }
                .aspectRatio(1.4, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                HStack {
                    Text(verbatim: juego.titulo)
                        .font(.baloo(grande ? 36 : 30, .negrita, relativoA: .title))
                        .foregroundStyle(Paleta.ink)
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
        .accessibilityLabel(juego.titulo)
    }
}

/// Ilustración de Mates (no hay imagen generada): los objetos del juego y "1 2 3".
public struct IlustracionMates: View {
    public init() {}
    public var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            ZStack {
                Paleta.sunSoft
                VStack(spacing: s * 0.04) {
                    HStack(spacing: s * 0.02) {
                        ObjetoMatesView(.manzana).frame(width: s * 0.28)
                        ObjetoMatesView(.estrella).frame(width: s * 0.28)
                        ObjetoMatesView(.globo).frame(width: s * 0.28)
                    }
                    Text(verbatim: "1 2 3")
                        .font(.balooFija(s * 0.26, .negrita))
                        .foregroundStyle(Paleta.violetInk)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
