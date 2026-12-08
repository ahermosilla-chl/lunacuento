import XCTest
import SwiftUI
import UIKit
@testable import Diseno

final class DisenoTests: XCTestCase {
    func testFuentesSeRegistran() {
        Fuentes.registrar()
        for nombre in Fuentes.archivos {
            XCTAssertNotNil(UIFont(name: nombre, size: 17), "No se registró \(nombre)")
        }
    }

    private func resolver(_ color: Color, _ estilo: UIUserInterfaceStyle) -> UIColor {
        UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: estilo))
    }

    private func hex(_ color: UIColor) -> UInt32 {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        return (UInt32((r * 255).rounded()) << 16) | (UInt32((g * 255).rounded()) << 8) | UInt32((b * 255).rounded())
    }

    func testFondoCambiaEntreClaroYNoche() {
        XCTAssertEqual(hex(resolver(Paleta.bg, .light)), 0xF6F8FF)
        XCTAssertEqual(hex(resolver(Paleta.bg, .dark)), 0x0F1230)
        XCTAssertEqual(hex(resolver(Paleta.ink, .light)), 0x0F1B3D)
        XCTAssertEqual(hex(resolver(Paleta.ink, .dark)), 0xF1F3FF)
    }

    func testPaletaCompleta() {
        XCTAssertEqual(Paleta.todos.count, 28)
        XCTAssertEqual(hex(resolver(Paleta.nightLine, .light)), 0x5A52C0)
        XCTAssertEqual(hex(resolver(Paleta.nightLine, .dark)), 0x5A52C0)
    }
}

extension DisenoTests {
    func testIlustracionDelCieloEstaEmbebida() {
        XCTAssertNotNil(CieloNocturno.hero)
        XCTAssertEqual(CieloNocturno.hero?.size.width, 2304)
    }
}

@testable import Lunacuento

extension DisenoTests {
    /// El logo del arranque queda en el tercio superior: no baja hasta el niño y el zorro (~40 % del alto)
    /// ni sube bajo la barra de estado, en iPhone chico, iPhone grande e iPad.
    func testLogoDelArranqueEnElTercioSuperior() {
        let pantallas: [(alto: CGFloat, arriba: CGFloat)] = [(667, 20), (874, 62), (956, 62), (1032, 24), (1376, 24)]
        for p in pantallas {
            let escala = ArranqueView.escalaLogo(alto: p.alto)
            let centro = ArranqueView.centroLogoY(alto: p.alto, margenSuperior: p.arriba, escala: escala)
            let medio = ArranqueView.altoLogo * escala / 2
            XCTAssertGreaterThan(centro - medio, p.arriba, "alto \(p.alto): bajo la barra de estado")
            XCTAssertLessThan(centro + medio, p.alto * 0.38, "alto \(p.alto): tapa al niño y al zorro")
        }
    }
}
