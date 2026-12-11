import SwiftUI

/// Motivo de fondo de cada sección, para que se reconozca sin leer.
public enum MotivoFondo: Sendable {
    case cuentos   // luna y estrellas
    case puzzle    // nubes
    case dibujo    // hojas
    case juegos    // estrellitas

    fileprivate var simbolos: [String] {
        switch self {
        case .cuentos: return ["moon.fill", "star.fill", "sparkle", "star.fill", "cloud.fill", "sparkle"]
        case .puzzle: return ["cloud.fill", "cloud.fill", "sparkle", "cloud.fill", "star.fill", "cloud.fill"]
        case .dibujo: return ["leaf.fill", "leaf.fill", "sparkle", "leaf.fill", "cloud.fill", "leaf.fill"]
        case .juegos: return ["star.fill", "sparkle", "star.fill", "cloud.fill", "star.fill", "sparkle"]
        }
    }

    fileprivate var colores: [Color] {
        switch self {
        case .cuentos: return [Paleta.sun, Paleta.violet, Paleta.sun, Paleta.grape, Paleta.sky, Paleta.violet]
        case .puzzle: return [Paleta.sky, Paleta.violet, Paleta.sun, Paleta.sky, Paleta.rose, Paleta.grape]
        case .dibujo: return [Paleta.mint, Paleta.mint, Paleta.sun, Paleta.mint, Paleta.sky, Paleta.mint]
        case .juegos: return [Paleta.sun, Paleta.violet, Paleta.rose, Paleta.sky, Paleta.sun, Paleta.mint]
        }
    }
}

/// Fondo claro con motivos suaves en los bordes (baja opacidad, colores de los tokens, sin degradados ni
/// emojis). Una nube cruza muy lento por arriba y las estrellas parpadean; con "Reducir movimiento" todo
/// queda quieto. No recibe toques y queda detrás del contenido.
public struct FondoDecorado: View {
    private let motivo: MotivoFondo
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var brillo = false
    @State private var avance = false

    public init(_ motivo: MotivoFondo) { self.motivo = motivo }

    /// Posiciones en los bordes (fracción del ancho/alto) y tamaño relativo.
    private static let lugares: [(x: CGFloat, y: CGFloat, tam: CGFloat, giro: Double)] = [
        (0.06, 0.05, 1.0, -12), (0.94, 0.12, 0.7, 10), (0.04, 0.48, 0.55, 0),
        (0.97, 0.58, 0.8, -8), (0.08, 0.93, 0.75, 14), (0.92, 0.95, 0.6, -6),
    ]

    public var body: some View {
        GeometryReader { geo in
            let base = min(geo.size.width, geo.size.height) * 0.16
            ZStack {
                Paleta.bg
                ForEach(0..<Self.lugares.count, id: \.self) { i in
                    let l = Self.lugares[i]
                    let simbolo = motivo.simbolos[i]
                    let parpadea = simbolo.contains("star") || simbolo == "sparkle"
                    Image(systemName: simbolo)
                        .font(.system(size: min(base * l.tam, 90)))
                        .foregroundStyle(motivo.colores[i])
                        .rotationEffect(.degrees(l.giro))
                        .opacity(parpadea && brillo && !reducir ? 0.08 : 0.16)
                        .position(x: geo.size.width * l.x, y: geo.size.height * l.y)
                }
                // Nube que pasa por arriba, muy lenta (70 s de lado a lado).
                Image(systemName: "cloud.fill")
                    .font(.system(size: min(base * 0.8, 70)))
                    .foregroundStyle(Paleta.sky)
                    .opacity(0.12)
                    .position(x: avance && !reducir ? geo.size.width + 60 : (reducir ? geo.size.width * 0.5 : -60),
                              y: geo.size.height * 0.2)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            guard !reducir else { return }
            withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) { brillo = true }
            withAnimation(.linear(duration: 70).repeatForever(autoreverses: false)) { avance = true }
        }
    }
}
