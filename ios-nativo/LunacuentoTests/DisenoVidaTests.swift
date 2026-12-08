import XCTest
import CoreGraphics
@testable import Diseno
import Contenido

/// Pruebas de la vida visual del Inicio (paralaje e ilustraciones de acceso). Cuentan como parte de DisenoTests.
extension DisenoTests {
    func testParalajeSeSaturaEnMenosUnoYUno() {
        XCTAssertEqual(MovimientoSuave.normalizar(0), 0)
        XCTAssertEqual(MovimientoSuave.normalizar(10), 1)
        XCTAssertEqual(MovimientoSuave.normalizar(-10), -1)
        XCTAssertEqual(MovimientoSuave.normalizar(0.175), 0.5, accuracy: 0.001)
    }

    func testParalajeSeSuavizaHaciaElObjetivoSinPasarse() {
        var v: CGFloat = 0
        for _ in 0 ..< 200 {
            let nuevo = MovimientoSuave.suavizar(v, hacia: 1)
            XCTAssertGreaterThanOrEqual(nuevo, v)
            XCTAssertLessThanOrEqual(nuevo, 1)
            v = nuevo
        }
        XCTAssertEqual(v, 1, accuracy: 0.001)
    }

    func testLasIlustracionesDeAccesoEstanEnElPaquete() {
        for nombre in ["acceso-leer", "acceso-puzzle", "acceso-pintar"] {
            XCTAssertNotNil(Ilustraciones.imagen(nombre), nombre)
        }
    }
}
