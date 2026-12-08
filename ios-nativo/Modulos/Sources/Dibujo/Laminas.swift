import Contenido
import Foundation
import UIKit

/// Texto corto bilingüe del módulo (ES/EN según el idioma del dispositivo).
func T(_ es: String, _ en: String) -> String { Idioma.actual == .en ? en : es }

/// Una lámina de línea para colorear (`Resources/Laminas/colorear-<id>.png`).
public struct Lamina: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let es: String
    public let en: String
    public let gratis: Bool

    public var titulo: String { Idioma.actual == .en ? en : es }
    public var recurso: String { "colorear-\(id)" }
}

public enum CatalogoLaminas {
    private struct Archivo: Decodable { let laminas: [Lamina] }

    /// Las 18 láminas de `laminas.json`, en su orden.
    public static let todas: [Lamina] = {
        guard let url = Bundle.module.url(forResource: "laminas", withExtension: "json"),
              let datos = try? Data(contentsOf: url),
              let archivo = try? JSONDecoder().decode(Archivo.self, from: datos) else { return [] }
        return archivo.laminas
    }()

    public static func imagen(_ lamina: Lamina) -> UIImage? {
        if let ui = UIImage(named: lamina.recurso, in: .module, compatibleWith: nil) { return ui }
        guard let url = Bundle.module.url(forResource: lamina.recurso, withExtension: "png") else { return nil }
        return UIImage(contentsOfFile: url.path)
    }

    /// Píxeles en grises de 8 bits de la lámina, para `RegionesRaster`.
    public static func gris(_ imagen: UIImage) -> (datos: [UInt8], ancho: Int, alto: Int)? {
        guard let cg = imagen.cgImage else { return nil }
        let w = cg.width, h = cg.height
        var datos = [UInt8](repeating: 255, count: w * h)
        let ok = datos.withUnsafeMutableBytes { buf -> Bool in
            guard let ctx = CGContext(data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
                                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            ctx.setFillColor(gray: 1, alpha: 1)
            ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        return ok ? (datos, w, h) : nil
    }
}

/// Quién puede colorear qué lámina. El acceso real (compra) llega en F4.
public protocol AccesoLaminas {
    func puedeUsar(_ lamina: Lamina) -> Bool
}

/// Implementación temporal: solo las gratis; en DEBUG se desbloquea todo.
public struct AccesoLaminasTemporal: AccesoLaminas {
    public init() {}

    public func puedeUsar(_ lamina: Lamina) -> Bool {
        #if DEBUG
        return true
        #else
        return lamina.gratis
        #endif
    }
}

/// Acceso de pruebas con un resultado fijo.
public struct AccesoLaminasFijo: AccesoLaminas {
    public let todo: Bool
    public init(todo: Bool) { self.todo = todo }
    public func puedeUsar(_ lamina: Lamina) -> Bool { todo || lamina.gratis }
}

/// Colores de pintar: tokens de CLAUDE.md (valores fijos, el papel siempre es claro).
public struct ColorDibujo: Identifiable, Hashable, Sendable {
    public let id: String
    public let hex: UInt32
    public let es: String
    public let en: String

    public var nombre: String { Idioma.actual == .en ? en : es }
    public var ui: UIColor {
        UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }

    public static let paleta: [ColorDibujo] = [
        .init(id: "violet", hex: 0x6D5BFF, es: "Violeta", en: "Violet"),
        .init(id: "grape", hex: 0x7C6CF0, es: "Uva", en: "Grape"),
        .init(id: "sky", hex: 0x4FA9F0, es: "Cielo", en: "Sky"),
        .init(id: "mint", hex: 0x00C2AB, es: "Menta", en: "Mint"),
        .init(id: "sun", hex: 0xFFC94D, es: "Sol", en: "Sun"),
        .init(id: "wood", hex: 0xE3A35F, es: "Madera", en: "Wood"),
        .init(id: "rose", hex: 0xFF6B9E, es: "Rosa", en: "Pink"),
        .init(id: "night", hex: 0x2D2877, es: "Noche", en: "Night"),
        .init(id: "ink", hex: 0x0F1B3D, es: "Tinta", en: "Ink"),
        .init(id: "violetSoft", hex: 0xE8E5FF, es: "Lila claro", en: "Light lilac"),
        .init(id: "sunSoft", hex: 0xFFF0C2, es: "Crema", en: "Cream"),
        .init(id: "mintSoft", hex: 0xD9F6F1, es: "Menta claro", en: "Light mint"),
        .init(id: "paper", hex: 0xFFFFFF, es: "Blanco", en: "White"),
    ]
}
