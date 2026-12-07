import Foundation

/// Progreso de lectura guardado solo en el dispositivo (UserDefaults): página por cuento y último cuento leído.
public struct AlmacenProgreso {
    private let defaults: UserDefaults
    private let claveMapa = "progresoLectura"
    private let claveUltimo = "ultimoCuento"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    private var mapa: [String: Int] {
        defaults.dictionary(forKey: claveMapa) as? [String: Int] ?? [:]
    }

    /// Página (desde 0) en que va el cuento, o nil si no lo empezó.
    public func pagina(de cuentoId: String) -> Int? {
        mapa[cuentoId]
    }

    public func guardar(cuento cuentoId: String, pagina: Int) {
        var nuevo = mapa
        nuevo[cuentoId] = pagina
        defaults.set(nuevo, forKey: claveMapa)
        defaults.set(cuentoId, forKey: claveUltimo)
    }

    /// Al terminar el cuento se borra el progreso (para poder leerlo otra vez desde el inicio).
    public func terminar(cuento cuentoId: String) {
        var nuevo = mapa
        nuevo.removeValue(forKey: cuentoId)
        defaults.set(nuevo, forKey: claveMapa)
        if defaults.string(forKey: claveUltimo) == cuentoId {
            defaults.removeObject(forKey: claveUltimo)
        }
    }

    /// Último cuento empezado y sin terminar.
    public func ultimo() -> (cuentoId: String, pagina: Int)? {
        guard let id = defaults.string(forKey: claveUltimo), let pagina = mapa[id] else { return nil }
        return (id, pagina)
    }
}
