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
}
