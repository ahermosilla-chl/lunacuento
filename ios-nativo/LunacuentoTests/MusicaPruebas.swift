import XCTest
@testable import Diseno

/// Ayudas para las pruebas que arrancan el motor de música de verdad (Diseno y Lector).
enum MusicaPruebas {
    /// Espera máxima al arranque. En el simulador del CI la primera pista grabada tarda en decodificarse
    /// (~23 MB); el bucle termina en cuanto se cumple todo, así que no se espera de más.
    static let esperaArranque: TimeInterval = 20

    /// Deja el motor como recién creado y usa preferencias limpias (sin pista elegida).
    static func reiniciar(suite: String) {
        MotorMusica.compartido.reiniciarParaPruebas()
        UserDefaults().removePersistentDomain(forName: suite)
        MusicaFondo.defaults = UserDefaults(suiteName: suite)!
        MusicaFondo.activada = true
    }

    /// Qué condición del arranque no se cumplió (nil si todas), para que el registro del CI lo diga.
    static func faltaEnArranque(_ e: MusicaFondo.Estado) -> String? {
        var falta: [String] = []
        if !e.corriendo { falta.append("no arrancó (motor detenido)") }
        if e.buffersProgramados == 0 { falta.append("no programó compases ni bucle (buffers=0)") }
        if e.nivel <= 0 { falta.append("el nivel no subió (nivel=0)") }
        return falta.isEmpty ? nil : falta.joined(separator: "; ")
    }

    /// Espera hasta que arranque con compases y nivel, o hasta `esperaArranque`.
    @discardableResult
    static func esperarArranque() -> (estado: MusicaFondo.Estado, segundos: Double) {
        let inicio = Date()
        let fin = inicio.addingTimeInterval(esperaArranque)
        while Date() < fin, !MusicaFondo.estado.fallo, faltaEnArranque(MusicaFondo.estado) != nil {
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        }
        return (MusicaFondo.estado, Date().timeIntervalSince(inicio))
    }
}
