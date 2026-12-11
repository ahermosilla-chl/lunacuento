import XCTest
@testable import Juegos

/// Memorice (lógica): cuentan como parte de JuegosTests.
extension JuegosTests {
    func testHayFigurasDeLosDiezCuentos() {
        XCTAssertGreaterThanOrEqual(FiguraMemorice.todas.count, 8, "hacen falta 8 figuras para el nivel difícil")
        XCTAssertEqual(Set(FiguraMemorice.todas.map(\.id)).count, FiguraMemorice.todas.count)
    }

    func testCadaFiguraApareceDosVecesYLosParesSegunNivel() {
        for nivel in NivelMemorice.allCases {
            let t = TableroMemorice(nivel: nivel, semilla: 3)
            XCTAssertEqual(t.cartas.count, nivel.pares * 2)
            let cuentas = Dictionary(grouping: t.cartas, by: \.figura).mapValues(\.count)
            XCTAssertEqual(cuentas.count, nivel.pares)
            XCTAssertTrue(cuentas.values.allSatisfy { $0 == 2 })
            XCTAssertEqual(t.cartas.count % nivel.columnas(apaisado: false), 0)
            XCTAssertEqual(t.cartas.count % nivel.columnas(apaisado: true), 0)
        }
        XCTAssertEqual(NivelMemorice.allCases.map(\.pares), [4, 6, 8])
    }

    func testBarajadoDeterministaConSemilla() {
        let a = TableroMemorice(nivel: .dificil, semilla: 42).cartas.map(\.figura.id)
        let b = TableroMemorice(nivel: .dificil, semilla: 42).cartas.map(\.figura.id)
        let c = TableroMemorice(nivel: .dificil, semilla: 43).cartas.map(\.figura.id)
        XCTAssertEqual(a, b)
        XCTAssertNotEqual(a, c)
    }

    private func pareja(_ t: TableroMemorice) -> (Int, Int) {
        let i = t.cartas.firstIndex { !$0.resuelta }!
        let j = t.cartas.indices.first { $0 != i && t.cartas[$0].figura == t.cartas[i].figura }!
        return (i, j)
    }

    func testParejaQuedaResueltaYNoSeVoltean3() {
        var t = TableroMemorice(nivel: .facil, semilla: 1)
        let (i, j) = pareja(t)
        let otra = t.cartas.indices.first { t.cartas[$0].figura != t.cartas[i].figura }!
        XCTAssertEqual(t.voltear(i), .primera)
        XCTAssertEqual(t.voltear(i), .ignorado, "la misma carta no cuenta dos veces")
        XCTAssertEqual(t.voltear(otra), .noPareja)
        XCTAssertEqual(t.cartas.filter(\.bocaArriba).count, 2)
        // Tercer toque: primero se tapan las dos, nunca hay 3 abiertas.
        XCTAssertEqual(t.voltear(j), .primera)
        XCTAssertEqual(t.cartas.filter(\.bocaArriba).count, 1)
        XCTAssertEqual(t.voltear(i), .pareja)
        XCTAssertTrue(t.cartas[i].resuelta && t.cartas[j].resuelta)
        XCTAssertEqual(t.voltear(i), .ignorado, "una resuelta no se voltea")
        XCTAssertEqual(t.intentos, 2)
    }

    func testTerminaConTodosLosPares() {
        var t = TableroMemorice(nivel: .medio, semilla: 9)
        while !t.terminado {
            let (i, j) = pareja(t)
            t.voltear(i)
            XCTAssertEqual(t.voltear(j), .pareja)
        }
        XCTAssertEqual(t.paresEncontrados, 6)
        XCTAssertEqual(t.intentos, 6)
    }

    func testElProgresoPersisteYEmpiezaEnFacil() {
        let ud = UserDefaults(suiteName: "memorice-\(UUID().uuidString)")!
        let p = ProgresoMemorice(defaults: ud)
        XCTAssertEqual(p.ultimoNivel, .facil, "sin datos, empieza en fácil")
        XCTAssertNil(p.mejor(.facil))
        XCTAssertTrue(p.registrar(ganada: .facil, intentos: 7))
        XCTAssertFalse(p.registrar(ganada: .facil, intentos: 9))
        XCTAssertTrue(p.registrar(ganada: .facil, intentos: 5))
        XCTAssertEqual(ProgresoMemorice(defaults: ud).ganadas(.facil), 3)
        XCTAssertEqual(ProgresoMemorice(defaults: ud).mejor(.facil), 5)
        p.ultimoNivel = .medio
        XCTAssertEqual(ProgresoMemorice(defaults: ud).ultimoNivel, .medio)
    }
}
