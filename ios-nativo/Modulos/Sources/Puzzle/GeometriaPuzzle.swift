import SwiftUI

/// Dificultad del puzzle por cantidad de piezas (y edad sugerida).
/// 4 piezas: 2–3 años · 9: 4 años · 16: 5 años · 24: 6–7 años.
public enum Dificultad: Int, CaseIterable, Codable, Identifiable, Sendable {
    case piezas4 = 4
    case piezas9 = 9
    case piezas16 = 16
    case piezas24 = 24

    public var id: Int { rawValue }
    public var piezas: Int { rawValue }

    public var columnas: Int {
        switch self {
        case .piezas4: return 2
        case .piezas9: return 3
        case .piezas16: return 4
        case .piezas24: return 6
        }
    }

    public var filas: Int { piezas / columnas }

    /// En 4 piezas la lengüeta es redonda y sencilla; en el resto, la clásica con cuello.
    public var lenguetaSimple: Bool { self == .piezas4 }

    /// Imán: la pieza encaja si queda a menos de esta fracción de su lado. Más grande en puzzles de pocas piezas.
    public var tolerancia: CGFloat {
        switch self {
        case .piezas4: return 0.35
        case .piezas9: return 0.28
        case .piezas16, .piezas24: return 0.2
        }
    }

    /// Rango de edad que se muestra en el selector.
    public var edades: String {
        switch self {
        case .piezas4: return "2–3"
        case .piezas9: return "4"
        case .piezas16: return "5"
        case .piezas24: return "6–7"
        }
    }

    /// Dificultad sugerida para una edad en años.
    public static func recomendada(paraEdad edad: Int) -> Dificultad {
        switch edad {
        case ..<4: return .piezas4
        case 4: return .piezas9
        case 5: return .piezas16
        default: return .piezas24
        }
    }
}

/// Cómo es un lado de una pieza visto desde la propia pieza.
public enum Borde: Equatable, Sendable {
    case plano, lengueta, hueco
}

public struct Lados: Equatable, Sendable {
    public let arriba: Borde
    public let derecha: Borde
    public let abajo: Borde
    public let izquierda: Borde

    public subscript(lado: Lado) -> Borde {
        switch lado {
        case .arriba: return arriba
        case .derecha: return derecha
        case .abajo: return abajo
        case .izquierda: return izquierda
        }
    }
}

public enum Lado: CaseIterable, Sendable {
    case arriba, derecha, abajo, izquierda
}

/// Un tramo de curva cúbica (las rectas también lo son, con los controles a un tercio).
public struct Segmento: Equatable, Sendable {
    public var a: CGPoint
    public var c1: CGPoint
    public var c2: CGPoint
    public var fin: CGPoint

    /// El mismo tramo recorrido al revés.
    public var invertido: Segmento { Segmento(a: fin, c1: c2, c2: c1, fin: a) }

    public func parecido(a otro: Segmento, tolerancia: CGFloat = 1e-9) -> Bool {
        func cerca(_ p: CGPoint, _ q: CGPoint) -> Bool { abs(p.x - q.x) <= tolerancia && abs(p.y - q.y) <= tolerancia }
        return cerca(a, otro.a) && cerca(c1, otro.c1) && cerca(c2, otro.c2) && cerca(fin, otro.fin)
    }
}

/// Generador determinista (SplitMix64): la misma semilla da siempre el mismo puzzle.
public struct GeneradorSemilla: RandomNumberGenerator {
    private var estado: UInt64

    public init(semilla: UInt64) { estado = semilla }

    public mutating func next() -> UInt64 {
        estado &+= 0x9E37_79B9_7F4A_7C15
        var z = estado
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Geometría de una rejilla de piezas con lengüetas. Todo en unidades de lado de pieza (1 = una pieza);
/// la vista lo escala. Lógica pura: no depende de pantalla ni de imágenes.
public struct GeometriaPuzzle: Equatable, Sendable {
    public let columnas: Int
    public let filas: Int
    public let semilla: UInt64
    public let simple: Bool

    /// Espacio extra alrededor de cada pieza para que quepan las lengüetas (en lados de pieza).
    public static let margen: CGFloat = 0.3

    /// `horizontales[f][c]` (f en 0..<filas-1): +1 si la pieza de arriba tiene lengüeta hacia abajo.
    private let horizontales: [[Int]]
    /// `verticales[f][c]` (c en 0..<columnas-1): +1 si la pieza de la izquierda tiene lengüeta hacia la derecha.
    private let verticales: [[Int]]

    public init(columnas: Int, filas: Int, semilla: UInt64, simple: Bool = false) {
        self.columnas = max(columnas, 1)
        self.filas = max(filas, 1)
        self.semilla = semilla
        self.simple = simple
        var azar = GeneradorSemilla(semilla: semilla)
        let giro = (azar.next() & 1) == 0 ? 1 : -1
        var h: [[Int]] = []
        var v: [[Int]] = []
        for f in 0 ..< max(self.filas - 1, 0) {
            h.append((0 ..< self.columnas).map { c in
                simple ? giro * ((f + c) % 2 == 0 ? 1 : -1) : ((azar.next() & 1) == 0 ? 1 : -1)
            })
        }
        for f in 0 ..< self.filas {
            v.append((0 ..< max(self.columnas - 1, 0)).map { c in
                simple ? giro * ((f + c) % 2 == 0 ? -1 : 1) : ((azar.next() & 1) == 0 ? 1 : -1)
            })
        }
        horizontales = h
        verticales = v
    }

    public init(dificultad: Dificultad, semilla: UInt64) {
        self.init(columnas: dificultad.columnas, filas: dificultad.filas, semilla: semilla, simple: dificultad.lenguetaSimple)
    }

    public var piezas: Int { columnas * filas }

    // MARK: Lados

    public func lados(fila: Int, columna: Int) -> Lados {
        let arriba: Borde = fila == 0 ? .plano : (horizontales[fila - 1][columna] == 1 ? .hueco : .lengueta)
        let abajo: Borde = fila == filas - 1 ? .plano : (horizontales[fila][columna] == 1 ? .lengueta : .hueco)
        let izquierda: Borde = columna == 0 ? .plano : (verticales[fila][columna - 1] == 1 ? .hueco : .lengueta)
        let derecha: Borde = columna == columnas - 1 ? .plano : (verticales[fila][columna] == 1 ? .lengueta : .hueco)
        return Lados(arriba: arriba, derecha: derecha, abajo: abajo, izquierda: izquierda)
    }

    // MARK: Curvas

    private typealias Par = (u: CGFloat, v: CGFloat)

    /// Perfil clásico con cuello y cabeza, simétrico (u → 1-u) para que ambos lados del corte coincidan.
    private static let perfilClasico: [(Par, Par, Par)] = [
        ((0.12, 0), (0.25, 0), (0.37, 0)),
        ((0.40, 0), (0.43, 0.03), (0.42, 0.07)),
        ((0.40, 0.10), (0.33, 0.12), (0.33, 0.17)),
        ((0.33, 0.23), (0.42, 0.26), (0.50, 0.26)),
        ((0.58, 0.26), (0.67, 0.23), (0.67, 0.17)),
        ((0.67, 0.12), (0.60, 0.10), (0.58, 0.07)),
        ((0.57, 0.03), (0.60, 0), (0.63, 0)),
        ((0.75, 0), (0.88, 0), (1, 0)),
    ]

    /// Perfil sencillo (medio círculo) para 4 piezas.
    private static let perfilSimple: [(Par, Par, Par)] = [
        ((0.12, 0), (0.24, 0), (0.35, 0)),
        ((0.35, 0.12), (0.42, 0.20), (0.50, 0.20)),
        ((0.58, 0.20), (0.65, 0.12), (0.65, 0)),
        ((0.76, 0), (0.88, 0), (1, 0)),
    ]

    private static let perfilPlano: [(Par, Par, Par)] = [
        ((1.0 / 3, 0), (2.0 / 3, 0), (1, 0)),
    ]

    /// Tramos del borde de una pieza, recorriéndola en el sentido de las agujas del reloj,
    /// en unidades de tablero (la pieza (f, c) ocupa de (c, f) a (c+1, f+1)).
    public func segmentos(fila: Int, columna: Int, lado: Lado) -> [Segmento] {
        let c = CGFloat(columna), f = CGFloat(fila)
        let p0: CGPoint, p1: CGPoint, n: CGPoint
        switch lado {
        case .arriba: p0 = CGPoint(x: c, y: f); p1 = CGPoint(x: c + 1, y: f); n = CGPoint(x: 0, y: -1)
        case .derecha: p0 = CGPoint(x: c + 1, y: f); p1 = CGPoint(x: c + 1, y: f + 1); n = CGPoint(x: 1, y: 0)
        case .abajo: p0 = CGPoint(x: c + 1, y: f + 1); p1 = CGPoint(x: c, y: f + 1); n = CGPoint(x: 0, y: 1)
        case .izquierda: p0 = CGPoint(x: c, y: f + 1); p1 = CGPoint(x: c, y: f); n = CGPoint(x: -1, y: 0)
        }
        let borde = lados(fila: fila, columna: columna)[lado]
        let signo: CGFloat
        let perfil: [(Par, Par, Par)]
        switch borde {
        case .plano: signo = 0; perfil = Self.perfilPlano
        case .lengueta: signo = 1; perfil = simple ? Self.perfilSimple : Self.perfilClasico
        case .hueco: signo = -1; perfil = simple ? Self.perfilSimple : Self.perfilClasico
        }
        func punto(_ p: Par) -> CGPoint {
            CGPoint(x: p0.x + (p1.x - p0.x) * p.u + n.x * signo * p.v,
                    y: p0.y + (p1.y - p0.y) * p.u + n.y * signo * p.v)
        }
        var anterior = p0
        return perfil.map { tramo in
            let s = Segmento(a: anterior, c1: punto(tramo.0), c2: punto(tramo.1), fin: punto(tramo.2))
            anterior = s.fin
            return s
        }
    }

    /// Contorno completo de una pieza. `origen` es dónde cae el (0, 0) del tablero y `lado` el tamaño de una pieza.
    public func camino(fila: Int, columna: Int, lado: CGFloat, origen: CGPoint) -> Path {
        func m(_ p: CGPoint) -> CGPoint { CGPoint(x: origen.x + p.x * lado, y: origen.y + p.y * lado) }
        var path = Path()
        path.move(to: m(CGPoint(x: CGFloat(columna), y: CGFloat(fila))))
        for l in Lado.allCases {
            for s in segmentos(fila: fila, columna: columna, lado: l) {
                path.addCurve(to: m(s.fin), control1: m(s.c1), control2: m(s.c2))
            }
        }
        path.closeSubpath()
        return path
    }

    /// Contorno de una pieza en su propio cuadro: lleva el margen para las lengüetas.
    public func caminoLocal(fila: Int, columna: Int, lado: CGFloat) -> Path {
        let m = Self.margen * lado
        return camino(fila: fila, columna: columna, lado: lado,
                      origen: CGPoint(x: m - CGFloat(columna) * lado, y: m - CGFloat(fila) * lado))
    }
}
