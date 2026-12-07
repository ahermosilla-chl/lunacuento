import Foundation

public enum OpcionTemporizador: CaseIterable, Equatable {
    case ninguno, minutos10, minutos20

    public var minutos: Int? {
        switch self {
        case .ninguno: return nil
        case .minutos10: return 10
        case .minutos20: return 20
        }
    }
}

/// Temporizador del modo dormir: 10 o 20 minutos, o ninguno.
public struct TemporizadorDormir: Equatable {
    public let inicio: Date
    public let duracion: TimeInterval

    public init?(opcion: OpcionTemporizador, inicio: Date = Date()) {
        guard let minutos = opcion.minutos else { return nil }
        self.inicio = inicio
        self.duracion = TimeInterval(minutos * 60)
    }

    public func restante(ahora: Date = Date()) -> TimeInterval {
        max(0, duracion - ahora.timeIntervalSince(inicio))
    }

    public func haTerminado(ahora: Date = Date()) -> Bool {
        restante(ahora: ahora) <= 0
    }
}
