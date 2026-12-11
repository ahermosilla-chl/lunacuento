import XCTest
@testable import Compras
import Contenido
import Juegos

/// Modelo 1.2: app gratis + compra única "Lunacuento completo".
final class AccesoTests: XCTestCase {
    // MARK: Mapa de acceso (qué queda abierto en gratis)

    func testEnCompletoTodoAbierto() {
        for b in BloqueAcceso.allCases {
            for i in 0 ..< 40 { XCTAssertTrue(MapaAcceso.abierto(b, indice: i, acceso: .completo), "\(b) \(i)") }
        }
    }

    func testCantidadesGratis() {
        let esperado: [BloqueAcceso: Int] = [.cuentos: 2, .sonidosDormir: 1, .nivelesMemorice: 1, .letras: 5,
                                             .puzzlesPorNivel: 1, .laminas: 3, .nivelesMates: 1, .nivelesComprension: 1]
        for b in BloqueAcceso.allCases {
            let abiertos = (0 ..< 40).filter { MapaAcceso.abierto(b, indice: $0, acceso: .gratis) }
            XCTAssertEqual(abiertos, Array(0 ..< esperado[b]!), "\(b)")
        }
    }

    func testCuentosGratisSonLosDosPrimerosDelEstante() {
        let cuentos = Biblioteca.catalogo.cuentos
        XCTAssertGreaterThan(cuentos.count, 2)
        XCTAssertTrue(MapaAcceso.cuentoAbierto(cuentos[0].id, en: cuentos, acceso: .gratis))
        XCTAssertTrue(MapaAcceso.cuentoAbierto(cuentos[1].id, en: cuentos, acceso: .gratis))
        for c in cuentos.dropFirst(2) { XCTAssertFalse(MapaAcceso.cuentoAbierto(c.id, en: cuentos, acceso: .gratis), c.id) }
        XCTAssertFalse(MapaAcceso.cuentoAbierto("no-existe", en: cuentos, acceso: .gratis))
    }

    func testLasLetrasGratisSonAHastaE() {
        // El orden de las listas manda: en ES y EN las 5 primeras son A–E.
        for idioma in [Idioma.es, .en] {
            let abiertas = AlfabetoTrazos.letras(idioma).enumerated()
                .filter { MapaAcceso.abierto(.letras, indice: $0.offset, acceso: .gratis) }.map(\.element.id)
            XCTAssertEqual(abiertas, ["A", "B", "C", "D", "E"], "\(idioma)")
        }
    }

    // MARK: Quien compró la 1.0 (AppTransaction.originalAppVersion = número de build)

    func testReglaDeBuilds() {
        XCTAssertEqual(CompradorAnterior.primerBuildGratis, 4)
        XCTAssertTrue(CompradorAnterior.compro10(originalAppVersion: "1"))
        XCTAssertTrue(CompradorAnterior.compro10(originalAppVersion: "2"))
        XCTAssertTrue(CompradorAnterior.compro10(originalAppVersion: "3"))
        XCTAssertFalse(CompradorAnterior.compro10(originalAppVersion: "4"))
        XCTAssertFalse(CompradorAnterior.compro10(originalAppVersion: "12"))
        // Sandbox y TestFlight: siempre "1.0" → no cuenta como comprador de la 1.0.
        XCTAssertFalse(CompradorAnterior.compro10(originalAppVersion: "1.0"))
        XCTAssertFalse(CompradorAnterior.compro10(originalAppVersion: ""))
    }

    func testElBuildDeEstaVersionEsElPrimeroGratis() {
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        XCTAssertEqual(build.flatMap(Int.init), CompradorAnterior.primerBuildGratis)
    }

    // MARK: Decisión de acceso

    func testDecision() {
        typealias D = DecisionAcceso
        XCTAssertEqual(D.resolver(compra: false, app10: false, app10Guardado: nil).acceso, .gratis)
        XCTAssertEqual(D.resolver(compra: true, app10: false, app10Guardado: nil).acceso, .completo)
        XCTAssertEqual(D.resolver(compra: false, app10: true, app10Guardado: nil).acceso, .completo)
        XCTAssertEqual(D.resolver(compra: false, app10: false, app10Guardado: nil, simular10: true).acceso, .completo)
        // Se guarda lo que respondió AppTransaction.
        XCTAssertEqual(D.resolver(compra: false, app10: true, app10Guardado: nil).app10Guardar, true)
    }

    /// Sin red o con AppTransaction fallando: vale la última respuesta guardada; nunca se le quita el acceso.
    func testSinRedSeUsaLoGuardado() {
        let r = DecisionAcceso.resolver(compra: false, app10: nil, app10Guardado: true)
        XCTAssertEqual(r.acceso, .completo)
        XCTAssertEqual(r.app10Guardar, true)
        let nuevo = DecisionAcceso.resolver(compra: false, app10: nil, app10Guardado: nil)
        XCTAssertEqual(nuevo.acceso, .gratis)
        XCTAssertNil(nuevo.app10Guardar)
    }
}
