import XCTest
@testable import Juegos

final class JuegosTests: XCTestCase {
    /// Respuesta correcta según la escena (independiente del generador).
    private func esperada(_ p: Pregunta<EscenaMates>) -> Int {
        switch p.escena {
        case let .contar(_, n): return n
        case let .sumar(_, a, b): return a + b
        case let .restar(_, total, quitar): return total - quitar
        case .mayor: return p.opciones.compactMap(Int.init).max()!
        case let .serie(t): return t[2] + (t[1] - t[0])
        }
    }

    private func preguntas(_ nivel: NivelMates, semillas: Range<UInt64> = 0..<200) -> [Pregunta<EscenaMates>] {
        semillas.flatMap { s -> [Pregunta<EscenaMates>] in
            var g = GeneradorMates(nivel: nivel, semilla: s)
            return (0..<5).map { _ in g.pregunta() }
        }
    }

    func testUnaSolaCorrectaYDistractoresDistintosNoNegativos() {
        for nivel in NivelMates.allCases {
            for p in preguntas(nivel) {
                let numeros = p.opciones.compactMap(Int.init)
                XCTAssertEqual(numeros.count, p.opciones.count, "opciones numéricas")
                XCTAssertEqual(numeros.count, nivel.cantidadOpciones)
                XCTAssertEqual(Set(numeros).count, numeros.count, "distintas: \(numeros)")
                XCTAssertTrue(numeros.allSatisfy { $0 >= 0 }, "no negativas: \(numeros)")
                XCTAssertEqual(numeros[p.correcta], esperada(p), "\(p.escena)")
                XCTAssertEqual(numeros.filter { $0 == esperada(p) }.count, 1, "una sola correcta")
            }
        }
    }

    func testDistractoresCercanos() {
        for p in preguntas(.uno) {
            let c = esperada(p)
            for n in p.opciones.compactMap(Int.init) where n != c {
                XCTAssertLessThanOrEqual(abs(n - c), 3, "plausible: \(n) vs \(c)")
                XCTAssertGreaterThanOrEqual(n, 1, "contar: nunca 0")
            }
        }
    }

    func testNivelUnoCuentaDeUnoACinco() {
        for p in preguntas(.uno) {
            guard case let .contar(_, n) = p.escena else { return XCTFail("nivel 1 solo cuenta") }
            XCTAssertTrue((1...5).contains(n))
        }
    }

    func testNivelDosCuentaYSumaHastaDiez() {
        var tipos = Set<String>()
        for p in preguntas(.dos) {
            switch p.escena {
            case let .contar(_, n): XCTAssertTrue((1...10).contains(n)); tipos.insert("contar")
            case let .sumar(_, a, b): XCTAssertTrue(a >= 1 && b >= 1 && a + b <= 10); tipos.insert("sumar")
            default: XCTFail("nivel 2: \(p.escena)")
            }
        }
        XCTAssertEqual(tipos, ["contar", "sumar"])
    }

    func testNivelTresSumaRestaMayorYSerieHastaVeinte() {
        var tipos = Set<String>()
        for p in preguntas(.tres) {
            switch p.escena {
            case let .sumar(_, a, b): XCTAssertTrue(a >= 1 && b >= 1 && a + b <= 20); tipos.insert("sumar")
            case let .restar(_, t, q): XCTAssertTrue(t <= 20 && q >= 1 && q <= t); tipos.insert("restar")
            case .mayor: XCTAssertTrue(p.opciones.compactMap(Int.init).allSatisfy { $0 <= 20 }); tipos.insert("mayor")
            case let .serie(t):
                XCTAssertEqual(t.count, 3)
                XCTAssertEqual(t[1] - t[0], t[2] - t[1])
                XCTAssertLessThanOrEqual(esperada(p), 20)
                tipos.insert("serie")
            case .contar: XCTFail("nivel 3 no cuenta")
            }
        }
        XCTAssertEqual(tipos, ["sumar", "restar", "mayor", "serie"])
    }

    func testSemillaDaLaMismaSesionYNoRepiteSeguida() {
        for s in UInt64(0)..<100 {
            for nivel in NivelMates.allCases {
                var a = GeneradorMates(nivel: nivel, semilla: s), b = GeneradorMates(nivel: nivel, semilla: s)
                let sa = a.sesion(), sb = b.sesion()
                XCTAssertEqual(sa.preguntas, sb.preguntas)
                XCTAssertEqual(sa.preguntas.count, 5)
                for (x, y) in zip(sa.preguntas, sa.preguntas.dropFirst()) {
                    XCTAssertFalse(GeneradorMates.misma(x, y), "repetida seguida")
                }
            }
        }
    }

    // MARK: Sesión y estrellas

    private func sesionFija() -> Sesion<Int> {
        Sesion(preguntas: (0..<5).map { Pregunta(enunciadoES: "p\($0)", enunciadoEN: "q\($0)", escena: $0, opciones: ["a", "b", "c"], correcta: 1) })
    }

    func testSesionPuntuaPrimerIntentoYSinCastigo() {
        var s = sesionFija()
        XCTAssertEqual(s.responder(1), .acierto); s.avanzar()
        XCTAssertEqual(s.responder(0), .error(mostrarCorrecta: false))
        XCTAssertEqual(s.responder(0), .ignorada, "la opción apagada no cuenta")
        XCTAssertTrue(s.apagadas.contains(0))
        XCTAssertEqual(s.responder(2), .error(mostrarCorrecta: true))
        XCTAssertTrue(s.mostrarCorrecta)
        XCTAssertEqual(s.responder(1), .acierto); s.avanzar()
        XCTAssertTrue(s.apagadas.isEmpty)
        XCTAssertFalse(s.mostrarCorrecta)
        for _ in 0..<3 { XCTAssertEqual(s.responder(1), .acierto); s.avanzar() }
        XCTAssertTrue(s.terminada)
        XCTAssertEqual(s.puntaje, 4)
        XCTAssertEqual(s.estrellas, 2)
        XCTAssertEqual(s.responder(1), .ignorada)
    }

    func testEstrellasDeUnoATres() {
        XCTAssertEqual(Sesion<Int>.estrellas(puntaje: 5, total: 5), 3)
        XCTAssertEqual(Sesion<Int>.estrellas(puntaje: 3, total: 5), 2)
        XCTAssertEqual(Sesion<Int>.estrellas(puntaje: 2, total: 5), 1)
        XCTAssertEqual(Sesion<Int>.estrellas(puntaje: 0, total: 5), 1)
    }

    func testEstrellasSeGuardanPorJuegoYNivelSoloSiMejoran() {
        let suite = "JuegosTests-\(UUID().uuidString)"
        let d = UserDefaults(suiteName: suite)!
        defer { d.removePersistentDomain(forName: suite) }
        let r = RegistroEstrellas(defaults: d)
        XCTAssertEqual(r.estrellas(juego: "mates", nivel: 1), 0)
        XCTAssertEqual(r.guardar(2, juego: "mates", nivel: 1), 2)
        XCTAssertEqual(r.guardar(1, juego: "mates", nivel: 1), 2, "no baja")
        XCTAssertEqual(r.guardar(3, juego: "mates", nivel: 1), 3)
        XCTAssertEqual(r.estrellas(juego: "mates", nivel: 2), 0, "otro nivel aparte")
        XCTAssertEqual(r.estrellas(juego: "comprension", nivel: 1), 0, "otro juego aparte")
    }

    func testCuadriculaCabeEnElArea() {
        for n in 1...20 {
            let area = CGSize(width: 300, height: 200)
            let (c, lado) = EscenaMatesView.cuadricula(n, area)
            let filas = CGFloat((Double(n) / Double(c)).rounded(.up))
            XCTAssertLessThanOrEqual(CGFloat(c) * lado * 1.15, area.width + 0.01)
            XCTAssertLessThanOrEqual(filas * lado * 1.15, area.height + 0.01)
            XCTAssertGreaterThan(lado, 20)
        }
    }
}
