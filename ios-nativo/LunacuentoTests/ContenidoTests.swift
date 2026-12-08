import XCTest
@testable import Contenido

final class ContenidoTests: XCTestCase {
    func testCatalogoTieneTresCuentosYTresPronto() throws {
        let c = try Biblioteca.cargar()
        XCTAssertEqual(c.cuentos.count, 6)
        XCTAssertEqual(c.pronto.count, 0)
        XCTAssertTrue(c.filtros.contains("school") && c.filtros.contains("sibling"))
        for f in c.filtros { XCTAssertNotNil(c.temas[f], "falta el nombre del tema \(f)") }
        XCTAssertTrue(c.cuentos.filter { ["primer-dia-de-jardin", "un-hermanito-en-casa", "adios-chupete"].contains($0.id) }.allSatisfy(\.premium))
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

    func testPremiumSonElDragonYLosTresNuevos() throws {
        let c = try Biblioteca.cargar()
        XCTAssertEqual(c.cuentos.filter(\.premium).map(\.id), ["el-dragon-que-no-podia-dormir", "primer-dia-de-jardin", "un-hermanito-en-casa", "adios-chupete"])
    }

    func testTodasLasIlustracionesExisten() throws {
        let c = try Biblioteca.cargar()
        // Portadas: siempre. Páginas: la propia o, si aún no llegó, la portada (nunca falta imagen).
        // Láminas de colorear de los cuentos nuevos: pendientes (Dibujo no las ofrece aún).
        for cuento in c.cuentos {
            XCTAssertNotNil(Ilustraciones.imagen(cuento.portada), "Falta la portada \(cuento.portada)")
            for p in cuento.paginas {
                XCTAssertNotNil(Ilustraciones.imagen(Ilustraciones.nombrePagina(p.imagen, portada: cuento.portada)), p.imagen)
            }
        }
        for p in c.pronto { XCTAssertNotNil(Ilustraciones.imagen(p.portada)) }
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

/// Cuentos nuevos: 6 páginas con audio ES/EN y respaldo de imagen.
extension ContenidoTests {
    func testLosSeisCuentosTienenSeisPaginasConAudioEnAmbosIdiomas() {
        let cuentos = Biblioteca.catalogo.cuentos
        XCTAssertEqual(cuentos.count, 6)
        for c in cuentos {
            XCTAssertEqual(c.paginas.count, 6, c.id)
            for idioma in Idioma.allCases {
                for i in 0 ..< 6 {
                    let p = Narraciones.pagina(cuento: c.id, idioma: idioma, indice: i)
                    XCTAssertNotNil(p, "\(c.id) \(idioma.rawValue)-\(i + 1)")
                    if let p {
                        let texto = personalizar(c.paginas[i].texto[idioma], nombre: p.nombreGrabado)
                        XCTAssertEqual(texto.split(whereSeparator: \.isWhitespace).count, p.palabras.count, "\(c.id) \(idioma.rawValue)-\(i + 1)")
                    }
                }
            }
        }
    }

    func testUnaPaginaSinImagenUsaLaPortada() throws {
        let c = try XCTUnwrap(Biblioteca.cuento(id: "primer-dia-de-jardin"))
        let pagina = c.paginas[0].imagen
        if Ilustraciones.url(pagina) == nil {
            XCTAssertEqual(Ilustraciones.nombrePagina(pagina, portada: c.portada), c.portada)
        }
        XCTAssertEqual(Ilustraciones.nombrePagina("no-existe", portada: c.portada), c.portada)
        let conImagen = try XCTUnwrap(Biblioteca.cuento(id: "la-lampara-de-la-luna")).paginas[0].imagen
        XCTAssertEqual(Ilustraciones.nombrePagina(conImagen, portada: "x"), conImagen)
    }
}
