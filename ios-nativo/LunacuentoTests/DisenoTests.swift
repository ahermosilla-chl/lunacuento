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
        XCTAssertEqual(Paleta.todos.count, 26)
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
