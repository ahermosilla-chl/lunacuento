import SwiftUI
import Diseno

/// Confeti sutil con los colores de la marca. Con "Reducir movimiento" no se anima: se ve una sola vez, quieto.
struct Confeti: View {
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var inicio = Date()

    private struct Trozo {
        let x: Double, retraso: Double, velocidad: Double, giro: Double, tamano: Double, color: Int, redondo: Bool
    }

    private static let trozos: [Trozo] = {
        var azar = GeneradorSemilla(semilla: 2024)
        func r() -> Double { Double(azar.next() % 10_000) / 10_000 }
        return (0 ..< 46).map { _ in
            Trozo(x: r(), retraso: r() * 0.8, velocidad: 0.22 + r() * 0.18, giro: (r() - 0.5) * 6,
                  tamano: 6 + r() * 7, color: Int(r() * 4.99), redondo: r() > 0.5)
        }
    }()

    private let colores = [Paleta.sun, Paleta.violet, Paleta.rose, Paleta.mint, Paleta.sky]

    var body: some View {
        if reducir {
            Canvas { contexto, tamano in dibujar(contexto, tamano, t: 1.1) }
                .allowsHitTesting(false)
        } else {
            TimelineView(.animation) { linea in
                Canvas { contexto, tamano in
                    dibujar(contexto, tamano, t: linea.date.timeIntervalSince(inicio))
                }
            }
            .allowsHitTesting(false)
        }
    }

    private func dibujar(_ contexto: GraphicsContext, _ tamano: CGSize, t: Double) {
        for trozo in Self.trozos {
            let local = t - trozo.retraso
            guard local > 0 else { continue }
            let progreso = local * trozo.velocidad
            guard progreso < 1.2 else { continue }
            let x = trozo.x * tamano.width + sin(local * 2 + trozo.giro) * 14
            let y = -20 + progreso * (tamano.height + 40)
            var c = contexto
            c.translateBy(x: x, y: y)
            c.rotate(by: .radians(local * trozo.giro))
            c.opacity = max(0, 1 - max(0, progreso - 0.9) * 3)
            let caja = CGRect(x: -trozo.tamano / 2, y: -trozo.tamano / 3, width: trozo.tamano, height: trozo.tamano * 0.66)
            let forma = trozo.redondo ? Path(ellipseIn: caja) : Path(roundedRect: caja, cornerRadius: 2)
            c.fill(forma, with: .color(colores[trozo.color % colores.count]))
        }
    }
}
