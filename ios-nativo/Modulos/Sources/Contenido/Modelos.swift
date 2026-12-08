import Foundation

public enum Idioma: String, Codable, CaseIterable, Sendable {
    case es, en

    /// Idioma de la interfaz según los idiomas del dispositivo (la app habla español e inglés).
    public static var actual: Idioma {
        let codigo = Bundle.main.preferredLocalizations.first ?? "es"
        return codigo.hasPrefix("en") ? .en : .es
    }
}

/// Texto en español e inglés.
public struct Bilingue: Codable, Hashable, Sendable {
    public let es: String
    public let en: String

    public subscript(idioma: Idioma) -> String {
        idioma == .en ? en : es
    }
}

/// Escena vectorial provisoria de la web (se conserva por si hace falta; las páginas ya traen ilustración).
public struct Escena: Codable, Hashable, Sendable {
    public let t: String
    public let moon: Bool?
    public let win: Bool?
    public let ff: Int?
    public let owl: Bool?
    public let hog: Bool?
    public let basket: Bool?
    public let friends: Bool?
    public let dragon: Bool?
}

/// Tiempo de cada palabra narrada, en segundos (se llena con el endpoint de ElevenLabs en la fase de voz).
public struct PalabraNarrada: Codable, Hashable, Sendable {
    public let palabra: Int
    public let inicio: Double
    public let fin: Double
}

/// Narración definitiva de una página. Vacía hasta que se autorice generar audio.
public struct AudioPagina: Codable, Hashable, Sendable {
    public let archivo: String
    /// Nombre con que se grabó ("" si se grabó sin nombre). Si no coincide, el lector usa AVSpeechSynthesizer.
    public let nombreGrabado: String
    public let palabras: [PalabraNarrada]
}

public struct PaginaCuento: Codable, Hashable, Sendable {
    public let escena: Escena
    public let texto: Bilingue
    /// Nombre del archivo en `Ilustraciones` (sin extensión).
    public let imagen: String
    public let audio: [String: AudioPagina]?
}

public struct Cuento: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let titulo: Bilingue
    /// Puede llevar {n}.
    public let resumen: Bilingue
    public let temas: [String]
    /// Rango de edad, p. ej. "3–6".
    public let edad: String
    public let minutos: Int
    /// Color de la tapa, "#RRGGBB".
    public let color: String
    public let portada: String
    public let paginaPortada: Int
    public let colorear: String
    /// Heredado del modelo anterior (compra dentro de la app). La app iOS es de pago al descargar:
    /// se sigue leyendo del JSON pero no bloquea nada.
    public let premium: Bool
    public let paginas: [PaginaCuento]
}

/// Libro que aún no está: se muestra en el estante con cinta "Pronto".
public struct CuentoPronto: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let titulo: Bilingue
    public let color: String
    public let edad: String
    public let temas: [String]
    public let portada: String
}

public struct Catalogo: Codable, Sendable {
    public let cuentos: [Cuento]
    public let pronto: [CuentoPronto]
    public let temas: [String: Bilingue]
    public let filtros: [String]
    public let nombrePorDefecto: Bilingue
}
