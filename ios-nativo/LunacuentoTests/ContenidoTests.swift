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

final class FiltrosYProgresoTests: XCTestCase {
    func testRangoDeEdad() {
        XCTAssertEqual(Edades.rango("3–6"), 3...6)
        XCTAssertEqual(Edades.rango("4-5"), 4...5)
        XCTAssertNil(Edades.rango("todas"))
    }

    func testFiltroPorEdadUsaSolapamiento() {
        let f = FiltroEstante(edad: .de4a5)
        XCTAssertTrue(f.admite(temas: [], edad: "3–6"))
        XCTAssertFalse(f.admite(temas: [], edad: "6–7"))
        XCTAssertTrue(FiltroEstante(edad: .de6a7).admite(temas: [], edad: "3–6"))
    }

    func testFiltroPorTema() {
        let f = FiltroEstante(tema: "sleep")
        XCTAssertTrue(f.admite(temas: ["sleep", "dark"], edad: "3–6"))
        XCTAssertFalse(f.admite(temas: ["share"], edad: "3–6"))
        XCTAssertTrue(FiltroEstante().admite(temas: [], edad: "3–6"), "sin filtros admite todo")
    }

    private func almacen() -> (AlmacenProgreso, UserDefaults) {
        let suite = "lc.pruebas.\(UUID().uuidString)"
        let ud = UserDefaults(suiteName: suite)!
        ud.removePersistentDomain(forName: suite)
        return (AlmacenProgreso(defaults: ud), ud)
    }

    func testProgresoSeGuardaPorCuento() {
        let (a, _) = almacen()
        XCTAssertNil(a.pagina(de: "luna"))
        XCTAssertNil(a.ultimo())
        a.guardar(cuento: "luna", pagina: 3)
        a.guardar(cuento: "bosque", pagina: 1)
        XCTAssertEqual(a.pagina(de: "luna"), 3)
        XCTAssertEqual(a.ultimo()?.cuentoId, "bosque")
        XCTAssertEqual(a.ultimo()?.pagina, 1)
    }

    func testTerminarBorraElProgreso() {
        let (a, _) = almacen()
        a.guardar(cuento: "luna", pagina: 4)
        a.terminar(cuento: "luna")
        XCTAssertNil(a.pagina(de: "luna"))
    }
}

/// Narración grabada: índice, audio en el paquete y emparejado por nombre.
extension ContenidoTests {
    func testCadaPaginaNarradaTieneSuAudioYTiemposCrecientes() {
        for c in Biblioteca.catalogo.cuentos {
            for idioma in Idioma.allCases {
                for i in 0 ..< c.paginas.count {
                    guard let p = Narraciones.pagina(cuento: c.id, idioma: idioma, indice: i) else { continue }
                    XCTAssertNotNil(Narraciones.url(de: p))
                    XCTAssertFalse(p.palabras.isEmpty)
                    XCTAssertEqual(p.palabras.map(\.inicio), p.palabras.map(\.inicio).sorted())
                }
            }
        }
    }

    func testLaNarracionGrabadaSoloSirveConElNombreGrabado() throws {
        let c = try XCTUnwrap(Biblioteca.catalogo.cuentos.first { Narraciones.pagina(cuento: $0.id, idioma: .es, indice: 0) != nil })
        let p = try XCTUnwrap(Narraciones.pagina(cuento: c.id, idioma: .es, indice: 0))
        XCTAssertNotNil(Narraciones.pagina(cuento: c.id, idioma: .es, indice: 0, nombre: p.nombreGrabado))
        XCTAssertNil(Narraciones.pagina(cuento: c.id, idioma: .es, indice: 0, nombre: "Luz"))
        XCTAssertNil(Narraciones.pagina(cuento: "no-existe", idioma: .es, indice: 0))
    }

    func testLaPalabraQueSuenaSeEligePorTiempo() throws {
        let c = try XCTUnwrap(Biblioteca.catalogo.cuentos.first { Narraciones.pagina(cuento: $0.id, idioma: .es, indice: 0) != nil })
        let p = try XCTUnwrap(Narraciones.pagina(cuento: c.id, idioma: .es, indice: 0))
        XCTAssertEqual(p.indicePalabra(en: p.palabras[0].inicio), 0)
        XCTAssertEqual(p.indicePalabra(en: p.palabras[1].inicio + 0.001), 1)
        // Las palabras grabadas coinciden en número con las del texto (se emparejan por orden).
        let texto = personalizar(c.paginas[0].texto[.es], nombre: p.nombreGrabado)
        XCTAssertEqual(texto.split(whereSeparator: \.isWhitespace).count, p.palabras.count)
    }
}
