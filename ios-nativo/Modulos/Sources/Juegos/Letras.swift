import Contenido
import CoreGraphics
import Foundation

// MARK: - Trazos de las letras

/// Un trazo de una letra: polilínea en un cuadrado unitario (x a la derecha, y hacia abajo).
public struct TrazoLetra: Equatable, Sendable {
    public private(set) var puntos: [CGPoint]

    public init(_ inicio: CGPoint) { puntos = [inicio] }

    /// Recta hasta `p`.
    public func a(_ x: CGFloat, _ y: CGFloat) -> TrazoLetra {
        var t = self
        t.puntos.append(CGPoint(x: x, y: y))
        return t
    }

    /// Arco de circunferencia (grados; 0 = derecha, 90 = abajo). Va de `desde` a `hasta` en el sentido que
    /// marque el signo de la diferencia. Une con recta desde el último punto.
    public func arco(_ cx: CGFloat, _ cy: CGFloat, r: CGFloat, desde: CGFloat, hasta: CGFloat) -> TrazoLetra {
        var t = self
        let pasos = max(6, Int(abs(hasta - desde) / 10))
        for i in 0...pasos {
            let a = (desde + (hasta - desde) * CGFloat(i) / CGFloat(pasos)) * .pi / 180
            t.puntos.append(CGPoint(x: cx + r * cos(a), y: cy + r * sin(a)))
        }
        return t
    }

    public var inicio: CGPoint { puntos[0] }
    public var fin: CGPoint { puntos[puntos.count - 1] }

    public var largo: CGFloat {
        zip(puntos, puntos.dropFirst()).reduce(0) { $0 + dist($1.0, $1.1) }
    }

    /// Puntos de control repartidos a lo largo del trazo cada `paso` (incluye inicio y fin).
    public func controles(paso: CGFloat = 0.06) -> [CGPoint] {
        guard puntos.count > 1 else { return puntos }
        let n = max(2, Int((largo / paso).rounded()) + 1)
        return (0..<n).map { punto(en: largo * CGFloat($0) / CGFloat(n - 1)) }
    }

    /// Punto a la distancia `d` desde el inicio, siguiendo el trazo.
    func punto(en d: CGFloat) -> CGPoint {
        var resto = d
        for (a, b) in zip(puntos, puntos.dropFirst()) {
            let l = dist(a, b)
            if resto <= l, l > 0 {
                let f = resto / l
                return CGPoint(x: a.x + (b.x - a.x) * f, y: a.y + (b.y - a.y) * f)
            }
            resto -= l
        }
        return fin
    }

    /// Distancia mínima de `p` al trazo.
    func cercania(a p: CGPoint) -> CGFloat {
        zip(puntos, puntos.dropFirst()).map { distanciaSegmento(p, $0.0, $0.1) }.min() ?? dist(p, puntos[0])
    }
}

func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }

func distanciaSegmento(_ p: CGPoint, _ a: CGPoint, _ b: CGPoint) -> CGFloat {
    let dx = b.x - a.x, dy = b.y - a.y
    let l2 = dx * dx + dy * dy
    guard l2 > 0 else { return dist(p, a) }
    let t = max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / l2))
    return dist(p, CGPoint(x: a.x + t * dx, y: a.y + t * dy))
}

private func T0(_ x: CGFloat, _ y: CGFloat) -> TrazoLetra { TrazoLetra(CGPoint(x: x, y: y)) }

/// Una letra mayúscula con sus trazos en orden.
public struct LetraTrazo: Identifiable, Equatable, Sendable {
    public let id: String          // "A", "Ñ"
    public let trazos: [TrazoLetra]
}

/// Alfabetos de mayúsculas. ES: A–Z más Ñ (27). EN: A–Z (26).
public enum AlfabetoTrazos {
    public static func letras(_ idioma: Idioma) -> [LetraTrazo] {
        idioma == .en ? base.filter { $0.id != "Ñ" } : base
    }

    public static func letra(_ id: String) -> LetraTrazo? { base.first { $0.id == id } }

    static let base: [LetraTrazo] = [
        LetraTrazo(id: "A", trazos: [T0(0.5, 0.1).a(0.2, 0.9), T0(0.5, 0.1).a(0.8, 0.9), T0(0.32, 0.6).a(0.68, 0.6)]),
        LetraTrazo(id: "B", trazos: [
            T0(0.28, 0.1).a(0.28, 0.9),
            T0(0.28, 0.1).a(0.5, 0.1).arco(0.5, 0.3, r: 0.2, desde: -90, hasta: 90).a(0.28, 0.5),
            T0(0.28, 0.5).a(0.52, 0.5).arco(0.52, 0.7, r: 0.2, desde: -90, hasta: 90).a(0.28, 0.9),
        ]),
        LetraTrazo(id: "C", trazos: [T0(0.79, 0.24).arco(0.52, 0.5, r: 0.38, desde: -40, hasta: -320)]),
        LetraTrazo(id: "D", trazos: [
            T0(0.25, 0.1).a(0.25, 0.9),
            T0(0.25, 0.1).a(0.4, 0.1).arco(0.4, 0.5, r: 0.4, desde: -90, hasta: 90).a(0.25, 0.9),
        ]),
        LetraTrazo(id: "E", trazos: [
            T0(0.3, 0.1).a(0.3, 0.9), T0(0.3, 0.1).a(0.75, 0.1), T0(0.3, 0.5).a(0.65, 0.5), T0(0.3, 0.9).a(0.75, 0.9),
        ]),
        LetraTrazo(id: "F", trazos: [T0(0.3, 0.1).a(0.3, 0.9), T0(0.3, 0.1).a(0.75, 0.1), T0(0.3, 0.5).a(0.65, 0.5)]),
        LetraTrazo(id: "G", trazos: [
            T0(0.79, 0.24).arco(0.52, 0.5, r: 0.38, desde: -40, hasta: -360).a(0.58, 0.5),
        ]),
        LetraTrazo(id: "H", trazos: [T0(0.25, 0.1).a(0.25, 0.9), T0(0.75, 0.1).a(0.75, 0.9), T0(0.25, 0.5).a(0.75, 0.5)]),
        LetraTrazo(id: "I", trazos: [T0(0.5, 0.1).a(0.5, 0.9)]),
        LetraTrazo(id: "J", trazos: [T0(0.65, 0.1).a(0.65, 0.65).arco(0.45, 0.65, r: 0.2, desde: 0, hasta: 180)]),
        LetraTrazo(id: "K", trazos: [T0(0.28, 0.1).a(0.28, 0.9), T0(0.72, 0.1).a(0.28, 0.55), T0(0.42, 0.45).a(0.75, 0.9)]),
        LetraTrazo(id: "L", trazos: [T0(0.3, 0.1).a(0.3, 0.9).a(0.72, 0.9)]),
        LetraTrazo(id: "M", trazos: [T0(0.2, 0.9).a(0.2, 0.1).a(0.5, 0.6).a(0.8, 0.1).a(0.8, 0.9)]),
        LetraTrazo(id: "N", trazos: [T0(0.25, 0.9).a(0.25, 0.1).a(0.75, 0.9).a(0.75, 0.1)]),
        LetraTrazo(id: "Ñ", trazos: [
            T0(0.25, 0.92).a(0.25, 0.24).a(0.75, 0.92).a(0.75, 0.24),
            T0(0.3, 0.12).a(0.42, 0.05).a(0.58, 0.12).a(0.7, 0.05),
        ]),
        LetraTrazo(id: "O", trazos: [T0(0.5, 0.1).arco(0.5, 0.5, r: 0.4, desde: -90, hasta: -450)]),
        LetraTrazo(id: "P", trazos: [
            T0(0.28, 0.1).a(0.28, 0.9),
            T0(0.28, 0.1).a(0.5, 0.1).arco(0.5, 0.3, r: 0.2, desde: -90, hasta: 90).a(0.28, 0.5),
        ]),
        LetraTrazo(id: "Q", trazos: [T0(0.5, 0.1).arco(0.5, 0.5, r: 0.4, desde: -90, hasta: -450), T0(0.55, 0.65).a(0.85, 0.92)]),
        LetraTrazo(id: "R", trazos: [
            T0(0.28, 0.1).a(0.28, 0.9),
            T0(0.28, 0.1).a(0.5, 0.1).arco(0.5, 0.3, r: 0.2, desde: -90, hasta: 90).a(0.28, 0.5),
            T0(0.45, 0.5).a(0.75, 0.9),
        ]),
        LetraTrazo(id: "S", trazos: [
            T0(0.69, 0.23).arco(0.5, 0.3, r: 0.2, desde: -20, hasta: -270).arco(0.5, 0.7, r: 0.2, desde: -90, hasta: 160),
        ]),
        LetraTrazo(id: "T", trazos: [T0(0.2, 0.1).a(0.8, 0.1), T0(0.5, 0.1).a(0.5, 0.9)]),
        LetraTrazo(id: "U", trazos: [T0(0.25, 0.1).a(0.25, 0.62).arco(0.5, 0.62, r: 0.25, desde: 180, hasta: 0).a(0.75, 0.1)]),
        LetraTrazo(id: "V", trazos: [T0(0.2, 0.1).a(0.5, 0.9).a(0.8, 0.1)]),
        LetraTrazo(id: "W", trazos: [T0(0.1, 0.1).a(0.3, 0.9).a(0.5, 0.35).a(0.7, 0.9).a(0.9, 0.1)]),
        LetraTrazo(id: "X", trazos: [T0(0.25, 0.1).a(0.75, 0.9), T0(0.75, 0.1).a(0.25, 0.9)]),
        LetraTrazo(id: "Y", trazos: [T0(0.25, 0.1).a(0.5, 0.5), T0(0.75, 0.1).a(0.5, 0.5).a(0.5, 0.9)]),
        LetraTrazo(id: "Z", trazos: [T0(0.25, 0.1).a(0.75, 0.1).a(0.25, 0.9).a(0.75, 0.9)]),
    ]
}

// MARK: - Niveles y evaluador (puntos de control, sin ML)

/// Fácil: tolerancia amplia, guía con flechas y se acepta en cualquier sentido.
/// Medio: tolerancia media, el sentido cuenta. Difícil: tolerancia justa, sin flechas. Sin edad.
public enum NivelLetras: Int, CaseIterable, Identifiable, Sendable {
    case facil = 1, medio, dificil
    public var id: Int { rawValue }

    /// Radio (en unidades del cuadrado) en el que un punto de control cuenta como tocado.
    public var tolerancia: CGFloat {
        switch self {
        case .facil: return 0.16
        case .medio: return 0.11
        case .dificil: return 0.08
        }
    }

    /// Fracción mínima de puntos de control tocados en orden.
    public var cobertura: Double {
        switch self {
        case .facil: return 0.65
        case .medio: return 0.8
        case .dificil: return 0.9
        }
    }

    /// Fracción mínima de lo dibujado que queda cerca del trazo (no vale rayar todo).
    public var precision: Double {
        switch self {
        case .facil: return 0.6
        case .medio: return 0.75
        case .dificil: return 0.85
        }
    }

    public var aceptaAlReves: Bool { self == .facil }
    public var muestraFlechas: Bool { self != .dificil }

    public var titulo: String {
        switch self {
        case .facil: return T("Fácil", "Easy")
        case .medio: return T("Medio", "Medium")
        case .dificil: return T("Difícil", "Hard")
        }
    }
}

public enum EvaluadorTrazo {
    public struct Resultado: Equatable, Sendable {
        public let valido: Bool
        public let cobertura: Double
        public let precision: Double
    }

    /// Evalúa un trazo dibujado (en el cuadrado unitario) contra el esperado.
    public static func evaluar(_ dibujo: [CGPoint], contra esperado: TrazoLetra, nivel: NivelLetras) -> Resultado {
        guard dibujo.count >= 2 else { return Resultado(valido: false, cobertura: 0, precision: 0) }
        let directo = medir(dibujo, esperado, nivel)
        if nivel.aceptaAlReves {
            let reves = medir(dibujo.reversed(), esperado, nivel)
            if reves.cobertura > directo.cobertura { return reves }
        }
        return directo
    }

    private static func medir(_ dibujo: [CGPoint], _ esperado: TrazoLetra, _ nivel: NivelLetras) -> Resultado {
        let tol = nivel.tolerancia
        let controles = esperado.controles()
        // Recorre los controles en orden: cada uno debe tocarse después del anterior.
        var desde = 0
        var tocados = 0
        for c in controles {
            if let i = dibujo[desde...].firstIndex(where: { dist($0, c) <= tol }) {
                tocados += 1
                desde = i
            }
        }
        let cobertura = Double(tocados) / Double(controles.count)
        let cerca = dibujo.filter { esperado.cercania(a: $0) <= tol * 1.3 }.count
        let precision = Double(cerca) / Double(dibujo.count)
        // Empieza cerca del inicio y termina cerca del fin.
        let extremos = dist(dibujo[0], esperado.inicio) <= tol * 1.6
            && dist(dibujo[dibujo.count - 1], esperado.fin) <= tol * 1.6
        let valido = extremos && cobertura >= nivel.cobertura && precision >= nivel.precision
        return Resultado(valido: valido, cobertura: cobertura, precision: precision)
    }
}

// MARK: - Palabras y voz ("L de Luna")

/// Palabra de cada letra. Con ilustración si sale en los cuentos o los juegos; si no, palabra simple sin dibujo.
public struct PalabraLetra: Equatable, Sendable {
    public let letra: String
    public let texto: String          // "L de Luna" / "L for Luna"
    public let ilustracion: String?   // recurso de Contenido/Ilustraciones

    /// Id del clip de voz: let-a … let-z, let-enie (Ñ). Mismo id en ES y EN.
    public static func clip(_ letra: String) -> String { letra == "Ñ" ? "let-enie" : "let-\(letra.lowercased())" }
    public var clip: String { Self.clip(letra) }

    public static func de(_ letra: String, idioma: Idioma) -> PalabraLetra? {
        guard let (texto, ilus) = (idioma == .en ? en : es)[letra] else { return nil }
        return PalabraLetra(letra: letra, texto: texto, ilustracion: ilus)
    }

    static let es: [String: (String, String?)] = [
        "A": ("A de abeja", "animal-abeja"), "B": ("B de banana", "item-banana"), "C": ("C de conejo", "animal-conejo"),
        "D": ("D de dragón", "portada-dragon-que-no-podia-dormir"), "E": ("E de estrella", nil), "F": ("F de flor", nil),
        "G": ("G de gato", "animal-gato"), "H": ("H de hueso", "item-hueso"), "I": ("I de isla", nil),
        "J": ("J de jabón", "item-jabon"), "K": ("K de koala", nil), "L": ("L de Luna", "portada-lampara-de-la-luna"),
        "M": ("M de manzana", "item-manzana"), "N": ("N de nido", "item-nido"), "Ñ": ("Ñ de ñandú", nil),
        "O": ("O de oso", "animal-oso"), "P": ("P de perro", "animal-perro"), "Q": ("Q de queso", "item-queso"),
        "R": ("R de ratón", "animal-raton"), "S": ("S de semillas", "item-semillas"), "T": ("T de Tilo", "portada-tilo-y-las-moras"),
        "U": ("U de uva", nil), "V": ("V de vaca", "animal-vaca"), "W": ("W de wafle", nil), "X": ("X de xilófono", nil),
        "Y": ("Y de yoyó", nil), "Z": ("Z de zanahoria", "item-zanahoria"),
    ]

    static let en: [String: (String, String?)] = [
        "A": ("A for apple", "item-manzana"), "B": ("B for bee", "animal-abeja"), "C": ("C for cat", "animal-gato"),
        "D": ("D for dog", "animal-perro"), "E": ("E for egg", nil), "F": ("F for fish", "animal-pez"),
        "G": ("G for goat", nil), "H": ("H for honey", "item-miel"), "I": ("I for igloo", nil),
        "J": ("J for juice", nil), "K": ("K for kite", nil), "L": ("L for Luna", "portada-lampara-de-la-luna"),
        "M": ("M for monkey", "animal-mono"), "N": ("N for nest", "item-nido"), "O": ("O for octopus", nil),
        "P": ("P for pacifier", "portada-adios-chupete"), "Q": ("Q for queen", nil), "R": ("R for rabbit", "animal-conejo"),
        "S": ("S for scarf", "item-bufanda"), "T": ("T for Tilo", "portada-tilo-y-las-moras"), "U": ("U for umbrella", "item-paraguas"),
        "V": ("V for violin", nil), "W": ("W for whale", nil), "X": ("X for xylophone", nil),
        "Y": ("Y for yo-yo", nil), "Z": ("Z for zebra", nil),
    ]
}

/// Progreso de Letras: letras completadas por nivel y último nivel (fácil la primera vez).
public struct ProgresoLetras {
    public let defaults: UserDefaults
    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    static func clave(_ n: NivelLetras) -> String { "lc_letras_hechas_\(n.rawValue)" }
    static let claveNivel = "lc_letras_nivel"

    public func hechas(_ n: NivelLetras) -> Set<String> { Set(defaults.stringArray(forKey: Self.clave(n)) ?? []) }

    public func marcar(_ letra: String, nivel n: NivelLetras) {
        defaults.set(Array(hechas(n).union([letra])).sorted(), forKey: Self.clave(n))
    }

    public var ultimoNivel: NivelLetras {
        get { NivelLetras(rawValue: defaults.integer(forKey: Self.claveNivel)) ?? .facil }
        nonmutating set { defaults.set(newValue.rawValue, forKey: Self.claveNivel) }
    }

    public static var claves: [String] { NivelLetras.allCases.map(clave) + [claveNivel] }
}
