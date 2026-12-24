import Foundation

public enum OpcionTemporizador: CaseIterable, Equatable {
    case ninguno, minutos10, minutos20, minutos60, todaLaNoche

    public var minutos: Int? {
        switch self {
        case .ninguno, .todaLaNoche: return nil
        case .minutos10: return 10
        case .minutos20: return 20
        case .minutos60: return 60
        }
    }
}

/// Temporizador de la nana del modo dormir: suena unos minutos y baja sola en el último.
public struct TemporizadorDormir: Equatable {
    public let inicio: Date
    public let duracion: TimeInterval

    public init?(opcion: OpcionTemporizador, inicio: Date = Date()) {
        guard let minutos = opcion.minutos else { return nil }
        self.inicio = inicio
        self.duracion = TimeInterval(minutos * 60)
    }

    /// Con los minutos elegidos en Ajustes.
    public init(minutos: Int, inicio: Date = Date()) {
        self.inicio = inicio
        self.duracion = TimeInterval(max(1, minutos) * 60)
    }

    public func restante(ahora: Date = Date()) -> TimeInterval {
        max(0, duracion - ahora.timeIntervalSince(inicio))
    }

    /// Segundos del final en que el volumen baja poco a poco.
    public static let segundosAtenuacion: TimeInterval = 60

    /// Volumen (0…1): 1 hasta el último minuto, luego baja lineal hasta 0.
    public func volumen(ahora: Date = Date()) -> Float {
        Float(min(1, restante(ahora: ahora) / Self.segundosAtenuacion))
    }

    public func haTerminado(ahora: Date = Date()) -> Bool {
        restante(ahora: ahora) <= 0
    }
}
