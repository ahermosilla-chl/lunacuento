import Contenido
import XCTest
@testable import Juegos

/// Letras (datos y evaluador): cuentan como parte de JuegosTests.
extension JuegosTests {
    /// Recorre el trazo con un pequeño temblor determinista (como un dedo).
    private func dibujar(_ t: TrazoLetra, temblor: CGFloat = 0.02) -> [CGPoint] {
        t.controles(paso: 0.015).enumerated().map { i, p in
            CGPoint(x: p.x + temblor * sin(CGFloat(i) * 1.7), y: p.y + temblor * cos(CGFloat(i) * 2.3))
        }
    }

    func testAlfabetosESConEnieYEN() {
        let es = AlfabetoTrazos.letras(.es).map(\.id)
        let en = AlfabetoTrazos.letras(.en).map(\.id)
        XCTAssertEqual(es.count, 27)
        XCTAssertEqual(en.count, 26)
        XCTAssertEqual(es[14], "Ñ", "la Ñ va después de la N")
        XCTAssertFalse(en.contains("Ñ"))
        XCTAssertEqual(en.joined(), "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
    }

    func testTrazosDentroDelCuadrado() {
        for l in AlfabetoTrazos.base {
            XCTAssertFalse(l.trazos.isEmpty, l.id)
            for t in l.trazos {
                XCTAssertGreaterThan(t.largo, 0.1, l.id)
                for p in t.puntos {
                    XCTAssertTrue((0...1).contains(p.x) && (0...1).contains(p.y), "\(l.id): \(p)")
                }
            }
        }
    }

    func testCadaTrazoBienHechoPasaEnTodosLosNiveles() {
        for l in AlfabetoTrazos.base {
            for (i, t) in l.trazos.enumerated() {
                for n in NivelLetras.allCases {
                    let r = EvaluadorTrazo.evaluar(dibujar(t, temblor: n.tolerancia * 0.3), contra: t, nivel: n)
                    XCTAssertTrue(r.valido, "\(l.id) trazo \(i + 1), nivel \(n): \(r)")
                }
            }
        }
    }

    func testUnTrazoEquivocadoNoPasa() {
        let i = AlfabetoTrazos.letra("I")!.trazos[0]                  // vertical
        let horizontal = TrazoLetra(CGPoint(x: 0.1, y: 0.5)).a(0.9, 0.5)
        for n in NivelLetras.allCases {
            XCTAssertFalse(EvaluadorTrazo.evaluar(dibujar(horizontal), contra: i, nivel: n).valido)
        }
        // Medio trazo no alcanza.
        let medio = TrazoLetra(CGPoint(x: 0.5, y: 0.1)).a(0.5, 0.45)
        XCTAssertFalse(EvaluadorTrazo.evaluar(dibujar(medio), contra: i, nivel: .facil).valido)
        // Rayar todo el cuadrado no vale.
        var garabato: [CGPoint] = []
        for k in 0..<200 { garabato.append(CGPoint(x: CGFloat(k % 20) / 20, y: CGFloat(k / 20) / 10)) }
        XCTAssertFalse(EvaluadorTrazo.evaluar(garabato, contra: i, nivel: .facil).valido)
    }

    func testAlRevesSoloEnFacil() {
        let l = AlfabetoTrazos.letra("L")!.trazos[0]
        let reves = Array(dibujar(l).reversed())
        XCTAssertTrue(EvaluadorTrazo.evaluar(reves, contra: l, nivel: .facil).valido)
        XCTAssertFalse(EvaluadorTrazo.evaluar(reves, contra: l, nivel: .medio).valido)
        XCTAssertFalse(EvaluadorTrazo.evaluar(reves, contra: l, nivel: .dificil).valido)
    }

    func testCadaLetraTienePalabraConSuLetraYClipUnico() {
        for idioma in [Idioma.es, .en] {
            var clips = Set<String>()
            for l in AlfabetoTrazos.letras(idioma) {
                let p = PalabraLetra.de(l.id, idioma: idioma)
                XCTAssertNotNil(p, "\(idioma) \(l.id)")
                XCTAssertTrue(p!.texto.hasPrefix(l.id + " "), p!.texto)
                let palabra = p!.texto.split(separator: " ").last!
                XCTAssertEqual(palabra.uppercased().first.map(String.init), l.id, p!.texto)
                if let ilus = p!.ilustracion { XCTAssertNotNil(Ilustraciones.url(ilus), ilus) }
                XCTAssertTrue(clips.insert(p!.clip).inserted)
            }
        }
        XCTAssertEqual(PalabraLetra.de("L", idioma: .es)?.texto, "L de Luna")
        XCTAssertEqual(PalabraLetra.de("L", idioma: .en)?.texto, "L for Luna")
        XCTAssertEqual(PalabraLetra.clip("Ñ"), "let-enie")
    }

    func testProgresoLetrasEmpiezaEnFacilYGuarda() {
        let ud = UserDefaults(suiteName: "letras-\(UUID().uuidString)")!
        let p = ProgresoLetras(defaults: ud)
        XCTAssertEqual(p.ultimoNivel, .facil)
        p.marcar("A", nivel: .facil)
        p.marcar("A", nivel: .facil)
        p.marcar("Ñ", nivel: .facil)
        XCTAssertEqual(ProgresoLetras(defaults: ud).hechas(.facil), ["A", "Ñ"])
        XCTAssertTrue(p.hechas(.medio).isEmpty)
    }
}
