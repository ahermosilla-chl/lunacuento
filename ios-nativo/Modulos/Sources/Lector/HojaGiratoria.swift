import SwiftUI

/// Hoja que gira en 3D sobre un borde (el lomo). Con |ángulo| > 90° muestra el dorso (o nada, si `ocultarDorso`).
/// Es `Animatable`: SwiftUI interpola el ángulo y la hoja cambia de cara sola a mitad del giro.
struct HojaGiratoria<Frente: View, Dorso: View>: View, Animatable {
    var angulo: Double
    let ancla: UnitPoint
    let ocultarDorso: Bool
    let frente: Frente
    let dorso: Dorso

    var animatableData: Double {
        get { angulo }
        set { angulo = newValue }
    }

    var body: some View {
        Group {
            if abs(angulo) <= 90 {
                frente
            } else if ocultarDorso {
                Color.clear
            } else {
                dorso.scaleEffect(x: -1, y: 1)
            }
        }
        .rotation3DEffect(.degrees(angulo), axis: (x: 0, y: 1, z: 0), anchor: ancla, perspective: 0.45)
    }
}
