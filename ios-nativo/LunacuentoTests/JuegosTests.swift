import XCTest
@testable import Juegos
import Contenido

final class JuegosTests: XCTestCase {
    /// Respuesta correcta según la escena (independiente del generador).
    private func esperada(_ p: Pregunta<EscenaMates>) -> Int {
        switch p.escena {
        case let .contar(_, n): return n
        case let .sumar(_, a, b): return a + b
        case let .restar(_, total, quitar): return total - quitar
        case let .mayor(n): return n.max()!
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
            case let .mayor(n):
                // La escena muestra exactamente las opciones, en el mismo orden, sin repetidos; la correcta es el mayor.
                XCTAssertEqual(n.map(String.init), p.opciones)
                XCTAssertEqual(Set(n).count, n.count)
                XCTAssertEqual(p.opciones[p.correcta], String(n.max()!))
                XCTAssertTrue(n.allSatisfy { $0 <= 20 })
                tipos.insert("mayor")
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

    // MARK: Voz grabada (regla: siempre ElevenLabs, nunca la voz del sistema)

    /// Todas las escenas que Mates puede generar en sus 3 niveles.
    private func todasLasEscenasDeMates() -> [EscenaMates] {
        var e: [EscenaMates] = [.mayor([14, 9, 12]), .serie([2, 4, 6])]
        for o in ObjetoMates.allCases {
            for n in 1...10 { e.append(.contar(o, n)) }
            for total in 2...20 {
                for a in 1..<total { e.append(.sumar(o, a, total - a)) }
                for q in 1...total { e.append(.restar(o, total: total, quitar: q)) }
            }
        }
        return e
    }

    func testTodoEnunciadoDeMatesTieneSusClipsEnEsYEn() {
        var faltan = Set<String>()
        for escena in todasLasEscenasDeMates() {
            let clips = GeneradorMates.clips(escena)
            XCTAssertFalse(clips.isEmpty)
            for idioma in Idioma.allCases {
                VozGrabada.faltantes(clips, idioma: idioma).forEach { faltan.insert("\(idioma.rawValue)/\($0)") }
            }
        }
        XCTAssertEqual(faltan, [], "Faltan clips: \(faltan.sorted())")
        // Lo que genera de verdad usa esos mismos clips.
        for nivel in NivelMates.allCases {
            for p in preguntas(nivel) { XCTAssertEqual(p.clips, GeneradorMates.clips(p.escena)) }
        }
    }

    func testTodoEnunciadoDeComprensionYLaRetroalimentacionTienenClipsEnEsYEn() {
        let banco = BancoComprension.compartido
        XCTAssertEqual(banco.preguntas.count, 44)
        var clips = VozJuegos.clipsAcierto + VozJuegos.clipsReintento
        for e in banco.preguntas { clips += GeneradorComprension.clips(e) }
        for idioma in Idioma.allCases {
            XCTAssertEqual(VozGrabada.faltantes(clips, idioma: idioma), [], idioma.rawValue)
        }
    }

    func testVozGrabadaNoLeeSiFaltaUnClip() {
        XCTAssertEqual(VozGrabada.faltantes(["m-mayor", "no-existe"], idioma: .es), ["no-existe"])
        XCTAssertEqual(VozGrabada().duracion(clips: ["no-existe"], idioma: .es), 0)
        XCTAssertGreaterThan(VozGrabada().duracion(clips: ["m-cuanto-es", "m-num-3"], idioma: .es), 1)
        XCTAssertTrue(VozJuegos.lector is VozGrabada)
    }

    // MARK: Comprensión

    func testBancoDeComprensionEsValido() {
        let banco = BancoComprension.compartido
        XCTAssertEqual(Set(banco.preguntas.map(\.id)).count, banco.preguntas.count, "ids únicos")
        for e in banco.preguntas {
            XCTAssertFalse(e.distractores.contains(e.correcta), e.id)
            XCTAssertEqual(Set(e.distractores).count, e.distractores.count, e.id)
            XCTAssertEqual(e.distractores.count, 2, e.id)
            XCTAssertFalse(e.enunciado.es.isEmpty || e.enunciado.en.isEmpty, e.id)
            if e.tipo == "cuento" {
                let cuento = try? XCTUnwrap(e.cuento.flatMap(Biblioteca.cuento(id:)), e.id)
                XCTAssertNotNil(cuento, e.id)
                for pag in [e.correcta] + e.distractores {
                    XCTAssertNotNil(Ilustraciones.url(pag), "página \(pag)")
                    XCTAssertTrue(pag.hasPrefix("pagina-\(e.cuento ?? "")-"), pag)
                }
            } else {
                XCTAssertEqual(e.tipo, "dibujo")
                for item in [e.correcta] + e.distractores { XCTAssertNotNil(banco.items[item], "ítem \(item) en \(e.id)") }
                if let a = e.animal { XCTAssertNotNil(banco.animales[a], "animal \(a)") }
            }
        }
    }

    func testBancoEnLaAppEsIgualAlDeDocs() throws {
        let docs = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("docs/juegos/comprension-banco.json")
        guard FileManager.default.fileExists(atPath: docs.path) else { throw XCTSkip("sin acceso a docs/") }
        let app = try XCTUnwrap(Bundle(for: JuegosTests.self).url(forResource: "comprension", withExtension: "json")
            ?? Self.urlBancoEnModulo())
        XCTAssertEqual(try Data(contentsOf: docs), try Data(contentsOf: app), "Copia docs/juegos/comprension-banco.json a Juegos/Resources/comprension.json")
    }

    private static func urlBancoEnModulo() -> URL? {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Modulos/Sources/Juegos/Resources/comprension.json")
    }

    func testCadaNivelDeComprensionDaCincoDelTipoEsperado() {
        for nivel in NivelComprension.allCases {
            for semilla in UInt64(0)..<50 {
                var g = GeneradorComprension(nivel: nivel, nombre: "Emilia", semilla: semilla)
                let s = g.sesion()
                XCTAssertEqual(s.preguntas.count, 5)
                XCTAssertEqual(Set(s.preguntas.map(\.clips)).count, 5, "5 preguntas distintas")
                for (x, y) in zip(s.preguntas, s.preguntas.dropFirst()) {
                    XCTAssertNotEqual(x.enunciadoES, y.enunciadoES, "mismo enunciado seguido")
                }
                for p in s.preguntas {
                    XCTAssertEqual(p.opciones.count, 3)
                    XCTAssertEqual(Set(p.opciones).count, 3)
                    switch (nivel, p.escena) {
                    case (.uno, .animal(_, come: true)): break
                    case (.dos, .animal(_, come: false)), (.dos, .pregunta): break
                    case (.tres, .cuento): XCTAssertTrue(p.opciones.allSatisfy { $0.hasPrefix("pagina-") })
                    default: XCTFail("nivel \(nivel) con escena \(p.escena)")
                    }
                }
            }
            XCTAssertEqual(GeneradorComprension(nivel: nivel, nombre: "x").disponibles.count, [.uno: 10, .dos: 14, .tres: 20][nivel])
        }
    }

    func testComprensionMismaSemillaMismaSesionYCorrectaVariable() {
        var a = GeneradorComprension(nivel: .tres, nombre: "Emilia", semilla: 7)
        var b = GeneradorComprension(nivel: .tres, nombre: "Emilia", semilla: 7)
        XCTAssertEqual(a.sesion().preguntas, b.sesion().preguntas)
        var posiciones = Set<Int>()
        for s in UInt64(0)..<30 {
            var g = GeneradorComprension(nivel: .uno, nombre: "x", semilla: s)
            g.sesion().preguntas.forEach { posiciones.insert($0.correcta) }
        }
        XCTAssertEqual(posiciones, [0, 1, 2], "la correcta cambia de lugar")
    }

    func testNivel3BuscaLaEscena() {
        let banco = BancoComprension.compartido
        let cuentos = banco.preguntas.filter { $0.tipo == "cuento" }
        XCTAssertEqual(Set(cuentos.map(\.id)), Set((1...20).map { "cuento-\($0)" }))
        for e in banco.preguntas {
            let opciones = [e.correcta] + e.distractores
            XCTAssertEqual(Set(opciones).count, opciones.count, "opciones distintas en \(e.id)")
            XCTAssertEqual(opciones.filter { $0 == e.correcta }.count, 1, e.id)
        }
        for i in 1...20 {
            for idioma in Idioma.allCases {
                XCTAssertNotNil(VozGrabada.url("comp-cuento-\(i)", idioma: idioma), "comp-cuento-\(i) \(idioma.rawValue)")
            }
        }
        // Todas las páginas de opciones existen en Contenido/Ilustraciones.
        for e in cuentos {
            for pag in [e.correcta] + e.distractores { XCTAssertNotNil(Ilustraciones.imagen(pag), pag) }
        }
        XCTAssertEqual(NivelComprension.tres.titulo, Idioma.actual == .en ? "Find the scene" : "Busca la escena")
    }

    func testPreguntasSinAnimalNoTienenDibujo() {
        // usa-1..8: escena .pregunta (se muestran sin dibujo, con opciones cuadradas grandes).
        let banco = BancoComprension.compartido
        let usa = banco.preguntas.filter { $0.tema == "usa" }
        XCTAssertEqual(usa.count, 8)
        for e in usa {
            var g = GeneradorComprension(nivel: .dos, nombre: "x", semilla: 1)
            XCTAssertEqual(g.pregunta(e).escena, .pregunta, e.id)
        }
        XCTAssertEqual(SinEscena.paginas.proporcion, 1.5)
        XCTAssertEqual(SinEscena.cuadrados.proporcion, 1)
    }

    func testNombreSeSustituyeEnLosEnunciados() {
        XCTAssertEqual(GeneradorComprension.conNombre("¿Qué hizo {n}?", "Tomás"), "¿Qué hizo Tomás?")
        let banco = BancoComprension.compartido
        if let e = banco.preguntas.first(where: { $0.enunciado.es.contains("{n}") }) {
            var g = GeneradorComprension(nivel: .tres, nombre: "Tomás", semilla: 1)
            let p = g.pregunta(e)
            XCTAssertTrue(p.enunciadoES.contains("Tomás") && !p.enunciadoES.contains("{n}"))
            XCTAssertFalse(p.enunciadoEN.contains("{n}"))
        }
    }
}
