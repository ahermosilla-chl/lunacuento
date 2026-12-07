import Foundation

public enum Palabras {
    /// Rango de cada palabra (separadas por espacios o saltos de línea) dentro del texto.
    public static func rangos(en texto: String) -> [Range<String.Index>] {
        var resultado: [Range<String.Index>] = []
        var inicio: String.Index?
        var i = texto.startIndex
        while i < texto.endIndex {
            if texto[i].isWhitespace {
                if let comienzo = inicio {
                    resultado.append(comienzo..<i)
                    inicio = nil
                }
            } else if inicio == nil {
                inicio = i
            }
            i = texto.index(after: i)
        }
        if let comienzo = inicio { resultado.append(comienzo..<texto.endIndex) }
        return resultado
    }

    /// Índice de la palabra que contiene la posición `location` (UTF-16, como entrega AVSpeechSynthesizer).
    public static func indice(location: Int, en texto: String) -> Int? {
        for (n, rango) in rangos(en: texto).enumerated() {
            let ns = NSRange(rango, in: texto)
            if location >= ns.location && location < ns.location + ns.length { return n }
        }
        return nil
    }
}
