import Foundation

/// Treinta lunas: cada noche en que se termina un cuento en modo dormir enciende una luna.
/// No hay rachas (saltarse una noche no apaga nada) ni avisos. Solo en el dispositivo (UserDefaults).
public struct TreintaLunas {
    public static let clave = "lc_lunas"
    public static let porCielo = 30

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Noches leídas ("yyyy-MM-dd"), de la más antigua a la más reciente, sin repetir.
    public var noches: [String] { defaults.stringArray(forKey: Self.clave) ?? [] }

    /// Lunas encendidas en el cielo actual (0…30). Al llenar un cielo, el siguiente empieza de nuevo.
    public var encendidas: Int { Self.encendidas(total: noches.count) }

    /// Cielos de treinta lunas ya completos.
    public var cielosCompletos: Int { Self.cielosCompletos(total: noches.count) }

    public static func encendidas(total: Int) -> Int {
        total <= 0 ? 0 : (total - 1) % porCielo + 1
    }

    public static func cielosCompletos(total: Int) -> Int {
        total <= 0 ? 0 : (total - 1) / porCielo
    }

    /// La noche a la que pertenece una hora: hasta las 6 de la mañana cuenta como la noche anterior.
    public static func noche(de fecha: Date, calendario: Calendar = .current) -> String {
        let dia = calendario.date(byAdding: .hour, value: -6, to: fecha) ?? fecha
        let c = calendario.dateComponents([.year, .month, .day], from: dia)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// Enciende la luna de esta noche. Devuelve true si era una noche nueva.
    @discardableResult
    public func registrar(_ fecha: Date = Date(), calendario: Calendar = .current) -> Bool {
        let noche = Self.noche(de: fecha, calendario: calendario)
        var lista = noches
        guard !lista.contains(noche) else { return false }
        lista.append(noche)
        defaults.set(lista, forKey: Self.clave)
        return true
    }
}

/// Ajustes del modo dormir (solo en el dispositivo).
public enum AjustesDormir {
    public static let claveNana = "lc_nana_min"
    public static let opcionesNana = [10, 20, 30]
    public static let nanaPorDefecto = 20

    /// Minutos que suena la nana después del cuento.
    public static func minutosNana(defaults: UserDefaults = .standard) -> Int {
        let m = defaults.integer(forKey: claveNana)
        return opcionesNana.contains(m) ? m : nanaPorDefecto
    }
}
