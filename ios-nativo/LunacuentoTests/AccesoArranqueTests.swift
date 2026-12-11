import XCTest
import Contenido

/// Primer arranque de la 1.2 en un teléfono que tenía la 1.0: sin decisión guardada no hay candados
/// hasta que Compras responde (o pasan 2 s).
extension AccesoTests {
    private func defaultsVacios() -> UserDefaults {
        let nombre = "pruebas.acceso.\(UUID().uuidString)"
        let d = UserDefaults(suiteName: nombre)!
        d.removePersistentDomain(forName: nombre)
        return d
    }

    func testSinDecisionGuardadaNoHayCandadosHastaLaRespuesta() {
        let estado = EstadoAcceso(defaults: defaultsVacios(), espera: 60)
        XCTAssertTrue(estado.pendiente)
        let quinto = Biblioteca.catalogo.cuentos[4].id
        XCTAssertTrue(estado.cuentoAbierto(quinto), "sin respuesta aún, nada con candado")
        XCTAssertTrue(estado.abierto(.sonidosDormir, 3))
        // Responde Compras: comprador de la 1.0 → todo abierto, sin haber visto candados.
        estado.fijar(.completo)
        XCTAssertFalse(estado.pendiente)
        XCTAssertTrue(estado.cuentoAbierto(quinto))
    }

    func testSinDecisionYRespuestaGratisAparecenLosCandados() {
        let estado = EstadoAcceso(defaults: defaultsVacios(), espera: 60)
        estado.fijar(.gratis) // mismo valor que el inicial: igual termina la espera
        XCTAssertFalse(estado.pendiente)
        XCTAssertFalse(estado.abierto(.sonidosDormir, 3))
    }

    func testSinRespuestaLaEsperaTerminaSola() {
        let estado = EstadoAcceso(defaults: defaultsVacios(), espera: 0.2)
        XCTAssertTrue(estado.pendiente)
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        XCTAssertFalse(estado.pendiente)
        XCTAssertFalse(estado.abierto(.laminas, 5), "sin respuesta en 2 s, queda en gratis")
    }

    func testConDecisionGuardadaNoHayEspera() {
        let d = defaultsVacios()
        d.set(true, forKey: EstadoAcceso.claveCompleto)
        let completo = EstadoAcceso(defaults: d, espera: 60)
        XCTAssertFalse(completo.pendiente)
        XCTAssertEqual(completo.acceso, .completo)
        d.set(false, forKey: EstadoAcceso.claveCompleto)
        let gratis = EstadoAcceso(defaults: d, espera: 60)
        XCTAssertFalse(gratis.pendiente)
        XCTAssertFalse(gratis.abierto(.cuentos, 4))
    }
}
