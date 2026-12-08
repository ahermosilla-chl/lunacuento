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

    /// Amplitud (pt) del paralaje con la inclinación del dispositivo. 0 = sin paralaje.
    private let paralaje: CGFloat
    /// Franja superior (pt) que la ilustración no ocupa: se rellena con el color del cielo de arriba.
    /// Sirve para que la luna no quede bajo los íconos de la barra de estado.
    private let margenSuperior: CGFloat
    @StateObject private var movimiento = MovimientoSuave()
    @State private var respira = false
    /// Toques sobre el niño y el zorro: saltito, estrellitas y `.chispa`.
    @State private var toquesHero = 0

    public init(enfoqueX: CGFloat = 0.15, fraccionSuperior: CGFloat? = nil, paralaje: CGFloat = 0, margenSuperior: CGFloat = 0) {
        self.enfoqueX = enfoqueX
        self.fraccionSuperior = fraccionSuperior
        self.paralaje = paralaje
        self.margenSuperior = margenSuperior
    }

    /// Color medio de las filas más altas de la ilustración (cielo nocturno casi liso).
    static let colorSuperior: Color = {
        guard let cg = hero?.cgImage else { return Paleta.night }
        let filas = max(1, cg.height / 40)
        guard let recorte = cg.cropping(to: CGRect(x: 0, y: 0, width: cg.width, height: filas)) else { return Paleta.night }
        var px = [UInt8](repeating: 0, count: 4)
        guard let ctx = CGContext(data: &px, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return Paleta.night }
        ctx.interpolationQuality = .medium
        ctx.draw(recorte, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return Color(.sRGB, red: Double(px[0]) / 255, green: Double(px[1]) / 255, blue: Double(px[2]) / 255)
    }()

    static let hero: UIImage? = {
        guard let url = Bundle.module.url(forResource: "hero-inicio", withExtension: "jpg", subdirectory: "Imagenes") else { return nil }
        return UIImage(contentsOfFile: url.path)
    }()

    public var body: some View {
        ZStack(alignment: .top) {
            if margenSuperior > 0 { Self.colorSuperior }
            ilustracion
                .padding(.top, margenSuperior)
            TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reducirMovimiento)) { linea in
                Canvas { contexto, tamano in
                    let t = linea.date.timeIntervalSinceReferenceDate
                    Self.dibujarEstrellas(&contexto, tamano, t)
                    Self.dibujarLuciernagas(&contexto, tamano, t)
                }
            }
            .allowsHitTesting(false)
        }
        .clipped()
        .accessibilityHidden(true)
    }

    /// Posición de la luna en la ilustración (fracción del ancho y del alto) y su radio (fracción del ancho).
    private static let luna = (x: 0.861, y: 0.169, radio: 0.069)
    /// Zona del niño y el zorro en la ilustración (fracciones del ancho y del alto).
    static let zonaHero = CGRect(x: 0.05, y: 0.40, width: 0.41, height: 0.52)

    /// scaledToFill a mano: cubre todo el marco, pegada abajo (el niño y el zorro) y con el enfoque horizontal elegido.
    /// Con paralaje, la ilustración crece lo justo para que el movimiento nunca deje ver el borde.
    private var ilustracion: some View {
        GeometryReader { geo in
            if let hero = Self.hero {
                let amp: CGFloat = reducirMovimiento ? 0 : paralaje
                let extra = amp * 2
                let escala = max((geo.size.width + extra) / hero.size.width, (geo.size.height + extra) / hero.size.height)
                let ancho = hero.size.width * escala
                let alto = hero.size.height * escala
                let ox = -amp - (ancho - geo.size.width - extra) * enfoqueX + movimiento.x * amp
                let oy = -amp - desplazamientoY(alto: alto, marco: geo.size.height + extra) + movimiento.y * amp
                ZStack(alignment: .topLeading) {
                    Image(uiImage: hero)
                        .resizable()
                        .frame(width: ancho, height: alto)
                    brilloLuna(centro: CGPoint(x: ancho * Self.luna.x, y: alto * Self.luna.y), radio: ancho * Self.luna.radio)
                }
                .frame(width: ancho, height: alto)
                .saltito(disparo: toquesHero, altura: 6)
                .overlay(alignment: .topLeading) { zonaTocable(ancho: ancho, alto: alto) }
                // Respiración muy leve del niño y el zorro (la ilustración entera crece ~1 % desde abajo).
                .scaleEffect(respira && !reducirMovimiento ? 1.012 : 1, anchor: .bottom)
                .offset(x: ox, y: oy)
            } else {
                Paleta.night
            }
        }
        .onAppear {
            guard !reducirMovimiento else { return }
            if paralaje > 0 { movimiento.iniciar() }
            withAnimation(.easeInOut(duration: 4.2).repeatForever(autoreverses: true)) { respira = true }
        }
        .onDisappear { movimiento.detener() }
    }

    /// Tocar al niño y al zorro: el conjunto da un saltito, salen estrellitas y suena `.chispa`.
    private func zonaTocable(ancho: CGFloat, alto: CGFloat) -> some View {
        let z = Self.zonaHero
        return Color.clear
            .contentShape(Rectangle())
            .overlay { RafagaEstrellas(disparo: toquesHero).frame(width: ancho * z.width * 1.2, height: alto * z.height * 1.2) }
            .frame(width: ancho * z.width, height: alto * z.height)
            .offset(x: ancho * z.minX, y: alto * z.minY)
            .onTapGesture {
                toquesHero += 1
                Sonidos.tocar(.chispa)
            }
    }

    /// Brillo de la luna que respira (planos translúcidos, sin degradados). Quieto con "Reducir movimiento".
    private func brilloLuna(centro: CGPoint, radio: CGFloat) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reducirMovimiento)) { linea in
            let t = reducirMovimiento ? 0 : linea.date.timeIntervalSinceReferenceDate
            let respira = reducirMovimiento ? 0.5 : 0.5 + 0.5 * sin(t * 0.9)
            ZStack {
                Circle().fill(Paleta.sun.opacity(0.07 + 0.07 * respira)).frame(width: radio * (3.1 + 0.25 * respira))
                Circle().fill(Paleta.sun.opacity(0.09 + 0.08 * respira)).frame(width: radio * (2.25 + 0.15 * respira))
            }
            .position(centro)
        }
        .allowsHitTesting(false)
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
        for i in 0..<8 {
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
