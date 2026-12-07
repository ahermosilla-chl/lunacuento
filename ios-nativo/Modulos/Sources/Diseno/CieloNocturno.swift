import SwiftUI

/// Cielo de noche vivo: la ilustración del hero a sangre completa (la luna es la de la ilustración),
/// con estrellas que titilan y luciérnagas encima. Con "Reducir movimiento" queda quieto.
public struct CieloNocturno: View {
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    /// 0 = muestra el borde izquierdo de la ilustración, 1 = el derecho (cuando el marco es más angosto que ella).
    private let enfoqueX: CGFloat
    /// nil = pegada abajo. Un valor 0...1 coloca esa fracción de la altura de la ilustración en el borde superior
    /// (en pantallas anchas deja ver la cara del niño y las torres del castillo sin recortar la cabeza).
    private let fraccionSuperior: CGFloat?

    public init(enfoqueX: CGFloat = 0.15, fraccionSuperior: CGFloat? = nil) {
        self.enfoqueX = enfoqueX
        self.fraccionSuperior = fraccionSuperior
    }

    static let hero: UIImage? = {
        guard let url = Bundle.module.url(forResource: "hero-inicio", withExtension: "jpg", subdirectory: "Imagenes") else { return nil }
        return UIImage(contentsOfFile: url.path)
    }()

    public var body: some View {
        ZStack {
            ilustracion
            TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reducirMovimiento)) { linea in
                Canvas { contexto, tamano in
                    let t = linea.date.timeIntervalSinceReferenceDate
                    Self.dibujarEstrellas(&contexto, tamano, t)
                    Self.dibujarLuciernagas(&contexto, tamano, t)
                }
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    /// scaledToFill a mano: cubre todo el marco, pegada abajo (el niño y el zorro) y con el enfoque horizontal elegido.
    private var ilustracion: some View {
        GeometryReader { geo in
            if let hero = Self.hero {
                let escala = max(geo.size.width / hero.size.width, geo.size.height / hero.size.height)
                let ancho = hero.size.width * escala
                let alto = hero.size.height * escala
                Image(uiImage: hero)
                    .resizable()
                    .frame(width: ancho, height: alto)
                    .offset(x: -(ancho - geo.size.width) * enfoqueX, y: -desplazamientoY(alto: alto, marco: geo.size.height))
            } else {
                Paleta.night
            }
        }
    }

    private func desplazamientoY(alto: CGFloat, marco: CGFloat) -> CGFloat {
        let maximo = max(alto - marco, 0)
        guard let f = fraccionSuperior else { return maximo }
        return min(max(f * alto, 0), maximo)
    }

    /// Número pseudoaleatorio estable (0...1) para un índice.
    private static func azar(_ i: Int, _ sal: Double) -> Double {
        let v = sin(Double(i) * 12.9898 + sal * 78.233) * 43758.5453
        return v - v.rounded(.down)
    }

    private static func dibujarEstrellas(_ contexto: inout GraphicsContext, _ tamano: CGSize, _ t: Double) {
        for i in 0..<60 {
            let x = azar(i, 1) * tamano.width
            let y = azar(i, 2) * tamano.height * 0.5
            let radio = 0.8 + azar(i, 3) * 1.6
            let brillo = 0.35 + 0.65 * (0.5 + 0.5 * sin(t * (0.6 + azar(i, 4)) + azar(i, 5) * 6.28))
            let rect = CGRect(x: x - radio, y: y - radio, width: radio * 2, height: radio * 2)
            contexto.fill(Path(ellipseIn: rect), with: .color(Paleta.moonText.opacity(brillo * 0.9)))
        }
    }

    private static func dibujarLuciernagas(_ contexto: inout GraphicsContext, _ tamano: CGSize, _ t: Double) {
        for i in 0..<7 {
            let baseX = 0.1 + azar(i, 7) * 0.8
            let baseY = 0.35 + azar(i, 8) * 0.5
            let x = (baseX + 0.04 * sin(t * 0.3 + Double(i))) * tamano.width
            let y = (baseY + 0.03 * cos(t * 0.25 + Double(i) * 1.7)) * tamano.height
            let luz = 0.45 + 0.55 * (0.5 + 0.5 * sin(t * 1.1 + Double(i) * 2.1))
            let halo = CGRect(x: x - 9, y: y - 9, width: 18, height: 18)
            contexto.fill(Path(ellipseIn: halo), with: .color(Paleta.sun.opacity(0.16 * luz)))
            let punto = CGRect(x: x - 2.5, y: y - 2.5, width: 5, height: 5)
            contexto.fill(Path(ellipseIn: punto), with: .color(Paleta.sun.opacity(0.4 + 0.6 * luz)))
        }
    }
}
