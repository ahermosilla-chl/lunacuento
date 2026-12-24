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

    /// Carácter invisible que prohíbe cortar la línea en ese punto (WORD JOINER).
    static let union: Character = "\u{2060}"

    /// Texto para mostrar: la raya de diálogo (—) queda unida a su palabra, sin poder quedar sola al final
    /// de una línea ("duermen —" / "susurró Lía"). Solo se usa al dibujar: la narración y sus tiempos siguen
    /// trabajando con el texto original, y `rango` (UTF-16, del texto original) se traslada al texto nuevo.
    public static func rayasUnidas(_ texto: String, rango: NSRange? = nil) -> (texto: String, rango: NSRange?) {
        let letras = Array(texto)
        var salida = ""
        var posicion = 0                      // UTF-16 en el texto original
        var inicio = rango?.location, fin = rango.map { $0.location + $0.length }
        var nuevoInicio: Int?, nuevoFin: Int?
        func marcar() {
            if let i = inicio, posicion >= i { nuevoInicio = salida.utf16.count; inicio = nil }
            if let f = fin, posicion >= f { nuevoFin = salida.utf16.count; fin = nil }
        }
        for (k, c) in letras.enumerated() {
            // Raya pegada a lo anterior ("Lía—."): no se separa de esa palabra.
            if c == "—", k > 0, !letras[k - 1].isWhitespace { salida.append(union) }
            marcar()
            salida.append(c)
            posicion += c.utf16.count
            // Raya que abre ("—susurró"): no se separa de la palabra que sigue.
            if c == "—", k + 1 < letras.count, !letras[k + 1].isWhitespace { salida.append(union) }
        }
        marcar()
        guard rango != nil, let i = nuevoInicio else { return (salida, nil) }
        return (salida, NSRange(location: i, length: (nuevoFin ?? salida.utf16.count) - i))
    }
}
