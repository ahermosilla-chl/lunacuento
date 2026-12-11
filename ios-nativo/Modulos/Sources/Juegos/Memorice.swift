import Contenido
import Foundation

/// Nivel de Memorice: fácil (4 pares), medio (6) o difícil (8). Sin edad: no se pide ni se guarda.
public enum NivelMemorice: Int, CaseIterable, Identifiable, Sendable {
    case facil = 1, medio, dificil
    public var id: Int { rawValue }

    public var pares: Int {
        switch self {
        case .facil: return 4
        case .medio: return 6
        case .dificil: return 8
        }
    }

    /// Columnas de la rejilla (filas = cartas / columnas).
    public func columnas(apaisado: Bool) -> Int {
        switch self {
        case .facil: return apaisado ? 4 : 2   // 2×4 / 4×2
        case .medio: return apaisado ? 4 : 3   // 3×4 / 4×3
        case .dificil: return 4                // 4×4
        }
    }

    public var titulo: String {
        switch self {
        case .facil: return T("Fácil", "Easy")
        case .medio: return T("Medio", "Medium")
        case .dificil: return T("Difícil", "Hard")
        }
    }
}

/// Una figura de Memorice: la portada de un cuento (personajes e ilustraciones de los 10 cuentos).
public struct FiguraMemorice: Hashable, Identifiable, Sendable {
    public let id: String          // id del cuento
    public let recurso: String     // ilustración en `Contenido/Ilustraciones`
    public let nombre: Bilingue    // título del cuento (VoiceOver)

    /// Las 10 portadas, en el orden del catálogo. Solo las que tienen ilustración.
    public static let todas: [FiguraMemorice] = Biblioteca.catalogo.cuentos.compactMap { c in
        Ilustraciones.url(c.portada) == nil ? nil : FiguraMemorice(id: c.id, recurso: c.portada, nombre: c.titulo)
    }
}

public struct CartaMemorice: Identifiable, Hashable, Sendable {
    public let id: Int
    public let figura: FiguraMemorice
    public internal(set) var bocaArriba = false
    public internal(set) var resuelta = false
}

/// Tablero de Memorice: lógica pura (sin vista). Voltear de a dos; si no son pareja, se tapan con
/// `taparPendientes()` (la vista espera ~0,8 s para que el niño las vea).
public struct TableroMemorice: Sendable {
    public let nivel: NivelMemorice
    public private(set) var cartas: [CartaMemorice]
    public private(set) var intentos = 0
    /// Dos cartas boca arriba que no eran pareja: se tapan antes del siguiente toque.
    public private(set) var pendientes: [Int] = []

    public enum Resultado: Equatable, Sendable { case ignorado, primera, pareja, noPareja }

    public init(nivel: NivelMemorice, semilla: UInt64? = nil, figuras: [FiguraMemorice] = FiguraMemorice.todas) {
        self.nivel = nivel
        var azar = semilla.map { Azar(semilla: $0) } ?? Azar()
        let elegidas = Array(figuras.shuffled(using: &azar).prefix(nivel.pares))
        let mazo = (elegidas + elegidas).shuffled(using: &azar)
        cartas = mazo.enumerated().map { CartaMemorice(id: $0.offset, figura: $0.element) }
    }

    public var terminado: Bool { !cartas.isEmpty && cartas.allSatisfy(\.resuelta) }
    public var paresEncontrados: Int { cartas.filter(\.resuelta).count / 2 }
    /// Índices boca arriba aún sin resolver.
    var abiertas: [Int] { cartas.indices.filter { cartas[$0].bocaArriba && !cartas[$0].resuelta } }

    /// Voltea la carta `i`. Nunca hay más de 2 abiertas: si quedó una pareja fallida, se tapa primero.
    @discardableResult
    public mutating func voltear(_ i: Int) -> Resultado {
        guard cartas.indices.contains(i), !cartas[i].resuelta, !cartas[i].bocaArriba else { return .ignorado }
        if !pendientes.isEmpty { taparPendientes() }
        cartas[i].bocaArriba = true
        let abiertas = self.abiertas
        guard abiertas.count == 2 else { return .primera }
        intentos += 1
        let (a, b) = (abiertas[0], abiertas[1])
        if cartas[a].figura == cartas[b].figura {
            cartas[a].resuelta = true
            cartas[b].resuelta = true
            return .pareja
        }
        pendientes = [a, b]
        return .noPareja
    }

    public mutating func taparPendientes() {
        for i in pendientes { cartas[i].bocaArriba = false }
        pendientes = []
    }
}

/// Progreso de Memorice en el dispositivo: partidas ganadas y menos intentos por nivel.
public struct ProgresoMemorice {
    public let defaults: UserDefaults
    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    static func claveGanadas(_ n: NivelMemorice) -> String { "lc_memorice_ganadas_\(n.rawValue)" }
    static func claveMejor(_ n: NivelMemorice) -> String { "lc_memorice_mejor_\(n.rawValue)" }
    /// Último nivel jugado (para abrir donde quedó). Por defecto, fácil.
    static let claveNivel = "lc_memorice_nivel"

    public func ganadas(_ n: NivelMemorice) -> Int { defaults.integer(forKey: Self.claveGanadas(n)) }
    /// Menos intentos en una partida ganada (nil si aún no ganó).
    public func mejor(_ n: NivelMemorice) -> Int? {
        let v = defaults.integer(forKey: Self.claveMejor(n))
        return v == 0 ? nil : v
    }

    public var ultimoNivel: NivelMemorice {
        get { NivelMemorice(rawValue: defaults.integer(forKey: Self.claveNivel)) ?? .facil }
        nonmutating set { defaults.set(newValue.rawValue, forKey: Self.claveNivel) }
    }

    /// Guarda una partida ganada. Devuelve true si es récord.
    @discardableResult
    public func registrar(ganada n: NivelMemorice, intentos: Int) -> Bool {
        defaults.set(ganadas(n) + 1, forKey: Self.claveGanadas(n))
        if let m = mejor(n), m <= intentos { return false }
        defaults.set(intentos, forKey: Self.claveMejor(n))
        return true
    }

    /// Todas las claves (para "Borrar progreso" en Ajustes).
    public static var claves: [String] {
        NivelMemorice.allCases.flatMap { [claveGanadas($0), claveMejor($0)] } + [claveNivel]
    }
}
