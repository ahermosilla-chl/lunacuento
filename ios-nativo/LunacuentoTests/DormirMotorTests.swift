import XCTest
@testable import Dormir

/// Temporizador (lógica pura) y motor de los sonidos para dormir. Cuentan como parte de DormirTests.
extension DormirTests {
    // MARK: Temporizador

    func testElTemporizadorCuentaYTermina() {
        var t = TemporizadorSuenio(minutos: 10)
        XCTAssertEqual(t.restante(ahora: 0), 600)
        XCTAssertTrue(t.enPausa)
        t.reanudar(ahora: 100)
        XCTAssertEqual(t.restante(ahora: 160), 540, accuracy: 0.001)
        XCTAssertFalse(t.terminado(ahora: 699))
        XCTAssertTrue(t.terminado(ahora: 700))
        XCTAssertEqual(t.restante(ahora: 5_000), 0)
    }

    func testVolumenAlEmpezarALaMitadDelFundidoYAlFinal() {
        var t = TemporizadorSuenio(minutos: 10)
        t.reanudar(ahora: 0)
        XCTAssertEqual(t.volumen(ahora: 0), 0, accuracy: 0.001, "empieza en silencio (fundido de entrada)")
        XCTAssertEqual(t.volumen(ahora: 1), 0.5, accuracy: 0.001)
        XCTAssertEqual(t.volumen(ahora: 300), 1, accuracy: 0.001)
        XCTAssertEqual(t.volumen(ahora: 540), 1, accuracy: 0.001, "el fundido de salida empieza a 60 s del final")
        XCTAssertEqual(t.volumen(ahora: 570), 0.5, accuracy: 0.001, "mitad del fundido")
        XCTAssertEqual(t.volumen(ahora: 600), 0, accuracy: 0.001)
        // Baja sin saltos: nunca sube durante el fundido de salida.
        var anterior: Float = 1
        for s in stride(from: 540.0, through: 600, by: 0.5) {
            let v = t.volumen(ahora: s)
            XCTAssertLessThanOrEqual(v, anterior + 1e-6)
            anterior = v
        }
    }

    func testLaPausaCongelaElTiempoRestante() {
        var t = TemporizadorSuenio(minutos: 20)
        t.reanudar(ahora: 0)
        t.pausar(ahora: 300)
        XCTAssertEqual(t.restante(ahora: 300), 900)
        XCTAssertEqual(t.restante(ahora: 10_000), 900, "en pausa no corre")
        t.reanudar(ahora: 10_000)
        XCTAssertEqual(t.restante(ahora: 10_060), 840, accuracy: 0.001)
        XCTAssertEqual(t.volumen(ahora: 10_000), 0, accuracy: 0.001, "al reanudar vuelve a entrar suave")
    }

    func testReiniciarCambiaLaDuracionYEmpiezaDeCero() {
        var t = TemporizadorSuenio(minutos: 10)
        t.reanudar(ahora: 0)
        t.reiniciar(minutos: 30)
        XCTAssertTrue(t.enPausa)
        XCTAssertEqual(t.restante(ahora: 999), 1_800)
        XCTAssertEqual(TemporizadorSuenio.opciones, [10, 20, 30])
    }

    // MARK: Motor (con reloj falso; el audio real arranca en el simulador)

    func testCambiarDeSonidoNoReiniciaElTemporizador() {
        let m = MotorDormir.compartido
        m.reiniciarParaPruebas()
        defer { m.reiniciarParaPruebas() }
        var ahora: TimeInterval = 1_000
        m.reloj = { ahora }
        m.reproducir(.lluvia, minutos: 10)
        ahora += 120
        m.cambiarSonido(.mar)
        XCTAssertEqual(m.sonido, .mar)
        XCTAssertEqual(m.restante, 480, accuracy: 0.001)
        m.pausar()
        ahora += 500
        XCTAssertEqual(m.restante, 480, accuracy: 0.001, "la pausa congela el temporizador")
        XCTAssertFalse(m.sonando)
    }

    func testAlTerminarElTemporizadorSeApagaYQuedaTerminado() {
        let m = MotorDormir.compartido
        m.reiniciarParaPruebas()
        defer { m.reiniciarParaPruebas() }
        var ahora: TimeInterval = 50
        m.reloj = { ahora }
        m.reproducir(.ruidoBlanco, minutos: 10)
        ahora += 601
        let fin = Date().addingTimeInterval(3)
        while Date() < fin, !m.terminado { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
        XCTAssertTrue(m.terminado, "el pulso debe ver el fin del temporizador")
        XCTAssertFalse(m.sonando)
        XCTAssertEqual(m.volumenNodo, 0)
    }

    /// Arranque real: el bucle se sintetiza, se programa y el volumen sube con el fundido de entrada.
    func testElMotorArrancaYProgramaElBucle() throws {
        let m = MotorDormir.compartido
        m.reiniciarParaPruebas()
        defer { m.reiniciarParaPruebas() }
        m.reproducir(.ruidoBlanco, minutos: 10)
        let inicio = Date(), fin = inicio.addingTimeInterval(20)
        while Date() < fin, m.buffersProgramados == 0 || m.volumenNodo <= 0 {
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        }
        let segundos = Date().timeIntervalSince(inicio)
        let medicion = m.ultimaMedicion.map { "síntesis \(String(format: "%.2f", $0.segundos)) s, \($0.bytes / 1024) KB" } ?? "sin medición"
        print("ESTADO_DORMIR corriendo=\(m.motorCorriendo) buffers=\(m.buffersProgramados) volumen=\(m.volumenNodo) en \(String(format: "%.2f", segundos)) s · \(medicion)")
        try XCTSkipUnless(m.motorCorriendo, "El motor de audio no arrancó en este simulador")
        XCTAssertGreaterThan(m.buffersProgramados, 0, "no programó el bucle · \(medicion)")
        XCTAssertGreaterThan(m.volumenNodo, 0, "el volumen no subió")
        XCTAssertTrue(m.sonando)
    }
}
