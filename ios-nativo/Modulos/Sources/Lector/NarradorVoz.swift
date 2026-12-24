import AVFoundation
import Contenido
import Diseno

/// Lectura en voz alta: siempre la narración grabada (`PaginaNarrada`). Reproduce el m4a e ilumina cada
/// palabra con sus tiempos. Los cuentos no usan nunca la voz del sistema. `rango` es la palabra que suena.
public final class NarradorVoz: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published public private(set) var hablando = false
    @Published public private(set) var rango: NSRange?

    /// Se llama al terminar de leer la página (no si se detuvo a mano).
    public var alTerminar: (() -> Void)?

    private var reproductor: AVAudioPlayer?
    private var reloj: Timer?
    /// Rangos (UTF-16) de las palabras del texto, emparejados por orden con las de la grabación.
    private var rangosTexto: [NSRange] = []
    private var grabada: PaginaNarrada?
    private var enPausa = false

    /// Volumen (0…1).
    public var volumen: Float = 1 { didSet { reproductor?.volume = volumen } }

    /// Velocidad de la voz grabada en modo dormir.
    public static let velocidadDormir: Float = 0.9

    public override init() {
        super.init()
        // Llamada, Siri…: al terminar la interrupción la voz sigue donde estaba.
        NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] aviso in
            guard let self, let r = self.reproductor, self.hablando, !self.enPausa,
                  let n = aviso.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  AVAudioSession.InterruptionType(rawValue: n) == .ended else { return }
            try? PreparacionSesionPublica.preparar()
            r.play()
        }
    }

    /// Lee la página con su grabación. Devuelve false si falta el audio (no debería: hay una prueba).
    @discardableResult
    public func hablar(_ texto: String, lento: Bool, grabacion: PaginaNarrada?) -> Bool {
        parar()
        guard let g = grabacion, let url = Narraciones.url(de: g) else { return false }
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
        enPausa = false
        rango = nil
        MusicaFondo.ducking(true) // la música baja con suavidad mientras habla la voz
        r.play()
        reloj = Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { [weak self] _ in self?.actualizarPalabra() }
        return true
    }

    /// Pausa en el punto exacto (se retoma con `reanudar`).
    public func pausar() {
        guard hablando, let r = reproductor else { return }
        r.pause()
        enPausa = true
        MusicaFondo.ducking(false)
    }

    /// Sigue donde quedó. Devuelve false si no había nada en pausa.
    @discardableResult
    public func reanudar() -> Bool {
        guard hablando, enPausa, let r = reproductor else { return false }
        try? PreparacionSesionPublica.preparar()
        enPausa = false
        MusicaFondo.ducking(true)
        r.play()
        return true
    }

    /// Cambia la velocidad sin cortar la página (al entrar o salir del modo dormir).
    public func lento(_ activo: Bool) {
        reproductor?.rate = activo ? Self.velocidadDormir : 1
    }

    public func detener() {
        parar()
        MusicaFondo.ducking(false)
    }

    private func actualizarPalabra() {
        guard let r = reproductor, let g = grabada else { return }
        guard let i = g.indicePalabra(en: r.currentTime), i < rangosTexto.count else { return }
        if rango != rangosTexto[i] { rango = rangosTexto[i] }
    }

    public func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        guard player === reproductor else { return }
        parar()
        MusicaFondo.ducking(false)
        alTerminar?()
    }

    private func parar() {
        reloj?.invalidate()
        reloj = nil
        reproductor?.stop()
        reproductor = nil
        grabada = nil
        hablando = false
        enPausa = false
        rango = nil
    }
}
