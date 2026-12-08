import AVFoundation
import Contenido
import Diseno

/// Lee en voz alta el enunciado. Punto de extensión: hoy `VozSistema` (AVSpeechSynthesizer); mañana una
/// implementación con audio grabado que use `Pregunta.idAudio` y caiga a la voz del sistema si falta.
public protocol LectorEnunciados: AnyObject {
    func leer(_ texto: String, idAudio: String?, idioma: Idioma)
    func detener()
}

public enum VozJuegos {
    /// Se puede reemplazar (audio grabado, pruebas).
    public static var lector: LectorEnunciados = VozSistema()
}

/// Voz del sistema, algo lenta y clara para niños. Respeta el interruptor de sonido (`Sonidos.activado`).
public final class VozSistema: LectorEnunciados {
    private let sintetizador = AVSpeechSynthesizer()
    public init() {}

    public func leer(_ texto: String, idAudio: String?, idioma: Idioma) {
        detener()
        guard Sonidos.activado else { return }
        try? PreparacionSesionPublica.preparar()
        let frase = AVSpeechUtterance(string: texto)
        frase.voice = AVSpeechSynthesisVoice(language: idioma == .en ? "en-US" : "es-MX")
        frase.rate = 0.42
        frase.pitchMultiplier = 1.08
        sintetizador.speak(frase)
    }

    public func detener() {
        if sintetizador.isSpeaking { sintetizador.stopSpeaking(at: .immediate) }
    }
}
