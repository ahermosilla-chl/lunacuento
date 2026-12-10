import Foundation

/// Temporizador de los sonidos para dormir (10/20/30 min), con fundido de salida en el último minuto.
/// Es lógica pura: el tiempo entra como parámetro (`ahora`, en segundos de un reloj monótono), así el
/// volumen se calcula del reloj y no de cuántas veces se despertó un `Timer` (en segundo plano pueden
/// llegar tarde; el resultado es el mismo).
/// Cuántas vueltas completas del bucle y cuántos frames sueltos caben en el tiempo que queda.
/// El audio se programa así, sin `.loops`: aunque el temporizador de la app no despierte, el sonido se
/// calla solo a la hora de fin (salvaguarda).
public enum PlanBuffers {
    public static func frames(restante: TimeInterval, tasa: Double, largoBucle: Int) -> (completos: Int, resto: Int) {
        guard largoBucle > 0 else { return (0, 0) }
        let total = max(0, Int((restante * tasa).rounded(.down)))
        return (total / largoBucle, total % largoBucle)
    }
}

public struct TemporizadorSuenio: Equatable, Sendable {
    public static let opciones = [10, 20, 30]
    /// Fundido de salida al final (segundos).
    public static let fundidoSalida: TimeInterval = 60
    /// Fundido de entrada al empezar o reanudar (segundos): evita el golpe al arrancar.
    public static let fundidoEntrada: TimeInterval = 2

    public private(set) var minutos: Int
    /// Solo pruebas: duración en segundos que reemplaza a `minutos`.
    var segundosForzados: TimeInterval?
    /// Tiempo corrido antes de la última reanudación.
    private var acumulado: TimeInterval = 0
    /// Momento de la última reanudación; nil si está en pausa o sin empezar.
    private var desde: TimeInterval?

    public init(minutos: Int) {
        self.minutos = minutos
    }

    public var duracion: TimeInterval { segundosForzados ?? TimeInterval(minutos) * 60 }
    public var enPausa: Bool { desde == nil }

    /// Empieza o sigue contando. No hace nada si ya cuenta.
    public mutating func reanudar(ahora: TimeInterval) {
        guard desde == nil else { return }
        desde = ahora
    }

    /// Congela el tiempo restante.
    public mutating func pausar(ahora: TimeInterval) {
        guard let d = desde else { return }
        acumulado += max(0, ahora - d)
        desde = nil
    }

    /// Vuelve a empezar con otra duración (en pausa, listo para `reanudar`).
    public mutating func reiniciar(minutos: Int) {
        self.minutos = minutos
        segundosForzados = nil
        acumulado = 0
        desde = nil
    }

    public func transcurrido(ahora: TimeInterval) -> TimeInterval {
        min(duracion, acumulado + (desde.map { max(0, ahora - $0) } ?? 0))
    }

    public func restante(ahora: TimeInterval) -> TimeInterval {
        max(0, duracion - transcurrido(ahora: ahora))
    }

    public func terminado(ahora: TimeInterval) -> Bool {
        restante(ahora: ahora) <= 0
    }

    /// Volumen (0…1): sube en `fundidoEntrada` desde la última reanudación y baja con una curva suave
    /// (coseno) en el último minuto, hasta 0 justo al terminar.
    public func volumen(ahora: TimeInterval) -> Float {
        let resto = restante(ahora: ahora)
        guard resto > 0 else { return 0 }
        var v = 1.0
        if resto < Self.fundidoSalida {
            v *= 0.5 - 0.5 * cos(.pi * resto / Self.fundidoSalida)
        }
        if let d = desde {
            v *= min(1, max(0, ahora - d) / Self.fundidoEntrada)
        }
        return Float(v)
    }
}
