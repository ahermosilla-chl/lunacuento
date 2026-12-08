import XCTest
@testable import Contenido
@testable import Diseno
@testable import Lector

/// La música de fondo sigue sin cortes al pasar páginas con el narrador.
extension LectorTests {
    fileprivate func esperar(_ segundos: Double) { RunLoop.main.run(until: Date().addingTimeInterval(segundos)) }

    func testPasarSeisPaginasNoReiniciaNiPausaLaMusica() throws {
        let anterior = MusicaFondo.defaults
        MusicaFondo.defaults = UserDefaults(suiteName: "musica-paginas")!
        MusicaFondo.activada = true
        defer { MusicaFondo.lector(false); MusicaFondo.detener(); MusicaFondo.defaults = anterior }
        MusicaFondo.lector(true)
        MusicaFondo.iniciar()
        let fin = Date().addingTimeInterval(5)
        while Date() < fin, MusicaFondo.estado.buffersProgramados == 0 { esperar(0.05) }
        esperar(0.6)
        let antes = MusicaFondo.estado
        try XCTSkipIf(antes.fallo, "El motor de audio no arrancó en este simulador")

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
