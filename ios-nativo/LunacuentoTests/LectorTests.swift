import XCTest
@testable import Lector

final class LectorTests: XCTestCase {
    // MARK: Páginas

    func testEstadoAvanzaHastaLaPantallaFinal() {
        var e = EstadoLibro(total: 6)
        XCTAssertEqual(e.indice, 0)
        XCTAssertFalse(e.puedeRetroceder)
        for _ in 0 ..< 6 { e.avanzar() }
        XCTAssertTrue(e.esFinal)
        XCTAssertEqual(e.indice, 6)
        e.avanzar()
        XCTAssertEqual(e.indice, 6, "no pasa de la pantalla final")
        e.retroceder()
        XCTAssertEqual(e.indice, 5)
        XCTAssertFalse(e.esFinal)
    }

    func testEstadoNoRetrocedeBajoCero() {
        var e = EstadoLibro(total: 6)
        e.retroceder()
        XCTAssertEqual(e.indice, 0)
    }

    func testEstadoLimitaElIndiceInicial() {
        XCTAssertEqual(EstadoLibro(total: 6, indice: 99).indice, 6)
        XCTAssertEqual(EstadoLibro(total: 6, indice: -3).indice, 0)
    }

    func testReiniciarVuelveALaPrimeraPagina() {
        var e = EstadoLibro(total: 6, indice: 6)
        e.reiniciar()
        XCTAssertEqual(e.indice, 0)
        XCTAssertTrue(e.puede(.adelante))
        XCTAssertFalse(e.puede(.atras))
    }

    // MARK: Gesto

    func testUmbralDelGesto() {
        XCTAssertEqual(GestoPagina.decidir(desplazamiento: -34, velocidad: 0, ancho: 100), .volver)
        XCTAssertEqual(GestoPagina.decidir(desplazamiento: -36, velocidad: 0, ancho: 100), .completar)
        XCTAssertEqual(GestoPagina.decidir(desplazamiento: 36, velocidad: 0, ancho: 100), .completar)
    }

    func testGolpeRapidoPasaAunqueNoLleguePorDistancia() {
        XCTAssertEqual(GestoPagina.decidir(desplazamiento: -10, velocidad: -900, ancho: 100), .completar)
        XCTAssertEqual(GestoPagina.decidir(desplazamiento: 10, velocidad: 900, ancho: 100), .completar)
    }

    func testGolpeEnSentidoContrarioNoPasa() {
        XCTAssertEqual(GestoPagina.decidir(desplazamiento: -10, velocidad: 900, ancho: 100), .volver)
        XCTAssertEqual(GestoPagina.decidir(desplazamiento: 10, velocidad: -900, ancho: 100), .volver)
    }

    func testDireccionYProgreso() {
        XCTAssertEqual(GestoPagina.direccion(desplazamiento: -5), .adelante)
        XCTAssertEqual(GestoPagina.direccion(desplazamiento: 5), .atras)
        XCTAssertNil(GestoPagina.direccion(desplazamiento: 0))
        XCTAssertEqual(GestoPagina.progreso(desplazamiento: -50, ancho: 100), 0.5, accuracy: 0.0001)
        XCTAssertEqual(GestoPagina.progreso(desplazamiento: 500, ancho: 100), 1)
        XCTAssertEqual(GestoPagina.progreso(desplazamiento: 10, ancho: 0), 0)
    }

    // MARK: Palabras

    func testRangosDePalabras() {
        let texto = "Luna  sube\nal cielo"
        let palabras = Palabras.rangos(en: texto).map { String(texto[$0]) }
        XCTAssertEqual(palabras, ["Luna", "sube", "al", "cielo"])
    }

    func testIndiceDePalabraPorPosicion() {
        let texto = "Luna sube al cielo"
        XCTAssertEqual(Palabras.indice(location: 0, en: texto), 0)
        XCTAssertEqual(Palabras.indice(location: 6, en: texto), 1)
        XCTAssertEqual(Palabras.indice(location: 15, en: texto), 3)
        XCTAssertNil(Palabras.indice(location: 4, en: texto), "el espacio no es palabra")
    }

    // MARK: Temporizador

    func testTemporizadorNingunoNoExiste() {
        XCTAssertNil(TemporizadorDormir(opcion: .ninguno))
    }

    func testTemporizadorDiezMinutos() throws {
        let inicio = Date(timeIntervalSince1970: 1000)
        let t = try XCTUnwrap(TemporizadorDormir(opcion: .minutos10, inicio: inicio))
        XCTAssertEqual(t.restante(ahora: inicio), 600, accuracy: 0.001)
        XCTAssertFalse(t.haTerminado(ahora: inicio.addingTimeInterval(599)))
        XCTAssertTrue(t.haTerminado(ahora: inicio.addingTimeInterval(600)))
        XCTAssertEqual(t.restante(ahora: inicio.addingTimeInterval(900)), 0, accuracy: 0.001)
    }

    func testTemporizadorVeinteMinutos() throws {
        let t = try XCTUnwrap(TemporizadorDormir(opcion: .minutos20, inicio: Date(timeIntervalSince1970: 0)))
        XCTAssertEqual(t.duracion, 1200, accuracy: 0.001)
    }
}
