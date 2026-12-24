import XCTest
@testable import Contenido

final class ContenidoTests: XCTestCase {
    func testCatalogoTieneTresCuentosYTresPronto() throws {
        let c = try Biblioteca.cargar()
        XCTAssertEqual(c.cuentos.count, 10)
        XCTAssertEqual(c.pronto.count, 0)
        XCTAssertEqual(c.filtros, ["dark", "share", "sleep", "school", "sibling", "brave", "feelings", "friend", "habits"])
        for id in ["el-doctor-de-peluche", "un-dia-gris", "el-columpio-de-dos", "la-sonrisa-de-la-luna"] { XCTAssertNotNil(c.cuentos.first { $0.id == id }, id) }
        for f in c.filtros { XCTAssertNotNil(c.temas[f], "falta el nombre del tema \(f)") }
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

    func testTodasLasIlustracionesExisten() throws {
        let c = try Biblioteca.cargar()
        // Los 10 cuentos tienen portada y sus 6 páginas propias (los respaldos quedan solo como plan B).
        for cuento in c.cuentos {
            XCTAssertNotNil(Ilustraciones.imagen(cuento.portada), "Falta la portada \(cuento.portada)")
            for p in cuento.paginas { XCTAssertNotNil(Ilustraciones.imagen(p.imagen), "Falta \(p.imagen)") }
        }
        for p in c.pronto { XCTAssertNotNil(Ilustraciones.imagen(p.portada)) }
    }

    /// 1.3: el niño de los cuentos se llama Nico. Ningún texto lleva ya el marcador del nombre.
    func testNingunCuentoLlevaElMarcadorDelNombre() {
        for c in Biblioteca.catalogo.cuentos {
            for idioma in Idioma.allCases {
                XCTAssertFalse(c.titulo[idioma].contains("{n}"), c.id)
                XCTAssertFalse(c.resumen[idioma].contains("{n}"), c.id)
                for p in c.paginas { XCTAssertFalse(p.texto[idioma].contains("{n}"), c.id) }
            }
        }
        let todo = Biblioteca.catalogo.cuentos.flatMap { c in c.paginas.map { $0.texto[.es] } }.joined(separator: " ")
        XCTAssertTrue(todo.contains("Nico"))
    }

    func testTextosDeInterfazExisten() {
        for clave in ["app.nombre", "inicio.elige", "shelf.soon", "gate.cancel", "gate.title"] {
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

    /// 1.3: la narración ya no depende de ningún nombre guardado (antes solo sonaba con "Emilia"/"Emma").
    func testLaNarracionGrabadaNoDependeDelNombreGuardado() throws {
        let ud = UserDefaults.standard
        let anterior = ud.string(forKey: "nombre")
        defer { ud.set(anterior, forKey: "nombre") }
        for nombre in ["Luz", "Tomás", ""] {
            ud.set(nombre, forKey: "nombre")
            for c in Biblioteca.catalogo.cuentos {
                XCTAssertNotNil(Narraciones.pagina(cuento: c.id, idioma: .es, indice: 0), c.id)
                XCTAssertNotNil(Narraciones.pagina(cuento: c.id, idioma: .en, indice: 5), c.id)
            }
        }
        XCTAssertNil(Narraciones.pagina(cuento: "no-existe", idioma: .es, indice: 0))
    }

    func testLaPalabraQueSuenaSeEligePorTiempo() throws {
        let c = try XCTUnwrap(Biblioteca.catalogo.cuentos.first { Narraciones.pagina(cuento: $0.id, idioma: .es, indice: 0) != nil })
        let p = try XCTUnwrap(Narraciones.pagina(cuento: c.id, idioma: .es, indice: 0))
        XCTAssertEqual(p.indicePalabra(en: p.palabras[0].inicio), 0)
        XCTAssertEqual(p.indicePalabra(en: p.palabras[1].inicio + 0.001), 1)
        // Las palabras grabadas coinciden en número con las del texto (se emparejan por orden).
        let texto = c.paginas[0].texto[.es]
        XCTAssertEqual(texto.split(whereSeparator: \.isWhitespace).count, p.palabras.count)
    }
}

/// Cuentos nuevos: 6 páginas con audio ES/EN y respaldo de imagen.
extension ContenidoTests {
    func testLosDiezCuentosTienenSeisPaginasConAudioEnAmbosIdiomas() {
        let cuentos = Biblioteca.catalogo.cuentos
        XCTAssertEqual(cuentos.count, 10)
        for c in cuentos {
            XCTAssertEqual(c.paginas.count, 6, c.id)
            for idioma in Idioma.allCases {
                for i in 0 ..< 6 {
                    let p = Narraciones.pagina(cuento: c.id, idioma: idioma, indice: i)
                    XCTAssertNotNil(p, "\(c.id) \(idioma.rawValue)-\(i + 1)")
                    if let p {
                        // Texto igual al audio: las palabras de la grabación son, una a una y en orden, las del texto
                        // (comparadas sin puntuación ni mayúsculas; los tiempos vienen de la alineación de la grabación).
                        let texto = c.paginas[i].texto[idioma]
                        let delTexto = texto.split(whereSeparator: \.isWhitespace).map { Self.soloLetras(String($0)) }.filter { !$0.isEmpty }
                        let delAudio = p.palabras.map { Self.soloLetras($0.palabra) }.filter { !$0.isEmpty }
                        XCTAssertEqual(delTexto, delAudio, "\(c.id) \(idioma.rawValue)-\(i + 1)")
                        XCTAssertNotNil(Narraciones.url(de: p), "\(c.id) \(idioma.rawValue)-\(i + 1): falta el audio")
                        XCTAssertGreaterThan(p.duracion, 2, "\(c.id) \(idioma.rawValue)-\(i + 1)")
                    }
                }
            }
        }
    }

    static func soloLetras(_ s: String) -> String {
        s.lowercased().unicodeScalars.filter { CharacterSet.letters.contains($0) || CharacterSet.decimalDigits.contains($0) }
            .map(String.init).joined()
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

/// Plan B (ILUSTRACION-PENDIENTE): cada cuento trae color, temas y escena por si faltara una imagen.
extension ContenidoTests {
    func testCuentosTienenEscenaYColorParaElRespaldo() throws {
        for id in ["el-doctor-de-peluche", "un-dia-gris", "el-columpio-de-dos", "la-sonrisa-de-la-luna"] {
            let c = try XCTUnwrap(Biblioteca.cuento(id: id))
            XCTAssertTrue(c.color.hasPrefix("#") && c.color.count == 7, id)
            XCTAssertFalse(c.temas.isEmpty, id)
            for p in c.paginas { XCTAssertTrue(["day", "dusk", "night"].contains(p.escena.t), "\(id): \(p.escena.t)") }
            // Sin imagen, el lector no recibe nada que pintar: PaginaIlustracion dibuja EscenaRespaldo.
            if Ilustraciones.url(c.portada) == nil {
                XCTAssertNil(Ilustraciones.imagen(Ilustraciones.nombrePagina(c.paginas[0].imagen, portada: c.portada)))
            }
        }
    }
}
