import SwiftUI

/// Botón de altavoz: activa o apaga el sonido (se guarda en `lc_sound`).
public struct BotonSonido: View {
    @AppStorage(Sonidos.claveAjuste) private var activo = true
    private let etiquetaActivo: String
    private let etiquetaApagado: String
    private let sobreNoche: Bool

    public init(etiquetaActivo: String, etiquetaApagado: String, sobreNoche: Bool = true) {
        self.etiquetaActivo = etiquetaActivo
        self.etiquetaApagado = etiquetaApagado
        self.sobreNoche = sobreNoche
    }

    public var body: some View {
        Button {
            activo.toggle()
            if activo { Sonidos.tocar(.click) } else { Haptica.toque() }
        } label: {
            Image(systemName: activo ? "speaker.wave.2.fill" : "speaker.slash.fill")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(sobreNoche ? Paleta.moonText : Paleta.violetInk)
                .frame(width: 48, height: 48)
                .background(Circle().fill(sobreNoche ? Paleta.night2 : Paleta.violetSoft))
        }
        .buttonStyle(PulsarEscala(sonido: nil))
        .accessibilityLabel(activo ? etiquetaActivo : etiquetaApagado)
    }
}

/// El libro "respira" apenas en reposo (escala 1 → 1,012). Quieto con "Reducir movimiento".
struct Respirar: ViewModifier {
    let fase: Double
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var arriba = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(arriba && !reducir ? 1.012 : 1)
            .onAppear {
                guard !reducir else { return }
                withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true).delay(fase)) { arriba = true }
            }
    }
}

public extension View {
    /// Respiración suave en reposo; `fase` (segundos) desfasa un libro de otro.
    func respirar(fase: Double = 0) -> some View { modifier(Respirar(fase: fase)) }
}

/// Ráfaga de 6–10 estrellas doradas. Cambia `disparo` para lanzarla. No se ve con "Reducir movimiento".
public struct RafagaEstrellas: View {
    private let disparo: Int
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var inicio: Date?

    public init(disparo: Int) { self.disparo = disparo }

    private static let duracion = 0.9

    public var body: some View {
        Group {
            if reducir {
                Color.clear
            } else {
                TimelineView(.animation(paused: inicio == nil)) { linea in
                    Canvas { contexto, tamano in
                        guard let t0 = inicio else { return }
                        let t = linea.date.timeIntervalSince(t0)
                        guard t >= 0, t < Self.duracion else { return }
                        dibujar(contexto, tamano, progreso: t / Self.duracion)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: disparo) { _, _ in
            let marca = Date()
            inicio = marca
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.duracion + 0.1) { if inicio == marca { inicio = nil } }
        }
    }

    /// Cuántas estrellas salen en cada disparo (6 a 10).
    static func cantidad(_ disparo: Int) -> Int { 6 + abs(disparo) % 5 }

    private func dibujar(_ contexto: GraphicsContext, _ tamano: CGSize, progreso: Double) {
        let n = Self.cantidad(disparo)
        let centro = CGPoint(x: tamano.width / 2, y: tamano.height / 2)
        let alcance = min(tamano.width, tamano.height) * 0.55 + 24
        let salida = 1 - pow(1 - progreso, 3)
        for i in 0 ..< n {
            let angulo = Double(i) / Double(n) * 2 * .pi + Double(disparo % 7) * 0.4
            let radio = alcance * salida * (0.7 + 0.3 * Double((i * 5) % 3) / 2)
            let medida = (7 + Double((i * 3) % 4) * 2.5) * (1 - progreso * 0.4)
            var c = contexto
            c.translateBy(x: centro.x + cos(angulo) * radio, y: centro.y + sin(angulo) * radio)
            c.rotate(by: .radians(progreso * 2 + Double(i)))
            c.opacity = max(0, 1 - progreso * progreso)
            c.fill(Self.estrella(medida), with: .color(Paleta.sun))
        }
    }

    private static func estrella(_ r: Double) -> Path {
        var p = Path()
        for k in 0 ..< 10 {
            let radio = k % 2 == 0 ? r : r * 0.45
            let a = Double(k) / 10 * 2 * .pi - .pi / 2
            let punto = CGPoint(x: cos(a) * radio, y: sin(a) * radio)
            if k == 0 { p.move(to: punto) } else { p.addLine(to: punto) }
        }
        p.closeSubpath()
        return p
    }
}
