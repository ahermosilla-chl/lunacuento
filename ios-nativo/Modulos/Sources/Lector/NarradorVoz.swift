import AVFoundation
import Contenido
import Diseno

/// Lectura en voz alta. Con narración grabada (`PaginaNarrada`) reproduce el m4a e ilumina cada palabra con
/// sus tiempos; si no, usa la voz del sistema (AVSpeechSynthesizer). `rango` es la palabra que suena ahora.
public final class NarradorVoz: NSObject, ObservableObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    @Published public private(set) var hablando = false
    @Published public private(set) var rango: NSRange?

    /// Se llama al terminar de leer la página (no si se detuvo a mano).
    public var alTerminar: (() -> Void)?

    private let sintetizador = AVSpeechSynthesizer()
    private var actual: AVSpeechUtterance?
    private var reproductor: AVAudioPlayer?
    private var reloj: Timer?
    /// Rangos (UTF-16) de las palabras del texto, emparejados por orden con las de la grabación.
    private var rangosTexto: [NSRange] = []
    private var grabada: PaginaNarrada?

    /// Volumen (0…1): baja en el último minuto del temporizador.
    public var volumen: Float = 1 { didSet { reproductor?.volume = volumen } }

    /// Velocidad de la voz grabada en modo dormir.
    public static let velocidadDormir: Float = 0.9

    public override init() {
        super.init()
        sintetizador.delegate = self
        // Llamada, Siri…: al terminar la interrupción la voz grabada sigue donde estaba.
        NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] aviso in
            guard let self, let r = self.reproductor, self.hablando,
                  let n = aviso.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  AVAudioSession.InterruptionType(rawValue: n) == .ended else { return }
            try? PreparacionSesionPublica.preparar()
            r.play()
        }
    }

    /// Con `grabacion` (y su audio en el paquete) suena la voz grabada; si no, la del sistema.
    public func hablar(_ texto: String, idioma: Idioma, lento: Bool, grabacion: PaginaNarrada? = nil) {
        parar()
        if let g = grabacion, let url = Narraciones.url(de: g), reproducirGrabada(g, url: url, texto: texto, lento: lento) { return }
        try? PreparacionSesionPublica.preparar() // misma sesión que la música: no se corta al pasar página
        let frase = AVSpeechUtterance(string: texto)
        frase.voice = AVSpeechSynthesisVoice(language: idioma == .en ? "en-US" : "es-MX")
        frase.rate = lento ? 0.36 : 0.44
        frase.pitchMultiplier = 1.05
        frase.preUtteranceDelay = 0.2
        frase.volume = volumen
        actual = frase
        hablando = true
        rango = nil
        MusicaFondo.ducking(true) // la música baja a casi nada mientras habla el narrador
        sintetizador.speak(frase)
    }

    public func detener() {
        let hablabaAntes = hablando
        parar()
        _ = hablabaAntes
        MusicaFondo.ducking(false)
    }

    private func reproducirGrabada(_ g: PaginaNarrada, url: URL, texto: String, lento: Bool) -> Bool {
        try? PreparacionSesionPublica.preparar() // misma sesión que la música: no se corta al pasar página
        guard let r = try? AVAudioPlayer(contentsOf: url) else { return false }
        r.delegate = self
        r.enableRate = true
        r.rate = lento ? Self.velocidadDormir : 1
        r.volume = volumen
        r.prepareToPlay()
        reproductor = r
        grabada = g
        rangosTexto = Palabras.rangos(en: texto).map { NSRange($0, in: texto) }
        hablando = true
        rango = nil
        MusicaFondo.ducking(true)
        r.play()
        reloj = Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { [weak self] _ in self?.actualizarPalabra() }
        return true
    }

    private func actualizarPalabra() {
        guard let r = reproductor, let g = grabada else { return }
        guard let i = g.indicePalabra(en: r.currentTime), i < rangosTexto.count else { return }
        if rango != rangosTexto[i] { rango = rangosTexto[i] }
    }

    public func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        guard player === reproductor else { return }
        pararGrabada()
        hablando = false
        rango = nil
        MusicaFondo.ducking(false)
        alTerminar?()
    }

    private func pararGrabada() {
        reloj?.invalidate()
        reloj = nil
        reproductor?.stop()
        reproductor = nil
        grabada = nil
    }

    private func parar() {
        pararGrabada()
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
        MusicaFondo.ducking(false)
        alTerminar?()
    }

    public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        if utterance === actual {
            actual = nil
            hablando = false
            rango = nil
                MusicaFondo.ducking(false)
        }
    }
}
