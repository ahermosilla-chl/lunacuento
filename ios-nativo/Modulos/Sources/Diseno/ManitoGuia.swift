import SwiftUI

/// Gesto que muestra la manito, en coordenadas relativas (0…1) de la vista a la que se aplica.
public enum GestoGuia: Equatable, Sendable {
    case tocar(UnitPoint)
    case arrastrar(desde: UnitPoint, hasta: UnitPoint)
    case trazar([UnitPoint])
}

/// Manito animada que enseña el gesto: la primera vez que se entra (por `clave`) y tras un rato sin
/// actividad. Desaparece al tocar. Con "Reducir movimiento" queda quieta en el punto de inicio.
struct ModificadorManito: ViewModifier {
    let gesto: GestoGuia
    let clave: String
    let reinicio: Int
    let activa: Bool
    let repetir: Bool

    static let espera: TimeInterval = 9
    @State private var visible = false
    @State private var ultimoToque = Date()
    @State private var inicio = Date()
    @Environment(\.accessibilityReduceMotion) private var reducir

    private var claveVista: String { "lc_guia_\(clave)" }

    func body(content: Content) -> some View {
        content
            .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in tocado() })
            .overlay {
                if visible && activa {
                    GeometryReader { geo in
                        TimelineView(.animation(minimumInterval: 1 / 30, paused: reducir)) { t in
                            mano(en: geo.size, tiempo: t.date.timeIntervalSince(inicio))
                        }
                    }
                    .allowsHitTesting(false)
                    .transition(.opacity)
                }
            }
            .onAppear {
                ultimoToque = Date()
                if !UserDefaults.standard.bool(forKey: claveVista) { mostrar() }
            }
            .onChange(of: reinicio) { _, _ in tocado() }
            .task(id: activa) {
                // Revisa cada segundo si pasó un rato sin actividad.
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(1))
                    if repetir, activa, !visible, Date().timeIntervalSince(ultimoToque) > Self.espera { mostrar() }
                }
            }
    }

    private func mostrar() {
        inicio = Date()
        withAnimation(.easeOut(duration: 0.3)) { visible = true }
        UserDefaults.standard.set(true, forKey: claveVista)
    }

    private func tocado() {
        ultimoToque = Date()
        if visible { withAnimation(.easeOut(duration: 0.2)) { visible = false } }
    }

    /// Posición y escala de la mano en el instante `s` (ciclo de 2,4 s).
    private func mano(en tam: CGSize, tiempo s: TimeInterval) -> some View {
        let ciclo = 2.4
        let f = reducir ? 0 : (s.truncatingRemainder(dividingBy: ciclo)) / ciclo
        let (punto, presiona) = posicion(f)
        return Image(systemName: "hand.point.up.left.fill")
            .font(.system(size: 54))
            .foregroundStyle(Paleta.sun)
            .shadow(color: Paleta.ink.opacity(0.35), radius: 4, y: 2)
            .overlay(Image(systemName: "hand.point.up.left").font(.system(size: 54)).foregroundStyle(Paleta.sunInk))
            .scaleEffect(presiona ? 0.85 : 1)
            // La punta del dedo (arriba a la izquierda del símbolo) cae en el punto.
            .position(x: punto.x * tam.width + 18, y: punto.y * tam.height + 24)
            .accessibilityHidden(true)
    }

    private func posicion(_ f: Double) -> (UnitPoint, Bool) {
        switch gesto {
        case .tocar(let p):
            // Dos toques por ciclo.
            let presiona = (0.2..<0.3).contains(f) || (0.5..<0.6).contains(f)
            return (p, presiona)
        case .arrastrar(let a, let b):
            let m = min(max((f - 0.15) / 0.65, 0), 1)
            let suave = m * m * (3 - 2 * m)
            return (UnitPoint(x: a.x + (b.x - a.x) * suave, y: a.y + (b.y - a.y) * suave), f > 0.1 && f < 0.85)
        case .trazar(let puntos):
            guard puntos.count > 1 else { return (puntos.first ?? .center, false) }
            let m = min(max((f - 0.1) / 0.75, 0), 1)
            let x = m * Double(puntos.count - 1)
            let i = min(Int(x), puntos.count - 2)
            let r = x - Double(i)
            let a = puntos[i], b = puntos[i + 1]
            return (UnitPoint(x: a.x + (b.x - a.x) * r, y: a.y + (b.y - a.y) * r), f > 0.05 && f < 0.9)
        }
    }
}

public extension View {
    /// Muestra la manito con `gesto` la primera vez (por `clave`) y tras ~9 s sin tocar.
    /// `reinicio`: cámbialo cuando haya actividad que el toque no detecta (p. ej. un trazo en PencilKit).
    /// `repetir: false`: solo la primera vez (vistas donde el toque no llega a SwiftUI, como el lienzo de Dibujo).
    func manitoGuia(_ gesto: GestoGuia, clave: String, reinicio: Int = 0, activa: Bool = true, repetir: Bool = true) -> some View {
        modifier(ModificadorManito(gesto: gesto, clave: clave, reinicio: reinicio, activa: activa, repetir: repetir))
    }
}
