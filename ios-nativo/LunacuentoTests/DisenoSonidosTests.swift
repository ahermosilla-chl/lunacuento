import XCTest
@testable import Diseno

/// Pruebas del motor de sonido (síntesis y ajuste). Cuentan como parte de DisenoTests.
extension DisenoTests {
    func testTodosLosSonidosTienenMuestrasValidas() {
        for s in Sonido.allCases {
            let m = SintesisSonidos.muestras(s)
            XCTAssertGreaterThan(m.count, 1000, "\(s) está vacío")
            XCTAssertTrue(m.allSatisfy { $0.isFinite && abs($0) <= 1 }, "\(s) pasa de ±1 o tiene valores no válidos")
            XCTAssertGreaterThan(m.map { abs($0) }.max() ?? 0, 0.005, "\(s) suena demasiado bajo o es silencio")
            XCTAssertLessThan(m.map { abs($0) }.max() ?? 1, 0.9, "\(s) debe ser suave")
        }
    }

    func testLaSintesisEsDeterminista() {
        for s in [Sonido.page, .open, .whoosh] {
            XCTAssertEqual(SintesisSonidos.muestras(s), SintesisSonidos.muestras(s))
        }
    }

    func testDuracionesRazonables() {
        func seg(_ s: Sonido) -> Double { Double(SintesisSonidos.muestras(s).count) / SintesisSonidos.tasa }
        XCTAssertLessThan(seg(.click), 0.3)
        XCTAssertGreaterThan(seg(.open), 1.5)
        XCTAssertGreaterThan(seg(.celebrate), 1.5)
        XCTAssertLessThan(seg(.magia), 2)
    }

    private func conAjusteAislado(_ cuerpo: () -> Void) {
        let nombre = "SonidosTests.\(UUID().uuidString)"
        let ud = UserDefaults(suiteName: nombre)!
        let anterior = Sonidos.defaults, sinMotor = Sonidos.sinMotor
        Sonidos.defaults = ud
        Sonidos.sinMotor = true
        cuerpo()
        Sonidos.defaults = anterior
        Sonidos.sinMotor = sinMotor
        ud.removePersistentDomain(forName: nombre)
    }

    func testElSonidoEstaActivadoPorDefectoYElAjusteSePersiste() {
        conAjusteAislado {
            XCTAssertTrue(Sonidos.activado, "por defecto suena")
            Sonidos.activado = false
            XCTAssertFalse(Sonidos.activado)
            XCTAssertEqual(Sonidos.defaults.object(forKey: "lc_sound") as? Bool, false, "se guarda en lc_sound")
            Sonidos.activado = true
            XCTAssertTrue(Sonidos.activado)
        }
    }

    func testReproducirConSonidoApagadoNoHaceNada() {
        conAjusteAislado {
            Sonidos.activado = false
            let antes = Sonidos.reproducciones
            for s in Sonido.allCases { Sonidos.reproducir(s); Sonidos.tocar(s) }
            XCTAssertEqual(Sonidos.reproducciones, antes)
            Sonidos.activado = true
            Sonidos.reproducir(.magia)
            XCTAssertEqual(Sonidos.reproducciones, antes + 1)
        }
    }

    func testLaRafagaLanzaEntreSeisYDiezEstrellas() {
        for d in 0 ..< 40 {
            let n = RafagaEstrellas.cantidad(d)
            XCTAssertTrue((6 ... 10).contains(n))
        }
    }
}
