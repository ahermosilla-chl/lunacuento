import XCTest
@testable import Contenido
@testable import Diseno
@testable import Juegos
@testable import Lector

/// 1.3: treinta lunas, actualización desde la 1.2 y cuentos siempre con voz grabada.
final class Version13Tests: XCTestCase {
    private func suite() -> UserDefaults {
        let nombre = "lc.v13.\(UUID().uuidString)"
        let ud = UserDefaults(suiteName: nombre)!
        ud.removePersistentDomain(forName: nombre)
        return ud
    }

    private var santiago: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Santiago")!
        return c
    }

    private func fecha(_ dia: Int, _ hora: Int, mes: Int = 12) -> Date {
        santiago.date(from: DateComponents(year: 2026, month: mes, day: dia, hour: hora))!
    }

    // MARK: Treinta lunas

    func testCadaNocheLeidaEnciendeUnaLunaYNoSeRepite() {
        let lunas = TreintaLunas(defaults: suite())
        XCTAssertEqual(lunas.encendidas, 0)
        XCTAssertTrue(lunas.registrar(fecha(20, 21), calendario: santiago))
        XCTAssertFalse(lunas.registrar(fecha(20, 22), calendario: santiago), "otro cuento la misma noche no suma")
        XCTAssertFalse(lunas.registrar(fecha(21, 2), calendario: santiago), "la madrugada es la misma noche")
        XCTAssertTrue(lunas.registrar(fecha(21, 20), calendario: santiago))
        XCTAssertEqual(lunas.encendidas, 2)
        XCTAssertEqual(lunas.noches, ["2026-12-20", "2026-12-21"])
    }

    func testNoHayRachasSaltarseNochesNoApagaNada() {
        let lunas = TreintaLunas(defaults: suite())
        lunas.registrar(fecha(1, 21), calendario: santiago)
        lunas.registrar(fecha(2, 21), calendario: santiago)
        lunas.registrar(fecha(19, 21), calendario: santiago) // 17 noches después
        XCTAssertEqual(lunas.encendidas, 3)
    }

    func testAlLlenarTreintaEmpiezaOtroCieloSinPerderLoGanado() {
        XCTAssertEqual(TreintaLunas.encendidas(total: 0), 0)
        XCTAssertEqual(TreintaLunas.encendidas(total: 29), 29)
        XCTAssertEqual(TreintaLunas.encendidas(total: 30), 30, "el cielo lleno se ve lleno")
        XCTAssertEqual(TreintaLunas.cielosCompletos(total: 30), 0)
        XCTAssertEqual(TreintaLunas.encendidas(total: 31), 1)
        XCTAssertEqual(TreintaLunas.cielosCompletos(total: 31), 1)
        XCTAssertEqual(TreintaLunas.encendidas(total: 60), 30)
    }

    func testLaNanaDura10o20o30MinutosYPorDefecto20() {
        let ud = suite()
        XCTAssertEqual(AjustesDormir.minutosNana(defaults: ud), 20)
        ud.set(30, forKey: AjustesDormir.claveNana)
        XCTAssertEqual(AjustesDormir.minutosNana(defaults: ud), 30)
        ud.set(7, forKey: AjustesDormir.claveNana)
        XCTAssertEqual(AjustesDormir.minutosNana(defaults: ud), 20, "un valor raro vuelve al de por defecto")
        let inicio = Date()
        let t = TemporizadorDormir(minutos: 10, inicio: inicio)
        XCTAssertEqual(t.volumen(ahora: inicio), 1)
        XCTAssertLessThan(t.volumen(ahora: inicio.addingTimeInterval(600 - 20)), 1, "baja en el último minuto")
        XCTAssertTrue(t.haTerminado(ahora: inicio.addingTimeInterval(600)))
    }

    // MARK: Actualización desde la 1.2

    /// Quien venía de la 1.2 con un nombre guardado conserva la compra, el progreso, los favoritos y los leídos.
    /// El nombre ya no se usa ni se pregunta, pero no se borra nada.
    func testActualizarDesdeLa12ConNombreYCompraConservaTodo() {
        let ud = suite()
        // Estado tal como lo dejaba la 1.2.
        ud.set("Martina", forKey: "nombre")
        ud.set(true, forKey: EstadoAcceso.claveCompleto)
        let progreso = AlmacenProgreso(defaults: ud)
        progreso.guardar(cuento: "un-dia-gris", pagina: 3)
        _ = progreso.alternarFavorito("tilo-y-las-moras")
        ud.set(["la-lampara-de-la-luna"], forKey: AlmacenProgreso.claveLeidos)
        ud.set("bosque", forKey: MusicaFondo.clavePista)
        ud.set(2, forKey: "lc_juegos_estrellas_mates_1")

        // La 1.3 arranca sobre esos mismos datos.
        let acceso = EstadoAcceso(defaults: ud)
        XCTAssertTrue(acceso.completo, "la compra sigue abierta")
        for c in Biblioteca.catalogo.cuentos { XCTAssertTrue(acceso.cuentoAbierto(c.id), c.id) }
        let despues = AlmacenProgreso(defaults: ud)
        XCTAssertEqual(despues.ultimo()?.cuentoId, "un-dia-gris")
        XCTAssertEqual(despues.pagina(de: "un-dia-gris"), 3)
        XCTAssertEqual(despues.favoritos(), ["tilo-y-las-moras"])
        XCTAssertEqual(despues.leidos(), ["la-lampara-de-la-luna"])
        XCTAssertEqual(ud.integer(forKey: "lc_juegos_estrellas_mates_1"), 2)
        XCTAssertEqual(ud.string(forKey: "nombre"), "Martina", "el nombre guardado no se toca")
        XCTAssertEqual(TreintaLunas(defaults: ud).encendidas, 0, "las lunas empiezan en cero")
        // La pista elegida en la 1.2 sigue valiendo si es de Jugar; si era de las retiradas, vuelve a Juguetona.
        XCTAssertEqual(PistaMusica(rawValue: "bosque"), .bosque)
        XCTAssertNil(PistaMusica(rawValue: "arrullo"))
        XCTAssertEqual(FuenteMusica.elegir(ambito: .jugar, noche: false, nana: false, elegida: PistaMusica(rawValue: "nubes")) { _ in true },
                       .pista(.juguetona))
    }

    func testSinCompraSiguenAbiertosSoloLosDosPrimerosCuentos() {
        let acceso = EstadoAcceso(defaults: suite())
        guard !acceso.completo else { return } // en capturas se puede forzar con -acceso
        let ids = Biblioteca.catalogo.cuentos.map(\.id)
        XCTAssertEqual(acceso.cuentosAbiertos.map(\.id), Array(ids.prefix(2)))
    }

    // MARK: Siempre voz grabada

    /// Los cuentos no usan la voz del sistema: sin grabación, el narrador no habla.
    func testElNarradorSoloHablaConGrabacion() {
        let narrador = NarradorVoz()
        XCTAssertFalse(narrador.hablar("Hola", lento: false, grabacion: nil))
        XCTAssertFalse(narrador.reanudar())
        narrador.detener()
    }

    /// Mates cuenta objetos ilustrados del paquete (sin dibujos planos), cada uno con su clip.
    func testLosObjetosDeMatesSonIlustracionesConSuClip() {
        XCTAssertEqual(ObjetoMates.allCases.count, 4)
        for o in ObjetoMates.allCases {
            XCTAssertNotNil(Ilustraciones.imagen(o.imagen), o.imagen)
            for idioma in Idioma.allCases {
                XCTAssertEqual(VozGrabada.faltantes(["m-contar-\(o.rawValue)"], idioma: idioma), [], "\(o.rawValue) \(idioma.rawValue)")
            }
        }
        for clip in ["sec-cuentos", "sec-pintar", "sec-jugar", "sec-puzzle"] {
            for idioma in Idioma.allCases { XCTAssertEqual(VozGrabada.faltantes([clip], idioma: idioma), [], clip) }
        }
    }

    /// Las fichas de los juegos tienen fondo blanco (antes crema: se veían como recuadros beige).
    func testLasFichasDeLosJuegosTienenFondoBlanco() throws {
        for nombre in ["item-manzana", "animal-conejo", "item-nido", "animal-vaca"] {
            let cg = try XCTUnwrap(Ilustraciones.imagen(nombre)?.cgImage, nombre)
            var px = [UInt8](repeating: 0, count: 4)
            let ctx = try XCTUnwrap(CGContext(data: &px, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                              space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            let esquina = try XCTUnwrap(cg.cropping(to: CGRect(x: 0, y: 0, width: 8, height: 8)))
            ctx.draw(esquina, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            XCTAssertGreaterThanOrEqual(px[0], 250, nombre)
            XCTAssertGreaterThanOrEqual(px[1], 250, nombre)
            XCTAssertGreaterThanOrEqual(px[2], 250, nombre)
        }
    }
}
