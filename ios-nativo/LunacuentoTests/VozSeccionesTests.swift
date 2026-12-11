import XCTest
@testable import Juegos
import Contenido
import Diseno

/// Voz falsa con duración fija (no reproduce nada).
private final class VozFalsa: LectorEnunciados {
    var leidos: [[String]] = []
    func leer(clips: [String], idioma: Idioma) { leidos.append(clips) }
    func encolar(clips: [String], idioma: Idioma) { leidos.append(clips) }
    func detener() {}
    func restante() -> TimeInterval { 0 }
    func duracion(clips: [String], idioma: Idioma) -> TimeInterval { 0.5 }
}

extension JuegosTests {
    /// Tocar varias veces una tarjeta mientras suena su nombre abre una sola vez.
    func testDecirYLuegoIgnoraToquesRepetidos() {
        let original = VozJuegos.lector
        let sonido = Sonidos.activado
        defer { VozJuegos.lector = original; Sonidos.activado = sonido }
        VozJuegos.lector = VozFalsa()
        Sonidos.activado = true
        var veces = 0
        for _ in 0 ..< 4 { VozJuegos.decirYLuego("sec-memorice") { veces += 1 } }
        XCTAssertEqual(veces, 0, "la acción espera al nombre")
        RunLoop.main.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(veces, 1, "cuatro toques abren una sola vez")
        XCTAssertFalse(VozJuegos.esperando)
        // Pasada la espera, un toque nuevo vuelve a funcionar.
        VozJuegos.decirYLuego("sec-letras") { veces += 1 }
        RunLoop.main.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(veces, 2)
    }
}
