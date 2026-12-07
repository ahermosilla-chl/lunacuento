import XCTest
@testable import Contenido

final class ContenidoTests: XCTestCase {
    func testCatalogoTieneTresCuentosYTresPronto() throws {
        let c = try Biblioteca.cargar()
        XCTAssertEqual(c.cuentos.count, 3)
        XCTAssertEqual(c.pronto.count, 3)
        XCTAssertEqual(c.nombrePorDefecto.es, "Emilia")
        XCTAssertEqual(c.nombrePorDefecto.en, "Emma")
    }

    func testCadaCuentoTieneSeisPaginasEnAmbosIdiomas() throws {
        for cuento in try Biblioteca.cargar().cuentos {
            XCTAssertEqual(cuento.paginas.count, 6, cuento.id)
            XCTAssertFalse(cuento.titulo.es.isEmpty)
            XCTAssertFalse(cuento.titulo.en.isEmpty)
            for pagina in cuento.paginas {
                XCTAssertFalse(pagina.texto.es.isEmpty, cuento.id)
                XCTAssertFalse(pagina.texto.en.isEmpty, cuento.id)
            }
        }
    }

    func testSoloElDragonEsPremium() throws {
        let c = try Biblioteca.cargar()
        XCTAssertEqual(c.cuentos.filter(\.premium).map(\.id), ["el-dragon-que-no-podia-dormir"])
    }

    func testTodasLasIlustracionesExisten() throws {
        let c = try Biblioteca.cargar()
        var nombres: [String] = []
        for cuento in c.cuentos {
            nombres += [cuento.portada, cuento.colorear] + cuento.paginas.map(\.imagen)
        }
        nombres += c.pronto.map(\.portada)
        XCTAssertEqual(nombres.count, 27)
        for nombre in nombres {
            XCTAssertNotNil(Ilustraciones.imagen(nombre), "Falta la ilustración \(nombre)")
        }
    }

    func testPersonalizarReemplazaElNombre() {
        XCTAssertEqual(personalizar("Hola, {n}. Buenas noches, {n}.", nombre: "Luz"), "Hola, Luz. Buenas noches, Luz.")
    }

    func testTextosDeInterfazExisten() {
        for clave in ["app.nombre", "inicio.elige", "shelf.soon", "buy.restore", "gate.title"] {
            let texto = L(clave)
            XCTAssertFalse(texto.isEmpty)
            XCTAssertNotEqual(texto, clave, "Falta la traducción de \(clave)")
        }
    }

    func testDatosDeAudioQuedanVaciosHastaAutorizar() throws {
        for cuento in try Biblioteca.cargar().cuentos {
            XCTAssertTrue(cuento.paginas.allSatisfy { $0.audio == nil })
        }
    }
}
