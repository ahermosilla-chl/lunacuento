import AVFoundation
import Contenido
import Diseno

/// Lectura en voz alta con la voz del sistema (AVSpeechSynthesizer). `rango` es la palabra que suena ahora
/// (willSpeakRange), para iluminarla. Cuando exista la narración de ElevenLabs se cambia esta fuente.
public final class NarradorVoz: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published public private(set) var hablando = false
    @Published public private(set) var rango: NSRange?

    /// Se llama al terminar de leer la página (no si se detuvo a mano).
    public var alTerminar: (() -> Void)?

    private let sintetizador = AVSpeechSynthesizer()
    private var actual: AVSpeechUtterance?

    public override init() {
        super.init()
        sintetizador.delegate = self
    }

    public func hablar(_ texto: String, idioma: Idioma, lento: Bool) {
        parar()
        let sesion = AVAudioSession.sharedInstance()
        try? sesion.setCategory(.playback, mode: .spokenAudio)
        try? sesion.setActive(true)
        let frase = AVSpeechUtterance(string: texto)
        frase.voice = AVSpeechSynthesisVoice(language: idioma == .en ? "en-US" : "es-MX")
        frase.rate = lento ? 0.36 : 0.44
        frase.pitchMultiplier = 1.05
        frase.preUtteranceDelay = 0.2
        actual = frase
        hablando = true
        rango = nil
        MusicaFondo.ducking(true) // la música baja a casi nada mientras habla el narrador
        sintetizador.speak(frase)
    }

    public func detener() {
        let hablabaAntes = hablando
        parar()
        if hablabaAntes { Sonidos.restaurarSesionAmbiente() }
        MusicaFondo.ducking(false)
    }

    private func parar() {
        actual = nil
        if sintetizador.isSpeaking { sintetizador.stopSpeaking(at: .immediate) }
        hablando = false
        rango = nil
    }

    public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString characterRange: NSRange, utterance: AVSpeechUtterance) {
        if utterance === actual { rango = characterRange }
    }

    public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        guard utterance === actual else { return }
        actual = nil
        hablando = false
        rango = nil
        Sonidos.restaurarSesionAmbiente()
        MusicaFondo.ducking(false)
        alTerminar?()
    }

    public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        if utterance === actual {
            actual = nil
            hablando = false
            rango = nil
            Sonidos.restaurarSesionAmbiente()
            MusicaFondo.ducking(false)
        }
    }
}
