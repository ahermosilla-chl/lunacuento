import Contenido
import Diseno
import Foundation

/// Voz para niños que no leen: nombres de las secciones e instrucciones al entrar a cada juego.
/// Solo voz grabada (`docs/ios/voz-1.2.md`): si falta el clip o el sonido está apagado, no suena nada
/// y la acción ocurre enseguida.
public extension VozJuegos {
    /// Instrucciones al entrar.
    static let instruccionPuzzle = "puz-instruccion"
    static let instruccionDibujo = "dib-instruccion"

    /// Clip del nombre de una pestaña (0 Inicio, 1 Cuentos, 2 Puzzle, 3 Dibujo, 4 Juegos).
    static func clipPestana(_ i: Int) -> String? {
        ["sec-inicio", "sec-cuentos", "sec-puzzle", "sec-dibujo", "sec-juegos"].indices.contains(i)
            ? ["sec-inicio", "sec-cuentos", "sec-puzzle", "sec-dibujo", "sec-juegos"][i] : nil
    }

    private static var ultimo: (clip: String, cuando: Date)?

    /// Dice un clip. El mismo clip no se repite dentro de 2 s (tocar la tarjeta y que cambie la pestaña).
    static func decir(_ clip: String) {
        if let u = ultimo, u.clip == clip, Date().timeIntervalSince(u.cuando) < 2 { return }
        ultimo = (clip, Date())
        lector.leer(clips: [clip], idioma: .actual)
    }

    /// Hay una acción esperando a que termine su nombre: los toques repetidos se ignoran.
    private(set) static var esperando = false

    /// Dice el nombre y luego hace la acción (como mucho 1,4 s después). Sin clip o sin sonido, enseguida.
    /// Mientras espera, otros toques no hacen nada: la acción se ejecuta una sola vez.
    static func decirYLuego(_ clip: String, _ accion: @escaping () -> Void) {
        guard !esperando else { return }
        let espera = Sonidos.activado ? min(lector.duracion(clips: [clip], idioma: .actual), 1.4) : 0
        decir(clip)
        if espera <= 0 { accion(); return }
        esperando = true
        DispatchQueue.main.asyncAfter(deadline: .now() + espera) {
            esperando = false
            accion()
        }
    }
}

public extension Juego {
    /// Clip con el nombre del juego (tarjetas de Inicio y Juegos).
    var clipNombre: String { "sec-\(rawValue)" }
}
