import Foundation

/// Progreso de lectura guardado solo en el dispositivo (UserDefaults): página por cuento, último cuento,
/// favoritos y leídos (Mi biblioteca).
public struct AlmacenProgreso {
    private let defaults: UserDefaults
    private let claveMapa = "progresoLectura"
    private let claveUltimo = "ultimoCuento"
    static let claveFavoritos = "favoritos"
    static let claveLeidos = "leidos"

    /// Todas las claves (para "Borrar progreso" en Ajustes).
    public static let claves = ["progresoLectura", "ultimoCuento", claveFavoritos, claveLeidos]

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

    /// Al terminar el cuento se borra el progreso (para poder leerlo otra vez desde el inicio) y queda como leído.
    public func terminar(cuento cuentoId: String) {
        agregar(cuentoId, a: Self.claveLeidos)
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

    // MARK: Mi biblioteca

    /// Ids en el orden en que se agregaron (el último, al final).
    private func lista(_ clave: String) -> [String] { defaults.stringArray(forKey: clave) ?? [] }

    private func agregar(_ id: String, a clave: String) {
        var l = lista(clave)
        l.removeAll { $0 == id }
        l.append(id)
        defaults.set(l, forKey: clave)
    }

    /// Favoritos, del más reciente al más antiguo.
    public func favoritos() -> [String] { lista(Self.claveFavoritos).reversed() }

    /// Leídos (terminados al menos una vez), del más reciente al más antiguo.
    public func leidos() -> [String] { lista(Self.claveLeidos).reversed() }

    public func esFavorito(_ cuentoId: String) -> Bool { lista(Self.claveFavoritos).contains(cuentoId) }

    /// Agrega o quita de favoritos. Devuelve si quedó como favorito.
    @discardableResult
    public func alternarFavorito(_ cuentoId: String) -> Bool {
        if esFavorito(cuentoId) {
            defaults.set(lista(Self.claveFavoritos).filter { $0 != cuentoId }, forKey: Self.claveFavoritos)
            return false
        }
        agregar(cuentoId, a: Self.claveFavoritos)
        return true
    }

    /// Borra todo el progreso de lectura, los favoritos y los leídos.
    public func borrarTodo() {
        Self.claves.forEach(defaults.removeObject(forKey:))
    }

    /// Prefijos del progreso de los juegos (Puzzle, estrellas de Mates y Comprensión, Memorice, Letras).
    static let prefijosJuegos = ["lc_puzzle", "lc_juegos_estrellas_", "lc_memorice_", "lc_letras_"]

    /// "Borrar progreso" de Ajustes: lectura, favoritos, leídos, las treinta lunas y el progreso de los juegos.
    /// No toca el nombre, el idioma, el sonido ni los dibujos guardados.
    public func borrarProgresoDeLaApp() {
        borrarTodo()
        defaults.removeObject(forKey: TreintaLunas.clave)
        for clave in defaults.dictionaryRepresentation().keys
        where Self.prefijosJuegos.contains(where: { clave.hasPrefix($0) }) {
            defaults.removeObject(forKey: clave)
        }
    }
}
