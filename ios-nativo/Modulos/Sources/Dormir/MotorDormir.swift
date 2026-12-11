import AVFoundation
import Combine
import Contenido
import Diseno
import MediaPlayer
import os

/// Motor de los sonidos para dormir: un `AVAudioEngine` propio con un nodo que repite el bucle
/// sintetizado (`.loops`, sin síntesis en tiempo real). Sesión `.playback` compartida con la app (sigue con
/// la pantalla bloqueada), temporizador con fundido, controles en la pantalla bloqueada y pausa ante
/// llamadas o al desconectar los auriculares. Mientras suena, la música de fondo de la app se detiene.
public final class MotorDormir: ObservableObject {
    public static let compartido = MotorDormir()

    @Published public private(set) var sonido: SonidoDormir?
    @Published public private(set) var sonando = false
    /// El temporizador llegó a cero: la vista apaga la luna y muestra "Buenas noches".
    @Published public private(set) var terminado = false
    @Published public private(set) var temporizador = TemporizadorSuenio(minutos: 20)

    /// Reloj monótono (segundos). Se puede cambiar en pruebas.
    var reloj: () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }

    /// Medición del último bucle preparado (registro y pruebas): segundos de síntesis y bytes en memoria.
    public private(set) var ultimaMedicion: (segundos: Double, bytes: Int)?
    /// Búferes entregados al nodo (pruebas).
    private(set) var buffersProgramados = 0
    /// Frames programados en la última programación: equivalen al tiempo que queda (salvaguarda).
    private(set) var framesProgramados = 0

    private let motor = AVAudioEngine()
    private let nodo = AVAudioPlayerNode()
    private let formato = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: SintesisDormir.tasa,
                                        channels: 1, interleaved: false)!
    private let cola = DispatchQueue(label: "lunacuento.dormir", qos: .userInitiated)
    /// Solo se guarda el bucle que suena (4–5 MB cada uno).
    private var cache: (SonidoDormir, AVAudioPCMBuffer)?
    private var generacion = 0
    private var pulso: Timer?
    private var musicaSonabaAntes = false
    private var comandosListos = false
    private let registro = Logger(subsystem: "com.lunacuento.app", category: "dormir")

    private init() {
        motor.attach(nodo)
        motor.connect(nodo, to: motor.mainMixerNode, format: formato)
        nodo.volume = 0
        let centro = NotificationCenter.default
        // Llamada, alarma, Siri: se pausa y NO se reanuda solo (el niño puede estar ya dormido).
        centro.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] aviso in
            guard let self,
                  let n = aviso.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  AVAudioSession.InterruptionType(rawValue: n) == .began else { return }
            self.pausar()
        }
        // Se desconectan los auriculares: pausa (no pasar de golpe al altavoz).
        centro.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] aviso in
            guard let self,
                  let n = aviso.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
                  AVAudioSession.RouteChangeReason(rawValue: n) == .oldDeviceUnavailable else { return }
            self.pausar()
        }
        centro.addObserver(forName: .AVAudioEngineConfigurationChange, object: motor, queue: .main) { [weak self] _ in
            guard let self, self.sonando, !self.motor.isRunning else { return }
            self.arrancarMotor()
            self.programarBucleActual()
        }
    }

    // MARK: API

    /// Segundos que faltan (para la vista).
    public var restante: TimeInterval { temporizador.restante(ahora: reloj()) }

    /// Empieza `sonido` con un temporizador nuevo de `minutos`.
    public func reproducir(_ sonido: SonidoDormir, minutos: Int) {
        temporizador.reiniciar(minutos: minutos)
        terminado = false
        cambiarSonido(sonido)
        reanudar()
    }

    /// Cambia el sonido sin tocar el temporizador.
    public func cambiarSonido(_ nuevo: SonidoDormir) {
        guard nuevo != sonido else { return }
        sonido = nuevo
        generacion += 1
        if sonando { programarBucleActual() }
        actualizarPantallaBloqueada()
    }

    /// Cambia la duración: el temporizador vuelve a empezar con los minutos nuevos.
    public func cambiarMinutos(_ minutos: Int) {
        let seguia = sonando
        temporizador.reiniciar(minutos: minutos)
        terminado = false
        if seguia {
            temporizador.reanudar(ahora: reloj())
            programarBucleActual() // el fin programado en el audio cambia con la duración
        }
        actualizarPantallaBloqueada()
    }

    public func reanudar() {
        guard sonido != nil else { return }
        if terminado { temporizador.reiniciar(minutos: temporizador.minutos); terminado = false }
        if !sonando, MusicaFondo.estado.corriendo, !MusicaFondo.estado.pausada {
            musicaSonabaAntes = true
            MusicaFondo.detener()
        }
        temporizador.reanudar(ahora: reloj())
        sonando = true
        prepararControles()
        arrancarMotor()
        programarBucleActual() // desde el tiempo que queda (el fin queda programado en el audio)
        empezarPulso()
        actualizarPantallaBloqueada()
    }

    public func pausar() {
        guard sonando else { return }
        temporizador.pausar(ahora: reloj())
        sonando = false
        nodo.pause()
        pulso?.invalidate()
        actualizarPantallaBloqueada()
    }

    public func alternar() { sonando ? pausar() : reanudar() }

    /// Corta todo y devuelve la música de fondo si sonaba antes.
    public func detener() {
        pulso?.invalidate()
        generacion += 1
        nodo.stop()
        motor.pause()
        sonando = false
        sonido = nil
        cache = nil
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        devolverMusica()
    }

    // MARK: Interno

    private func arrancarMotor() {
        do {
            try PreparacionSesionPublica.preparar() // `.playback`: sigue con la pantalla bloqueada
            if !motor.isRunning {
                motor.prepare()
                try motor.start()
            }
        } catch {
            registro.error("No arrancó el motor de dormir: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Sintetiza el bucle (fuera del hilo principal) y lo deja repitiéndose en el nodo.
    private func programarBucleActual() {
        guard let s = sonido else { return }
        let gen = generacion
        if let (c, b) = cache, c == s {
            sonarBucle(b)
            return
        }
        let formato = formato
        cola.async { [weak self] in
            let inicio = ProcessInfo.processInfo.systemUptime
            let muestras = SintesisDormir.bucle(s)
            guard let b = AVAudioPCMBuffer(pcmFormat: formato, frameCapacity: AVAudioFrameCount(muestras.count)),
                  let canal = b.floatChannelData?[0] else { return }
            b.frameLength = AVAudioFrameCount(muestras.count)
            muestras.withUnsafeBufferPointer { canal.update(from: $0.baseAddress!, count: muestras.count) }
            let segundos = ProcessInfo.processInfo.systemUptime - inicio
            DispatchQueue.main.async {
                guard let self, gen == self.generacion, self.sonido == s else { return }
                self.cache = (s, b)
                self.ultimaMedicion = (segundos, muestras.count * MemoryLayout<Float>.size)
                self.registro.info("Bucle \(s.rawValue, privacy: .public): \(segundos, format: .fixed(precision: 2)) s de síntesis, \(muestras.count * 4 / 1024) KB")
                self.sonarBucle(b)
            }
        }
    }

    /// Programa el bucle tantas vueltas como quepan en el tiempo que queda y, al final, un trozo con lo
    /// que sobra. Sin `.loops`: el audio termina solo a la hora de fin aunque el pulso no despierte, y al
    /// acabar el último trozo se llama a `finalizar` (salvaguarda del temporizador).
    private func sonarBucle(_ b: AVAudioPCMBuffer) {
        guard sonando, motor.isRunning else { return }
        // Generación nueva ANTES de `stop()`: `stop()` dispara los avisos de fin de los buffers viejos, y con
        // la misma generación llamarían a `finalizar()` (al reanudar o cambiar minutos se apagaba el sonido).
        generacion += 1
        let gen = generacion
        nodo.stop()
        nodo.volume = 0 // el pulso lo sube con el fundido de entrada
        let largo = Int(b.frameLength)
        let plan = PlanBuffers.frames(restante: temporizador.restante(ahora: reloj()), tasa: SintesisDormir.tasa, largoBucle: largo)
        let alAcabar: AVAudioPlayerNodeCompletionHandler = { [weak self] _ in
            DispatchQueue.main.async {
                guard let self, gen == self.generacion, self.sonando else { return }
                self.finalizar()
            }
        }
        var ultimo: AVAudioPCMBuffer?
        if plan.resto > 0, let trozo = AVAudioPCMBuffer(pcmFormat: b.format, frameCapacity: AVAudioFrameCount(plan.resto)),
           let origen = b.floatChannelData?[0], let destino = trozo.floatChannelData?[0] {
            trozo.frameLength = AVAudioFrameCount(plan.resto)
            destino.update(from: origen, count: plan.resto)
            ultimo = trozo
        }
        for i in 0 ..< plan.completos {
            let esElUltimo = ultimo == nil && i == plan.completos - 1
            nodo.scheduleBuffer(b, at: nil, options: [], completionCallbackType: .dataPlayedBack,
                                completionHandler: esElUltimo ? alAcabar : nil)
        }
        if let ultimo {
            nodo.scheduleBuffer(ultimo, at: nil, options: [], completionCallbackType: .dataPlayedBack, completionHandler: alAcabar)
        }
        framesProgramados = plan.completos * largo + plan.resto
        nodo.play()
        buffersProgramados += 1
    }

    /// Cada 0,25 s: volumen según el reloj (fundidos) y fin del temporizador.
    private func empezarPulso() {
        pulso?.invalidate()
        let t = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in self?.alPulso() }
        RunLoop.main.add(t, forMode: .common)
        pulso = t
        alPulso()
    }

    private func alPulso() {
        let ahora = reloj()
        if temporizador.terminado(ahora: ahora) {
            finalizar()
            return
        }
        nodo.volume = temporizador.volumen(ahora: ahora)
    }

    private func finalizar() {
        pulso?.invalidate()
        temporizador.pausar(ahora: reloj())
        generacion += 1
        nodo.volume = 0
        nodo.stop()
        motor.pause()
        sonando = false
        terminado = true
        actualizarPantallaBloqueada()
        devolverMusica()
    }

    private func devolverMusica() {
        guard musicaSonabaAntes else { return }
        musicaSonabaAntes = false
        MusicaFondo.sincronizar()
    }

    // MARK: Pantalla bloqueada

    private func prepararControles() {
        guard !comandosListos else { return }
        comandosListos = true
        let c = MPRemoteCommandCenter.shared()
        c.playCommand.addTarget { [weak self] _ in self?.reanudar(); return .success }
        c.pauseCommand.addTarget { [weak self] _ in self?.pausar(); return .success }
        c.togglePlayPauseCommand.addTarget { [weak self] _ in self?.alternar(); return .success }
        for comando in [c.nextTrackCommand, c.previousTrackCommand, c.skipForwardCommand, c.skipBackwardCommand] {
            comando.isEnabled = false
        }
    }

    private func actualizarPantallaBloqueada() {
        guard let s = sonido else { return }
        let ahora = reloj()
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: L("dormir.sonido.\(s.rawValue)"),
            MPMediaItemPropertyArtist: "Lunacuento",
            MPMediaItemPropertyAlbumTitle: L("dormir.titulo"),
            MPMediaItemPropertyPlaybackDuration: temporizador.duracion,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: temporizador.transcurrido(ahora: ahora),
            MPNowPlayingInfoPropertyPlaybackRate: sonando ? 1.0 : 0.0,
        ]
    }

    #if DEBUG
    /// Solo pruebas: vuelve al estado inicial.
    func reiniciarParaPruebas() {
        detener()
        terminado = false
        temporizador = TemporizadorSuenio(minutos: 20)
        buffersProgramados = 0
        framesProgramados = 0
        ultimaMedicion = nil
        pulsoDesactivado = false
        musicaSonabaAntes = false
        reloj = { ProcessInfo.processInfo.systemUptime }
    }

    var motorCorriendo: Bool { motor.isRunning }
    /// Simula que el pulso de la app no despierta (pantalla bloqueada): solo queda la salvaguarda del audio.
    var pulsoDesactivado = false {
        didSet { if pulsoDesactivado { pulso?.invalidate() } }
    }
    /// Empieza con un temporizador de pocos segundos.
    func reproducirPrueba(_ s: SonidoDormir, segundos: TimeInterval) {
        temporizador.reiniciar(minutos: 10)
        temporizador.segundosForzados = segundos
        terminado = false
        cambiarSonido(s)
        reanudar()
        if pulsoDesactivado { pulso?.invalidate() }
    }
    var volumenNodo: Float { nodo.volume }
    #endif
}
