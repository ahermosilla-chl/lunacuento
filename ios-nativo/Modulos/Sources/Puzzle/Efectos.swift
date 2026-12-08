import UIKit
import AudioToolbox

/// Háptica y sonido del puzzle. Los sonidos son del sistema (respetan el interruptor de silencio);
/// no se añaden archivos de audio.
@MainActor
public final class EfectosPuzzle {
    private let suave = UIImpactFeedbackGenerator(style: .light)
    private let firme = UIImpactFeedbackGenerator(style: .medium)
    private let aviso = UINotificationFeedbackGenerator()
    public var conSonido = true

    public init() {
        suave.prepare()
        firme.prepare()
    }

    public func levantar() {
        suave.impactOccurred(intensity: 0.5)
    }

    public func encajar() {
        firme.impactOccurred()
        if conSonido { AudioServicesPlaySystemSound(1104) }
        firme.prepare()
    }

    public func completar() {
        aviso.notificationOccurred(.success)
        if conSonido { AudioServicesPlaySystemSound(1025) }
    }
}
