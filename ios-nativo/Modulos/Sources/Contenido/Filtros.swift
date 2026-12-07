import Foundation

/// Grupos de edad del estante (textos en el String Catalog: shelf.ageGroups.0...2).
public enum GrupoEdad: Int, CaseIterable, Sendable {
    case hasta3, de4a5, de6a7

    public var rango: ClosedRange<Int> {
        switch self {
        case .hasta3: return 0...3
        case .de4a5: return 4...5
        case .de6a7: return 6...7
        }
    }

    public var claveTexto: String { "shelf.ageGroups.\(rawValue)" }
}

public enum Edades {
    /// "3–6" → 3...6; "2" → 2...2. Acepta cualquier separador que no sea dígito.
    public static func rango(_ texto: String) -> ClosedRange<Int>? {
        let numeros = texto.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        guard let a = numeros.first else { return nil }
        let b = numeros.count > 1 ? numeros[1] : a
        return min(a, b)...max(a, b)
    }
}

/// Filtros por tema y por edad del estante. Sin filtro = todos.
public struct FiltroEstante: Equatable {
    public var tema: String?
    public var edad: GrupoEdad?

    public init(tema: String? = nil, edad: GrupoEdad? = nil) {
        self.tema = tema
        self.edad = edad
    }

    public func admite(temas: [String], edad texto: String) -> Bool {
        if let tema = tema, !temas.contains(tema) { return false }
        if let grupo = edad {
            guard let rango = Edades.rango(texto), rango.overlaps(grupo.rango) else { return false }
        }
        return true
    }
}
