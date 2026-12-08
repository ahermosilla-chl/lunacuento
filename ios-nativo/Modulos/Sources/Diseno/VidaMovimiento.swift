import SwiftUI

/// Movimiento suave reutilizable. Todo se apaga con "Reducir movimiento" (queda quieto o cambia por fundido).

/// Flota unos puntos arriba y abajo y se inclina un par de grados (íconos de las tarjetas).
struct Flotar: ViewModifier {
    let amplitud: CGFloat
    let grados: Double
    let periodo: Double
    let fase: Double
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var arriba = false

    func body(content: Content) -> some View {
        content
            .offset(y: reducir ? 0 : (arriba ? -amplitud / 2 : amplitud / 2))
            .rotationEffect(.degrees(reducir ? 0 : (arriba ? grados : -grados)))
            .onAppear {
                guard !reducir else { return }
                withAnimation(.easeInOut(duration: periodo).repeatForever(autoreverses: true).delay(fase)) { arriba = true }
            }
    }
}

/// Temblor casi imperceptible (piezas de la bandeja del Puzzle).
struct Temblor: ViewModifier {
    let fase: Double
    var activo = true
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var lado = false

    func body(content: Content) -> some View {
        content
            .rotationEffect(.degrees(reducir || !activo ? 0 : (lado ? 0.8 : -0.8)))
            .offset(x: reducir || !activo ? 0 : (lado ? 0.5 : -0.5))
            .onAppear {
                guard !reducir else { return }
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true).delay(fase)) { lado = true }
            }
    }
}

/// Rebote elástico cada vez que cambia `disparo` (elegir un color, encajar una pieza, tocar una tarjeta).
struct Rebote: ViewModifier {
    let disparo: Int
    let fuerza: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var escala: CGFloat = 1

    func body(content: Content) -> some View {
        content
            .scaleEffect(escala)
            .onChange(of: disparo) { _, _ in
                guard !reducir else { return }
                withAnimation(.easeOut(duration: 0.08)) { escala = 1 - fuerza }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.32)) { escala = 1 }
                }
            }
    }
}

/// Saltito hacia arriba (unos puntos) cada vez que cambia `disparo`.
struct Saltito: ViewModifier {
    let disparo: Int
    let altura: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var arriba = false

    func body(content: Content) -> some View {
        content
            .offset(y: arriba ? -altura : 0)
            .onChange(of: disparo) { _, _ in
                guard !reducir else { return }
                withAnimation(.easeOut(duration: 0.12)) { arriba = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.45)) { arriba = false }
                }
            }
    }
}

/// Saltito del ícono (SF Symbol) cuando `valor` pasa a verdadero (pestaña activa).
struct SaltitoSimbolo: ViewModifier {
    let valor: Bool
    @Environment(\.accessibilityReduceMotion) private var reducir

    func body(content: Content) -> some View {
        if reducir { content } else { content.symbolEffect(.bounce, value: valor) }
    }
}

/// Destello ocasional (cada ~6 s) en la esquina de un botón.
struct DestelloOcasional: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var visible = false

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .topTrailing) {
                Image(systemName: "sparkle")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.white)
                    .shadow(color: Paleta.sunInk.opacity(0.5), radius: 2)
                    .scaleEffect(visible ? 1 : 0.2)
                    .opacity(visible ? 1 : 0)
                    .offset(x: 1, y: -1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .task {
                guard !reducir else { return }
                while !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 6_000_000_000)
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) { visible = true }
                    try? await Task.sleep(nanoseconds: 700_000_000)
                    withAnimation(.easeIn(duration: 0.35)) { visible = false }
                }
            }
    }
}

public extension View {
    /// Un destello brilla de vez en cuando en la esquina.
    func destelloOcasional() -> some View { modifier(DestelloOcasional()) }

    /// Flota ~4 pt y se inclina 1–2°. `fase` (segundos) desfasa unos de otros.
    func flotar(amplitud: CGFloat = 4, grados: Double = 1.5, periodo: Double = 2.6, fase: Double = 0) -> some View {
        modifier(Flotar(amplitud: amplitud, grados: grados, periodo: periodo, fase: fase))
    }

    /// Tiembla apenas (piezas sueltas del Puzzle).
    /// Con `activo` en falso queda quieta (p. ej. la pieza ya encajada).
    func temblar(fase: Double = 0, activo: Bool = true) -> some View { modifier(Temblor(fase: fase, activo: activo)) }

    /// Rebota con resorte cada vez que `disparo` cambia.
    func rebotar(disparo: Int, fuerza: CGFloat = 0.18) -> some View { modifier(Rebote(disparo: disparo, fuerza: fuerza)) }

    /// Da un saltito de `altura` puntos cada vez que `disparo` cambia.
    func saltito(disparo: Int, altura: CGFloat = 8) -> some View { modifier(Saltito(disparo: disparo, altura: altura)) }

    /// Saltito del ícono de la pestaña activa.
    func saltitoSimbolo(activo: Bool) -> some View { modifier(SaltitoSimbolo(valor: activo)) }
}

/// Onda de color que se expande desde un punto (relleno con el balde). Cambia `disparo` para lanzarla.
public struct OndaColor: View {
    private let disparo: Int
    private let centro: CGPoint
    private let color: Color
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var progreso: CGFloat = 1

    public init(disparo: Int, centro: CGPoint, color: Color) {
        self.disparo = disparo
        self.centro = centro
        self.color = color
    }

    public var body: some View {
        Circle()
            .strokeBorder(color.opacity(0.55), lineWidth: 6)
            .frame(width: 260 * progreso, height: 260 * progreso)
            .opacity(Double(1 - progreso))
            .position(centro)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onChange(of: disparo) { _, _ in
                guard !reducir else { return }
                progreso = 0.02
                withAnimation(.easeOut(duration: 0.6)) { progreso = 1 }
            }
    }
}

/// Confeti de colores que cae (2,6 s). Cambia `disparo` para lanzarlo. No se ve con "Reducir movimiento".
public struct ConfetiView: View {
    private let disparo: Int
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var inicio: Date?

    public init(disparo: Int) { self.disparo = disparo }

    private static let duracion = 2.6
    private static let piezas = 46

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
                        Self.dibujar(contexto, tamano, progreso: t / Self.duracion)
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

    /// Posición horizontal (0…1) y velocidad relativa de cada pieza; fija para que cada confeti se vea igual.
    static func semillaPieza(_ i: Int) -> (x: Double, velocidad: Double, giro: Double) {
        let a = Double((i * 7919) % 101) / 100
        let b = Double((i * 104_729) % 97) / 96
        return (a, 0.7 + 0.5 * b, (b - 0.5) * 8)
    }

    private static func dibujar(_ contexto: GraphicsContext, _ tamano: CGSize, progreso: Double) {
        let colores: [Color] = [Paleta.violet, Paleta.sun, Paleta.rose, Paleta.mint, Paleta.sky]
        for i in 0 ..< piezas {
            let s = semillaPieza(i)
            let y = (progreso * s.velocidad * 1.15 - 0.1) * Double(tamano.height)
            let x = s.x * Double(tamano.width) + sin(progreso * 6 + Double(i)) * 18
            var c = contexto
            c.translateBy(x: x, y: y)
            c.rotate(by: .radians(progreso * s.giro * 3))
            c.opacity = progreso > 0.8 ? max(0, (1 - progreso) / 0.2) : 1
            c.fill(Path(CGRect(x: -4, y: -2.5, width: 8, height: 5)), with: .color(colores[i % colores.count]))
        }
    }
}

// MARK: Entrada en cascada del Inicio (tras la pantalla de arranque)

private struct EntradaVisibleClave: EnvironmentKey {
    static let defaultValue = true
}

public extension EnvironmentValues {
    /// Falso mientras está la pantalla de arranque; al pasar a verdadero, los elementos entran en cascada.
    var entradaVisible: Bool {
        get { self[EntradaVisibleClave.self] }
        set { self[EntradaVisibleClave.self] = newValue }
    }
}

/// Entra con rebote cuando `entradaVisible` pasa a verdadero, con un retraso según `orden`.
/// Con "Reducir movimiento" aparece directo, sin cascada.
struct EntradaCascada: ViewModifier {
    let orden: Int
    @Environment(\.entradaVisible) private var visible
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var mostrado = false

    func body(content: Content) -> some View {
        let ver = mostrado || reducir
        content
            .opacity(ver ? 1 : 0)
            .offset(y: ver ? 0 : 30)
            .scaleEffect(ver ? 1 : 0.85)
            .onAppear { if visible { mostrado = true } }
            .onChange(of: visible) { _, ahora in
                guard ahora, !mostrado else { return }
                withAnimation(.spring(response: 0.5, dampingFraction: 0.55).delay(Double(orden) * 0.1)) { mostrado = true }
            }
    }
}

public extension View {
    /// Entra en cascada (saludo, tarjetas, portadas) al terminar el arranque. `orden` escalona la entrada.
    func entradaEnCascada(orden: Int) -> some View { modifier(EntradaCascada(orden: orden)) }
}
