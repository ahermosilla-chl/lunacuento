import SwiftUI

/// Candado suave para lo que se abre con "Lunacuento completo": un candado pequeño en la esquina (nunca
/// la luna, que es dormir). Los cuentos van a color (`aColor`); lo demás, un poco apagado.
/// Sin texto para el niño o la niña; VoiceOver dice "Bloqueado".
struct ModificadorCandado: ViewModifier {
    let bloqueado: Bool
    let tamano: CGFloat
    let etiqueta: String
    var aColor = false

    func body(content: Content) -> some View {
        content
            .opacity(bloqueado && !aColor ? 0.55 : 1)
            .overlay(alignment: .topTrailing) {
                if bloqueado {
                    Image(systemName: "lock.fill")
                        .font(.system(size: tamano * 0.5, weight: .bold))
                        .foregroundStyle(Paleta.sunInk)
                        .frame(width: tamano, height: tamano)
                        .background(Circle().fill(Paleta.sun))
                        .overlay(Circle().strokeBorder(Color.white, lineWidth: 2))
                        .shadow(color: Paleta.ink.opacity(0.18), radius: 3, y: 2)
                        .offset(x: tamano * 0.25, y: -tamano * 0.25)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityValue(bloqueado ? etiqueta : "")
    }
}

public extension View {
    /// `etiqueta`: lo que dice VoiceOver (lo pasa quien lo usa, en su idioma).
    func candado(_ bloqueado: Bool, tamano: CGFloat = 30, etiqueta: String, aColor: Bool = false) -> some View {
        modifier(ModificadorCandado(bloqueado: bloqueado, tamano: tamano, etiqueta: etiqueta, aColor: aColor))
    }
}
