import SwiftUI

/// Un paso de página pedido por toque, tecla o gesto de accesibilidad.
public struct PasoPagina: Equatable {
    public let direccion: Direccion
    /// false con "Reducir movimiento": la página cambia directo, sin giro.
    public let animado: Bool
}

/// Entradas que pasan página sin arrastrar (toque en los lados, flechas del teclado).
/// Funcionan igual con "Reducir movimiento": solo cambia si el paso se anima.
public enum EntradaPagina {
    public static func paso(_ direccion: Direccion, estado: EstadoLibro, reducirMovimiento: Bool) -> PasoPagina? {
        estado.puede(direccion) ? PasoPagina(direccion: direccion, animado: !reducirMovimiento) : nil
    }

    /// Toca el 40 % derecho: adelante; el 40 % izquierdo: atrás; el centro no hace nada.
    public static func toque(x: CGFloat, ancho: CGFloat, estado: EstadoLibro, reducirMovimiento: Bool) -> PasoPagina? {
        if x > ancho * 0.6 { return paso(.adelante, estado: estado, reducirMovimiento: reducirMovimiento) }
        if x < ancho * 0.4 { return paso(.atras, estado: estado, reducirMovimiento: reducirMovimiento) }
        return nil
    }

    public static func tecla(_ tecla: KeyEquivalent, estado: EstadoLibro, reducirMovimiento: Bool) -> PasoPagina? {
        if tecla == .rightArrow { return paso(.adelante, estado: estado, reducirMovimiento: reducirMovimiento) }
        if tecla == .leftArrow { return paso(.atras, estado: estado, reducirMovimiento: reducirMovimiento) }
        return nil
    }
}

extension Direccion {
    init?(tecla: KeyEquivalent) {
        if tecla == .rightArrow { self = .adelante } else if tecla == .leftArrow { self = .atras } else { return nil }
    }
}
