import Foundation

/// Objetos que se cuentan: ilustraciones del paquete (`item-<nombre>`), las mismas de Comprensión.
public enum ObjetoMates: String, CaseIterable, Equatable {
    case manzana, banana, zanahoria, pelota

    /// Ilustración en Contenido/Ilustraciones.
    public var imagen: String { "item-\(rawValue)" }

    var nombreES: (uno: String, varios: String) {
        switch self {
        case .manzana: return ("manzana", "manzanas")
        case .banana: return ("banana", "bananas")
        case .zanahoria: return ("zanahoria", "zanahorias")
        case .pelota: return ("pelota", "pelotas")
        }
    }

    var nombreEN: (uno: String, varios: String) {
        switch self {
        case .manzana: return ("apple", "apples")
        case .banana: return ("banana", "bananas")
        case .zanahoria: return ("carrot", "carrots")
        case .pelota: return ("ball", "balls")
        }
    }
}

/// Lo que se dibuja arriba de cada pregunta de Mates.
public enum EscenaMates: Equatable {
    case contar(ObjetoMates, Int)
    /// Dos grupos que se juntan.
    case sumar(ObjetoMates, Int, Int)
    /// Hay `total`; se van `quitar`.
    case restar(ObjetoMates, total: Int, quitar: Int)
    /// "¿Cuál es mayor?": los mismos números que las opciones, en el mismo orden, en fichas iguales.
    case mayor([Int])
    /// Serie visible; la respuesta es el término siguiente.
    case serie([Int])
}

/// Niveles por edad.
public enum NivelMates: Int, CaseIterable, Identifiable {
    case uno = 1, dos, tres
    public var id: Int { rawValue }

    public var edades: String {
        switch self {
        case .uno: return T("3–4 años", "Ages 3–4")
        case .dos: return T("5 años", "Age 5")
        case .tres: return T("6–7 años", "Ages 6–7")
        }
    }

    /// 3 opciones; 4 en el nivel alto.
    public var cantidadOpciones: Int { self == .tres ? 4 : 3 }
}

/// Genera preguntas de Mates al azar (semilla inyectable para pruebas).
/// Distractores plausibles (±1, ±2…), distintos entre sí y de la correcta, nunca negativos.
public struct GeneradorMates {
    public let nivel: NivelMates
    private var azar: Azar

    public init(nivel: NivelMates, semilla: UInt64? = nil) {
        self.nivel = nivel
        azar = semilla.map(Azar.init(semilla:)) ?? Azar()
    }

    /// Sesión de `largo` preguntas sin repetir la misma pregunta seguida.
    public mutating func sesion(largo: Int = Sesion<EscenaMates>.largoPorDefecto) -> Sesion<EscenaMates> {
        var preguntas: [Pregunta<EscenaMates>] = []
        while preguntas.count < largo {
            var p = pregunta()
            var intentos = 0
            while let previa = preguntas.last, Self.misma(p, previa), intentos < 30 {
                p = pregunta(); intentos += 1
            }
            preguntas.append(p)
        }
        return Sesion(preguntas: preguntas)
    }

    /// Misma pregunta = mismo enunciado y misma escena (las opciones pueden barajarse distinto).
    static func misma(_ a: Pregunta<EscenaMates>, _ b: Pregunta<EscenaMates>) -> Bool {
        a.enunciadoES == b.enunciadoES && a.escena == b.escena
    }

    public mutating func pregunta() -> Pregunta<EscenaMates> {
        switch nivel {
        case .uno:
            return contar(1...5)
        case .dos:
            return Bool.random(using: &azar) ? contar(1...10) : sumar(hasta: 10)
        case .tres:
            switch Int.random(in: 0..<4, using: &azar) {
            case 0: return sumar(hasta: 20)
            case 1: return restar(hasta: 20)
            case 2: return mayor(hasta: 20)
            default: return serie(hasta: 20)
            }
        }
    }

    // MARK: Tipos de pregunta

    private mutating func objeto() -> ObjetoMates { ObjetoMates.allCases.randomElement(using: &azar)! }

    private mutating func contar(_ rango: ClosedRange<Int>) -> Pregunta<EscenaMates> {
        let o = objeto()
        let n = Int.random(in: rango, using: &azar)
        return armar(es: "¿Cuántas \(o.nombreES.varios) hay?",
                     en: "How many \(o.nombreEN.varios) are there?",
                     escena: .contar(o, n), correcta: n, minimo: 1)
    }

    private mutating func sumar(hasta tope: Int) -> Pregunta<EscenaMates> {
        let o = objeto()
        let total = Int.random(in: 2...tope, using: &azar)
        let a = Int.random(in: 1...(total - 1), using: &azar)
        let b = total - a
        return armar(es: "¿Cuánto es \(a) + \(b)?", en: "What is \(a) + \(b)?",
                     escena: .sumar(o, a, b), correcta: total, minimo: 0)
    }

    private mutating func restar(hasta tope: Int) -> Pregunta<EscenaMates> {
        let o = objeto()
        let total = Int.random(in: 2...tope, using: &azar)
        let quitar = Int.random(in: 1...total, using: &azar)
        return armar(es: "¿Cuánto es \(total) − \(quitar)?", en: "What is \(total) − \(quitar)?",
                     escena: .restar(o, total: total, quitar: quitar), correcta: total - quitar, minimo: 0)
    }

    /// Las opciones son números distintos; la correcta es el mayor (los demás, cercanos y menores).
    private mutating func mayor(hasta tope: Int) -> Pregunta<EscenaMates> {
        let n = nivel.cantidadOpciones
        let mayor = Int.random(in: (n + 1)...tope, using: &azar)
        let menores = Array((max(0, mayor - 5))..<mayor).shuffled(using: &azar).prefix(n - 1)
        var opciones = [mayor] + menores
        opciones.shuffle(using: &azar)
        return Pregunta(enunciadoES: "¿Cuál número es mayor?", enunciadoEN: "Which number is bigger?",
                        escena: .mayor(opciones), opciones: opciones.map(String.init), correcta: opciones.firstIndex(of: mayor)!,
                        clips: Self.clips(.mayor(opciones)))
    }

    /// Serie con paso 1, 2 o 5: tres términos visibles; la respuesta es el cuarto (≤ tope).
    private mutating func serie(hasta tope: Int) -> Pregunta<EscenaMates> {
        let paso = [1, 2, 2, 5].randomElement(using: &azar)!
        let inicio = Int.random(in: 0...(tope - 3 * paso), using: &azar)
        let terminos = (0..<3).map { inicio + $0 * paso }
        return armar(es: "¿Qué número sigue?", en: "What number comes next?",
                     escena: .serie(terminos), correcta: inicio + 3 * paso, minimo: 0)
    }

    // MARK: Voz

    /// Clips que dicen el enunciado de una escena (`docs/juegos/voz-audio.md`).
    public static func clips(_ escena: EscenaMates) -> [String] {
        switch escena {
        case let .contar(o, _): return ["m-contar-\(o.rawValue)"]
        case let .sumar(_, a, b): return ["m-cuanto-es", "m-num-\(a)", "m-mas", "m-fin-\(b)"]
        case let .restar(_, total, quitar): return ["m-cuanto-es", "m-num-\(total)", "m-menos", "m-fin-\(quitar)"]
        case .mayor: return ["m-mayor"]
        case .serie: return ["m-sigue"]
        }
    }

    // MARK: Opciones

    private mutating func armar(es: String, en: String, escena: EscenaMates, correcta: Int, minimo: Int) -> Pregunta<EscenaMates> {
        var opciones = [correcta] + distractores(de: correcta, cantidad: nivel.cantidadOpciones - 1, minimo: minimo)
        opciones.shuffle(using: &azar)
        return Pregunta(enunciadoES: es, enunciadoEN: en, escena: escena,
                        opciones: opciones.map(String.init), correcta: opciones.firstIndex(of: correcta)!,
                        clips: Self.clips(escena))
    }

    /// Cercanos primero (±1, ±2), luego ±3…: distintos entre sí y de la correcta, y ≥ `minimo` (≥ 0).
    mutating func distractores(de correcta: Int, cantidad: Int, minimo: Int) -> [Int] {
        let piso = max(0, minimo)
        var cercanos = [correcta - 1, correcta + 1, correcta - 2, correcta + 2].filter { $0 >= piso }
        cercanos.shuffle(using: &azar)
        var elegidos: [Int] = []
        for c in cercanos where elegidos.count < cantidad && !elegidos.contains(c) { elegidos.append(c) }
        var d = 3
        while elegidos.count < cantidad {
            for c in [correcta + d, correcta - d] where c >= piso && elegidos.count < cantidad && !elegidos.contains(c) {
                elegidos.append(c)
            }
            d += 1
        }
        return elegidos
    }
}
