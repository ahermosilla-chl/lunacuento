import SwiftUI
import Contenido
import Diseno

/// Pestaña Mates: elegir nivel (con las estrellas ganadas) y jugar una sesión de 5 preguntas.
public struct MatesRaizView: View {
    public static let juego = "mates"

    @Environment(\.horizontalSizeClass) private var clase
    @State private var jugando: NivelMates?
    @ObservedObject private var acceso = EstadoAcceso.compartido
    @State private var estrellas: [Int: Int] = [:]
    private let registro: RegistroEstrellas

    public init(registro: RegistroEstrellas = RegistroEstrellas()) { self.registro = registro }

    private var grande: Bool { clase == .regular }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: grande ? 28 : 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: T("¡A contar!", "Let's count!"))
                        .font(.baloo(grande ? 52 : 40, .negrita, relativoA: .largeTitle))
                        .foregroundStyle(Paleta.ink)
                    Text(verbatim: T("Elige tu nivel", "Pick your level"))
                        .font(.nunito(grande ? 22 : 18, .semi, relativoA: .title3))
                        .foregroundStyle(Paleta.muted)
                }
                let columnas = grande ? [GridItem(.flexible(), spacing: 20), GridItem(.flexible(), spacing: 20), GridItem(.flexible(), spacing: 20)]
                                      : [GridItem(.flexible())]
                LazyVGrid(columns: columnas, spacing: grande ? 20 : 16) {
                    ForEach(NivelMates.allCases) { nivel in tarjeta(nivel) }
                }
            }
            .padding(.horizontal, grande ? 40 : 20)
            .padding(.top, grande ? 80 : 24)
            .padding(.bottom, 32)
            .frame(maxWidth: 1100)
            .frame(maxWidth: .infinity)
        }
        .background(FondoDecorado(.juegos))
        .onAppear(perform: cargar)
        .fullScreenCover(item: $jugando, onDismiss: cargar) { nivel in
            SesionPreguntasView(
                juego: Self.juego, nivel: nivel.rawValue, registro: registro,
                nuevaSesion: {
                    var g = GeneradorMates(nivel: nivel)
                    return g.sesion()
                },
                escena: { EscenaMatesView(escena: $0) },
                alVolver: { jugando = nil }
            )
        }
    }

    private func cargar() {
        for n in NivelMates.allCases { estrellas[n.rawValue] = registro.estrellas(juego: Self.juego, nivel: n.rawValue) }
    }

    private static func objetos(_ nivel: NivelMates) -> [ObjetoMates] {
        switch nivel {
        case .uno: return [.manzana]
        case .dos: return [.estrella, .globo]
        case .tres: return [.flor, .manzana, .globo]
        }
    }

    private static func color(_ nivel: NivelMates) -> Color {
        switch nivel {
        case .uno: return Paleta.mintSoft
        case .dos: return Paleta.sunSoft
        case .tres: return Paleta.violetSoft
        }
    }

    private func tarjeta(_ nivel: NivelMates) -> some View {
        let bloqueado = !acceso.abierto(.nivelesMates, NivelMates.allCases.firstIndex(of: nivel) ?? 0)
        let ganadas = estrellas[nivel.rawValue, default: 0]
        return Button {
            if bloqueado { EstadoAcceso.tocarBloqueado(); return }
            Sonidos.tocar(.chispa)
            jugando = nivel
        } label: {
            // iPad (ancho regular): tarjeta vertical, porque en 3 columnas no cabe la fila dibujos + texto + botón
            // y se desbordaba sobre la vecina ("Nivel / 1"). iPhone: una columna, fila horizontal.
            let disposicion = grande ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14)) : AnyLayout(HStackLayout(spacing: 16))
            disposicion {
                HStack(spacing: -10) {
                    ForEach(Array(Self.objetos(nivel).enumerated()), id: \.offset) { _, o in
                        ObjetoMatesView(o).frame(width: grande ? 64 : 52)
                    }
                }
                .frame(width: grande ? 150 : 120, alignment: grande ? .leading : .center)
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: T("Nivel \(nivel.rawValue)", "Level \(nivel.rawValue)"))
                        .font(.baloo(grande ? 32 : 28, .negrita, relativoA: .title))
                        .foregroundStyle(Paleta.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(verbatim: nivel.edades)
                        .font(.nunito(17, .semi))
                        .foregroundStyle(Paleta.muted)
                    HStack(spacing: 4) {
                        ForEach(0..<3, id: \.self) { i in
                            Image(systemName: i < ganadas ? "star.fill" : "star")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(i < ganadas ? Paleta.sunInk : Paleta.muted.opacity(0.6))
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(T("\(ganadas) de 3 estrellas", "\(ganadas) of 3 stars"))
                }
                Spacer(minLength: 0)
                Image(systemName: "play.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Color.white)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(Paleta.violet))
                    .frame(maxWidth: grande ? .infinity : nil, alignment: .trailing)
            }
            .padding(grande ? 20 : 16)
            .frame(maxWidth: .infinity, minHeight: grande ? 150 : 120)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Self.color(nivel)))
            .shadow(color: Paleta.ink.opacity(0.12), radius: 12, y: 8)
        }
        .candado(bloqueado, tamano: 36, etiqueta: EstadoAcceso.etiquetaBloqueado)
        .buttonStyle(PulsarEscala(sonido: nil))
    }
}
