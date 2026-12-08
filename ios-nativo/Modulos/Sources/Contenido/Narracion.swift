import Foundation

/// Narración grabada de una página (`Narracion/narracion.json`): audio y tiempos de cada palabra.
public struct PaginaNarrada: Codable, Equatable, Sendable {
    public struct Palabra: Codable, Equatable, Sendable {
        public let palabra: String
        public let inicio: Double
        public let fin: Double
    }

    /// Ruta relativa dentro del paquete, p. ej. "Narracion/<cuento>/es-1.m4a".
    public let archivo: String
    /// Nombre con el que se grabó ("Emilia" / "Emma"): solo sirve si el niño se llama así.
    public let nombreGrabado: String
    public let duracion: Double
    public let palabras: [Palabra]

    /// Índice (por orden) de la palabra que suena en el segundo `t`; nil antes de la primera.
    public func indicePalabra(en t: Double) -> Int? {
        var actual: Int?
        for (i, p) in palabras.enumerated() {
            if p.inicio <= t { actual = i } else { break }
        }
        return actual
    }
}

/// Narraciones grabadas del paquete. Si falta una, el lector usa la voz del sistema.
public enum Narraciones {
    /// cuento → idioma → página ("1"…"6").
    typealias Indice = [String: [String: [String: PaginaNarrada]]]

    static let indice: Indice = {
        guard let url = Bundle.module.url(forResource: "narracion", withExtension: "json", subdirectory: "Narracion"),
              let datos = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode(Indice.self, from: datos)) ?? [:]
    }()

    /// Narración de la página `indice` (0 = primera) si existe y su audio está en el paquete.
    public static func pagina(cuento: String, idioma: Idioma, indice pagina: Int) -> PaginaNarrada? {
        guard let p = indice[cuento]?[idioma.rawValue]?[String(pagina + 1)], url(de: p) != nil else { return nil }
        return p
    }

    /// Solo si el nombre del niño es el de la grabación.
    public static func pagina(cuento: String, idioma: Idioma, indice pagina: Int, nombre: String) -> PaginaNarrada? {
        guard let p = self.pagina(cuento: cuento, idioma: idioma, indice: pagina),
              p.nombreGrabado.compare(nombre.trimmingCharacters(in: .whitespaces), options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
        else { return nil }
        return p
    }

    public static func url(de pagina: PaginaNarrada) -> URL? {
        let ruta = pagina.archivo as NSString
        return Bundle.module.url(forResource: (ruta.lastPathComponent as NSString).deletingPathExtension,
                                 withExtension: ruta.pathExtension, subdirectory: ruta.deletingLastPathComponent)
    }
}
