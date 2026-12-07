import CoreGraphics

public enum Direccion: Equatable {
    case adelante, atras
}

/// Página en que va el libro. `indice == total` es la pantalla final ("Leer otra vez").
public struct EstadoLibro: Equatable {
    public let total: Int
    public private(set) var indice: Int

    public init(total: Int, indice: Int = 0) {
        self.total = total
        self.indice = min(max(indice, 0), total)
    }

    public var esFinal: Bool { indice >= total }
    public var puedeAvanzar: Bool { indice < total }
    public var puedeRetroceder: Bool { indice > 0 }

    public mutating func avanzar() {
        if puedeAvanzar { indice += 1 }
    }

    public mutating func retroceder() {
        if puedeRetroceder { indice -= 1 }
    }

    public mutating func reiniciar() {
        indice = 0
    }

    public func puede(_ direccion: Direccion) -> Bool {
        direccion == .adelante ? puedeAvanzar : puedeRetroceder
    }
}

public enum DecisionGesto: Equatable {
    case completar, volver
}

/// Lógica del gesto de pasar página (sin vistas, para poder probarla).
public enum GestoPagina {
    /// Si la hoja pasó este fracción del ancho, termina de pasar.
    public static let umbral: CGFloat = 0.35
    /// Velocidad (pt/s) a partir de la cual un golpe de dedo pasa la hoja aunque no llegue al umbral.
    public static let velocidadRapida: CGFloat = 600

    /// Fracción 0...1 de la hoja que ha avanzado según el desplazamiento horizontal.
    public static func progreso(desplazamiento: CGFloat, ancho: CGFloat) -> CGFloat {
        guard ancho > 0 else { return 0 }
        return min(max(abs(desplazamiento) / ancho, 0), 1)
    }

    /// Arrastrar hacia la izquierda pasa hacia adelante; hacia la derecha, hacia atrás.
    public static func direccion(desplazamiento: CGFloat) -> Direccion? {
        if desplazamiento < 0 { return .adelante }
        if desplazamiento > 0 { return .atras }
        return nil
    }

    public static func decidir(desplazamiento: CGFloat, velocidad: CGFloat, ancho: CGFloat) -> DecisionGesto {
        let avance = progreso(desplazamiento: desplazamiento, ancho: ancho)
        let direccion = direccion(desplazamiento: desplazamiento)
        let golpe = (direccion == .adelante && velocidad < -velocidadRapida)
            || (direccion == .atras && velocidad > velocidadRapida)
        return (avance >= umbral || golpe) ? .completar : .volver
    }
}
