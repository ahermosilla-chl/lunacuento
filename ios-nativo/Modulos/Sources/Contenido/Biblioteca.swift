import Foundation

public enum ErrorContenido: Error {
    case noEncontrado(String)
}

public enum Biblioteca {
    /// Lee `cuentos.json` del paquete.
    public static func cargar() throws -> Catalogo {
        guard let url = Bundle.module.url(forResource: "cuentos", withExtension: "json") else {
            throw ErrorContenido.noEncontrado("cuentos.json")
        }
        return try JSONDecoder().decode(Catalogo.self, from: Data(contentsOf: url))
    }

    /// Catálogo ya cargado para toda la app.
    public static let catalogo: Catalogo = {
        do { return try cargar() } catch { fatalError("No se pudo cargar el contenido: \(error)") }
    }()

    public static func cuento(id: String) -> Cuento? {
        catalogo.cuentos.first { $0.id == id }
    }
}

/// Reemplaza {n} por el nombre del niño o niña.
public func personalizar(_ texto: String, nombre: String) -> String {
    texto.replacingOccurrences(of: "{n}", with: nombre)
}

/// Textos de la interfaz (String Catalog, español e inglés).
public func L(_ clave: String) -> String {
    String(localized: String.LocalizationValue(clave), bundle: Bundle.module)
}
