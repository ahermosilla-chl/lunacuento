import Foundation

/// Guarda en el dispositivo el puzzle en curso por imagen y dificultad, y los puzzles terminados.
public struct AlmacenPuzzle {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    static func clave(imagen: String, dificultad: Dificultad) -> String {
        "lc_puzzle.\(imagen).\(dificultad.rawValue)"
    }

    private static let claveCompletados = "lc_puzzle_hechos"

    public func guardar(_ estado: EstadoPuzzle, imagen: String) {
        guard !estado.completo, let datos = try? JSONEncoder().encode(estado) else { return }
        defaults.set(datos, forKey: Self.clave(imagen: imagen, dificultad: estado.dificultad))
    }

    /// El puzzle guardado, o nil si no hay o está dañado.
    public func cargar(imagen: String, dificultad: Dificultad) -> EstadoPuzzle? {
        guard let datos = defaults.data(forKey: Self.clave(imagen: imagen, dificultad: dificultad)),
              let estado = try? JSONDecoder().decode(EstadoPuzzle.self, from: datos),
              estado.dificultad == dificultad,
              estado.posiciones.count == dificultad.piezas,
              estado.encajadas.count == dificultad.piezas
        else { return nil }
        return estado
    }

    public func borrar(imagen: String, dificultad: Dificultad) {
        defaults.removeObject(forKey: Self.clave(imagen: imagen, dificultad: dificultad))
    }

    /// Al terminar: se olvida el avance y se anota el puzzle como hecho.
    public func marcarCompleto(imagen: String, dificultad: Dificultad) {
        borrar(imagen: imagen, dificultad: dificultad)
        var hechos = completados()
        hechos.insert("\(imagen).\(dificultad.rawValue)")
        defaults.set(Array(hechos).sorted(), forKey: Self.claveCompletados)
    }

    public func estaCompleto(imagen: String, dificultad: Dificultad) -> Bool {
        completados().contains("\(imagen).\(dificultad.rawValue)")
    }

    public func completados() -> Set<String> {
        Set(defaults.stringArray(forKey: Self.claveCompletados) ?? [])
    }

    public func hayAvance(imagen: String, dificultad: Dificultad) -> Bool {
        cargar(imagen: imagen, dificultad: dificultad).map { $0.colocadas > 0 } ?? false
    }
}
