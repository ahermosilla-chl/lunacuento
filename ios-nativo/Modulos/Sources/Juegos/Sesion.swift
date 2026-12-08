import Foundation
import Contenido

/// Texto en español e inglés de los juegos (el idioma lo decide la app).
func T(_ es: String, _ en: String) -> String { Idioma.actual == .en ? en : es }

/// Una pregunta de opción múltiple. `Escena` describe lo que se dibuja arriba (Mates: objetos; Comprensión:
/// una ilustración del cuento). Hay exactamente una opción correcta.
public struct Pregunta<Escena: Equatable>: Equatable {
    public let enunciadoES: String
    public let enunciadoEN: String
    public let escena: Escena
    public let opciones: [String]
    public let correcta: Int
    /// Punto de extensión: id de un audio grabado del enunciado (nil = voz del sistema).
    public let idAudio: String?

    public init(enunciadoES: String, enunciadoEN: String, escena: Escena, opciones: [String], correcta: Int, idAudio: String? = nil) {
        precondition(opciones.indices.contains(correcta), "La correcta debe ser una de las opciones")
        self.enunciadoES = enunciadoES
        self.enunciadoEN = enunciadoEN
        self.escena = escena
        self.opciones = opciones
        self.correcta = correcta
        self.idAudio = idAudio
    }

    public func enunciado(_ idioma: Idioma = .actual) -> String { idioma == .en ? enunciadoEN : enunciadoES }
}

/// Qué pasó al tocar una opción.
public enum Respuesta: Equatable {
    case acierto
    /// Error: la opción se apaga y se puede reintentar. `mostrarCorrecta` tras el segundo error.
    case error(mostrarCorrecta: Bool)
    /// Opción ya apagada o sesión terminada: no cuenta.
    case ignorada
}

/// Sesión de preguntas (5 por defecto). Sin castigo: un error apaga la opción y se reintenta.
/// Puntaje = preguntas resueltas al primer intento.
public struct Sesion<Escena: Equatable> {
    public static var largoPorDefecto: Int { 5 }

    public let preguntas: [Pregunta<Escena>]
    public private(set) var indice = 0
    public private(set) var puntaje = 0
    /// Opciones apagadas en la pregunta actual.
    public private(set) var apagadas: Set<Int> = []
    public private(set) var erroresActuales = 0

    public init(preguntas: [Pregunta<Escena>]) {
        precondition(!preguntas.isEmpty)
        self.preguntas = preguntas
    }

    public var terminada: Bool { indice >= preguntas.count }
    public var actual: Pregunta<Escena>? { terminada ? nil : preguntas[indice] }
    /// Tras 2 errores se resalta la correcta.
    public var mostrarCorrecta: Bool { erroresActuales >= 2 }

    public mutating func responder(_ opcion: Int) -> Respuesta {
        guard let p = actual, p.opciones.indices.contains(opcion), !apagadas.contains(opcion) else { return .ignorada }
        if opcion == p.correcta {
            if erroresActuales == 0 { puntaje += 1 }
            return .acierto
        }
        apagadas.insert(opcion)
        erroresActuales += 1
        return .error(mostrarCorrecta: mostrarCorrecta)
    }

    /// Pasa a la siguiente pregunta (la vista lo llama tras el destello del acierto).
    public mutating func avanzar() {
        guard !terminada else { return }
        indice += 1
        apagadas = []
        erroresActuales = 0
    }

    /// 1 a 3 estrellas: todas al primer intento = 3; al menos 60 % = 2; si no, 1 (siempre hay premio).
    public var estrellas: Int { Self.estrellas(puntaje: puntaje, total: preguntas.count) }

    public static func estrellas(puntaje: Int, total: Int) -> Int {
        guard total > 0 else { return 1 }
        if puntaje >= total { return 3 }
        if Double(puntaje) / Double(total) >= 0.6 { return 2 }
        return 1
    }
}

/// Mejores estrellas por juego y nivel, solo en el dispositivo (UserDefaults).
public struct RegistroEstrellas {
    public let defaults: UserDefaults
    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    public static func clave(juego: String, nivel: Int) -> String { "lc_juegos_estrellas_\(juego)_\(nivel)" }

    public func estrellas(juego: String, nivel: Int) -> Int {
        defaults.integer(forKey: Self.clave(juego: juego, nivel: nivel))
    }

    /// Guarda solo si mejora. Devuelve el mejor valor.
    @discardableResult
    public func guardar(_ valor: Int, juego: String, nivel: Int) -> Int {
        let mejor = max(estrellas(juego: juego, nivel: nivel), min(max(valor, 0), 3))
        defaults.set(mejor, forKey: Self.clave(juego: juego, nivel: nivel))
        return mejor
    }
}

/// Generador pseudoaleatorio con semilla (SplitMix64): las pruebas pasan una semilla fija.
public struct Azar: RandomNumberGenerator {
    private var estado: UInt64
    public init(semilla: UInt64) { estado = semilla }
    public init() { estado = UInt64.random(in: 0...UInt64.max) }
    public mutating func next() -> UInt64 {
        estado &+= 0x9E3779B97F4A7C15
        var z = estado
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
