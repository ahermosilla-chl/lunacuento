import XCTest
@testable import Contenido
@testable import Diseno
@testable import Lector

/// La música de fondo sigue sin cortes al pasar páginas con el narrador.
extension LectorTests {
    fileprivate func esperar(_ segundos: Double) { RunLoop.main.run(until: Date().addingTimeInterval(segundos)) }

    func testPasarSeisPaginasNoReiniciaNiPausaLaMusica() throws {
        let anterior = MusicaFondo.defaults
        MusicaPruebas.reiniciar(suite: "musica-paginas")
        defer { MotorMusica.compartido.reiniciarParaPruebas(); MusicaFondo.defaults = anterior }
        MusicaFondo.lector(true)
        MusicaFondo.iniciar()
        let (arranque, segundos) = MusicaPruebas.esperarArranque()
        try XCTSkipIf(arranque.fallo, "El motor de audio no arrancó en este simulador")
        if let falta = MusicaPruebas.faltaEnArranque(arranque) {
            XCTFail("Arranque incompleto tras \(String(format: "%.2f", segundos)) s: \(falta)")
            return
        }
        esperar(0.6)
        let antes = MusicaFondo.estado

        let cuento = try XCTUnwrap(Biblioteca.catalogo.cuentos.first)
        let narrador = NarradorVoz()
        for i in 0 ..< 6 {
            let texto = personalizar(cuento.paginas[i].texto[.es], nombre: "Emilia")
            let grabada = Narraciones.pagina(cuento: cuento.id, idioma: .es, indice: i, nombre: "Emilia")
            narrador.hablar(texto, idioma: .es, lento: false, grabacion: grabada)
            esperar(0.3)
            narrador.detener()
            esperar(0.2)
        }
        let despues = MusicaFondo.estado
        XCTAssertEqual(despues.reinicios, antes.reinicios, "pasar página no debe reprogramar la música")
        XCTAssertFalse(despues.pausada)
        XCTAssertTrue(despues.corriendo)
        XCTAssertGreaterThan(despues.nivel, 0)
    }
}
