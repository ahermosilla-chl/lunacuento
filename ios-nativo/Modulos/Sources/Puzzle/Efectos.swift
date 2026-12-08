import Diseno
import UIKit

/// Háptica y sonido del puzzle (sonidos de Diseno: respetan el interruptor de silencio y el ajuste de sonido).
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
        if conSonido { Sonidos.reproducir(.magia) }
        firme.prepare()
    }

    public func completar() {
        aviso.notificationOccurred(.success)
        if conSonido { Sonidos.reproducir(.celebrate) }
    }
}
