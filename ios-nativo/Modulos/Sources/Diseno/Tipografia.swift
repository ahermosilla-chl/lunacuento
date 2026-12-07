import SwiftUI
import CoreText

/// Registra Baloo 2 y Nunito (embebidas en el módulo; no hace falta red).
public enum Fuentes {
    public static let archivos = [
        "Baloo2-Medium", "Baloo2-SemiBold", "Baloo2-Bold",
        "Nunito-Regular", "Nunito-SemiBold", "Nunito-Bold", "Nunito-ExtraBold",
    ]

    private static var registradas = false

    /// Se llama una vez al iniciar la app (es seguro llamarla de nuevo).
    public static func registrar() {
        if registradas { return }
        registradas = true
        for nombre in archivos {
            guard let url = Bundle.module.url(forResource: nombre, withExtension: "ttf", subdirectory: "Fuentes") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

public enum PesoBaloo: String {
    case medio = "Baloo2-Medium", semi = "Baloo2-SemiBold", negrita = "Baloo2-Bold"
}

public enum PesoNunito: String {
    case normal = "Nunito-Regular", semi = "Nunito-SemiBold", negrita = "Nunito-Bold", extra = "Nunito-ExtraBold"
}

public extension Font {
    /// Baloo 2: títulos y texto de los cuentos.
    static func baloo(_ tamano: CGFloat, _ peso: PesoBaloo = .semi, relativoA estilo: Font.TextStyle = .title) -> Font {
        .custom(peso.rawValue, size: tamano, relativeTo: estilo)
    }

    /// Nunito: interfaz. Escala con Dynamic Type.
    static func nunito(_ tamano: CGFloat, _ peso: PesoNunito = .normal, relativoA estilo: Font.TextStyle = .body) -> Font {
        .custom(peso.rawValue, size: tamano, relativeTo: estilo)
    }

    /// Baloo 2 de tamaño fijo (texto de los cuentos dentro del libro, que no debe desbordar la página).
    static func balooFija(_ tamano: CGFloat, _ peso: PesoBaloo = .medio) -> Font {
        .custom(peso.rawValue, fixedSize: tamano)
    }
}
