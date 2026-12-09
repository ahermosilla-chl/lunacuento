import Foundation
import Contenido

/// Banco de preguntas de Comprensión (`Resources/comprension.json`, copia de `docs/juegos/comprension-banco.json`).
public struct BancoComprension: Decodable {
    public struct Nombre: Decodable, Equatable {
        public let es: String
        public let en: String
        public let imagen: String
        public func texto(_ idioma: Idioma = .actual) -> String { idioma == .en ? en : es }
    }

    public struct Entrada: Decodable, Equatable {
        public let id: String
        public let tipo: String       // "dibujo" | "cuento"
        public let tema: String       // "come" | "vive" | "usa" | "cuento"
        public let nivel: Int
        public let animal: String?
        public let animacion: String? // "come" | "idle"
        public let cuento: String?
        public let enunciado: Bilingue
        public let correcta: String
        public let distractores: [String]
    }

    public let items: [String: Nombre]
    public let animales: [String: Nombre]
    public let preguntas: [Entrada]

    public static let compartido: BancoComprension = {
        guard let url = Bundle.module.url(forResource: "comprension", withExtension: "json"),
              let datos = try? Data(contentsOf: url),
              let banco = try? JSONDecoder().decode(BancoComprension.self, from: datos) else {
            return BancoComprension(items: [:], animales: [:], preguntas: [])
        }
        return banco
    }()

    /// Nombre visible de una opción: ítem del banco o "Página N" de un cuento.
    public func nombreOpcion(_ id: String, idioma: Idioma = .actual) -> String {
        if let n = items[id] { return n.texto(idioma) }
        if id.hasPrefix("pagina-"), let n = id.split(separator: "-").last {
            return idioma == .en ? "Page \(n)" : "Página \(n)"
        }
        return id
    }

    /// Imagen de una opción: `item-<id>` o la página del cuento tal cual.
    public func imagenOpcion(_ id: String) -> String { items[id]?.imagen ?? id }
}

/// Lo que se dibuja arriba en Comprensión.
public enum EscenaComprension: Equatable {
    /// Animal grande; `come` = al acertar el ítem vuela hasta él y lo mastica; si no, salta de alegría.
    case animal(String, come: Bool)
    /// Sin animal ("¿qué usas…?"): sin dibujo; enunciado grande y opciones cuadradas grandes.
    case pregunta
    /// Pregunta de un cuento: sin escena; las opciones son 3 páginas grandes apiladas.
    case cuento(String)
}

public enum NivelComprension: Int, CaseIterable, Identifiable {
    case uno = 1, dos, tres
    public var id: Int { rawValue }

    /// 1 = ¿qué come?; 2 = ¿dónde vive? + ¿qué usas?; 3 = preguntas de los cuentos.
    public var temas: Set<String> {
        switch self {
        case .uno: return ["come"]
        case .dos: return ["vive", "usa"]
        case .tres: return ["cuento"]
        }
    }

    public var titulo: String {
        switch self {
        case .uno: return T("¿Qué come?", "What does it eat?")
        case .dos: return T("¿Dónde vive? ¿Qué usas?", "Where? What for?")
        case .tres: return T("Busca la escena", "Find the scene")
        }
    }
}

/// Elige 5 preguntas al azar (sin repetir) del nivel y baraja sus opciones. Semilla inyectable.
public struct GeneradorComprension {
    public let nivel: NivelComprension
    public let banco: BancoComprension
    /// Reemplaza `{n}` en los enunciados.
    public let nombre: String
    private var azar: Azar

    public init(nivel: NivelComprension, banco: BancoComprension = .compartido, nombre: String, semilla: UInt64? = nil) {
        self.nivel = nivel
        self.banco = banco
        self.nombre = nombre
        azar = semilla.map(Azar.init(semilla:)) ?? Azar()
    }

    public var disponibles: [BancoComprension.Entrada] { banco.preguntas.filter { nivel.temas.contains($0.tema) } }

    public mutating func sesion(largo: Int = Sesion<EscenaComprension>.largoPorDefecto) -> Sesion<EscenaComprension> {
        var elegidas = Array(disponibles.shuffled(using: &azar).prefix(largo))
        // Dos preguntas distintas pueden decir lo mismo ("¿Qué come el conejo?"): nunca seguidas.
        for i in elegidas.indices.dropFirst() where elegidas[i].enunciado == elegidas[i - 1].enunciado {
            if let j = elegidas.indices.first(where: { $0 > i && elegidas[$0].enunciado != elegidas[i].enunciado }) {
                elegidas.swapAt(i, j)
            } else if let j = elegidas.indices.first(where: { $0 < i - 1 && elegidas[$0].enunciado != elegidas[i].enunciado
                && ($0 == 0 || elegidas[$0 - 1].enunciado != elegidas[i].enunciado) }) {
                let e = elegidas.remove(at: i)
                elegidas.insert(e, at: j)
            }
        }
        return Sesion(preguntas: elegidas.map { pregunta($0) })
    }

    public mutating func pregunta(_ e: BancoComprension.Entrada) -> Pregunta<EscenaComprension> {
        var opciones = [e.correcta] + e.distractores
        opciones.shuffle(using: &azar)
        let escena: EscenaComprension
        if e.tipo == "cuento", let c = e.cuento {
            escena = .cuento(c)
        } else if let a = e.animal {
            escena = .animal(a, come: e.animacion == "come")
        } else {
            escena = .pregunta
        }
        return Pregunta(enunciadoES: Self.conNombre(e.enunciado.es, nombre),
                        enunciadoEN: Self.conNombre(e.enunciado.en, nombre),
                        escena: escena, opciones: opciones, correcta: opciones.firstIndex(of: e.correcta)!,
                        clips: Self.clips(e))
    }

    public static func conNombre(_ texto: String, _ nombre: String) -> String {
        texto.replacingOccurrences(of: "{n}", with: nombre)
    }

    /// Voz grabada: un clip por pregunta (`comp-<id>`).
    public static func clips(_ e: BancoComprension.Entrada) -> [String] { ["comp-\(e.id)"] }
}
