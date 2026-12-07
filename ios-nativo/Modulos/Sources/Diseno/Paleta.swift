import SwiftUI
import UIKit

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension Color {
    /// Color que cambia solo entre modo claro y noche.
    init(claro: UInt32, noche: UInt32) {
        self.init(uiColor: UIColor { rasgos in
            UIColor(hex: rasgos.userInterfaceStyle == .dark ? noche : claro)
        })
    }
}

/// Tokens de CLAUDE.md / `src/app/globals.css`, con los mismos nombres. Claro y noche.
public enum Paleta {
    public static let bg = Color(claro: 0xF6F8FF, noche: 0x0F1230)
    public static let surface = Color(claro: 0xFFFFFF, noche: 0x1A1D4B)
    public static let ink = Color(claro: 0x0F1B3D, noche: 0xF1F3FF)
    public static let muted = Color(claro: 0x5A6385, noche: 0xB9BFE8)
    public static let line = Color(claro: 0xE1E5F7, noche: 0x2F3470)

    public static let violet = Color(claro: 0x6D5BFF, noche: 0x6D5BFF)
    public static let violetInk = Color(claro: 0x4F3FD6, noche: 0xB9AFFF)
    public static let violetSoft = Color(claro: 0xE8E5FF, noche: 0x2A2670)
    public static let sun = Color(claro: 0xFFC94D, noche: 0xFFC94D)
    public static let sunInk = Color(claro: 0x3A2A00, noche: 0x3A2A00)
    public static let sunSoft = Color(claro: 0xFFF0C2, noche: 0x5A4614)
    public static let rose = Color(claro: 0xFF6B9E, noche: 0xFF7BAA)
    public static let mint = Color(claro: 0x00C2AB, noche: 0x2BD6BF)
    public static let mintSoft = Color(claro: 0xD9F6F1, noche: 0x10343A)
    public static let sky = Color(claro: 0x4FA9F0, noche: 0x6BB8F5)
    public static let grape = Color(claro: 0x7C6CF0, noche: 0x9A8CFF)

    public static let night = Color(claro: 0x2D2877, noche: 0x241F66)
    public static let night2 = Color(claro: 0x3D36A0, noche: 0x352E8C)
    public static let nightLine = Color(claro: 0x5A52C0, noche: 0x5A52C0)
    public static let night3 = Color(claro: 0x1D1A55, noche: 0x16134A)
    public static let moonText = Color(claro: 0xFFF8E7, noche: 0xFFF8E7)
    public static let moonMuted = Color(claro: 0xD5D2FA, noche: 0xD5D2FA)
    public static let moon = Color(claro: 0xFFE08A, noche: 0xFFE08A)

    public static let wood = Color(claro: 0xE3A35F, noche: 0xA86F3C)
    public static let woodEdge = Color(claro: 0xF4C58F, noche: 0xCC925A)
    public static let paper = Color(claro: 0xFFFDF6, noche: 0xF7F0DE)
    public static let paperInk = Color(claro: 0x0F1B3D, noche: 0x0F1B3D)
    /// Modo dormir: papel oscuro y cálido, con letra crema.
    public static let paperSleep = Color(claro: 0x3A2F36, noche: 0x3A2F36)
    public static let paperSleepInk = Color(claro: 0xFBE9C8, noche: 0xFBE9C8)
    public static let edge = Color(claro: 0xEADFC6, noche: 0xD9C9A6)

    /// Para la muestra del sistema de diseño y para las pruebas.
    public static let todos: [(nombre: String, color: Color)] = [
        ("bg", bg), ("surface", surface), ("ink", ink), ("muted", muted), ("line", line),
        ("violet", violet), ("violetInk", violetInk), ("violetSoft", violetSoft),
        ("sun", sun), ("sunInk", sunInk), ("sunSoft", sunSoft),
        ("rose", rose), ("mint", mint), ("mintSoft", mintSoft), ("sky", sky), ("grape", grape),
        ("night", night), ("night2", night2), ("nightLine", nightLine), ("moonText", moonText), ("moonMuted", moonMuted),
        ("wood", wood), ("woodEdge", woodEdge), ("paper", paper), ("paperInk", paperInk), ("paperSleep", paperSleep), ("paperSleepInk", paperSleepInk), ("edge", edge),
    ]
}

public extension Color {
    /// Color desde "#RRGGBB" (colores de tapa de los cuentos).
    init(hexTexto: String) {
        let limpio = hexTexto.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let valor = UInt32(limpio, radix: 16) ?? 0x2D2877
        self.init(uiColor: UIColor(hex: valor))
    }
}
