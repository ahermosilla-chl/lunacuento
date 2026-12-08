import AVFoundation
import QuartzCore

/// Curva pura del sonido de lápiz: velocidad del trazo (puntos/s) → volumen 0…`maximo`.
/// Quieto = silencio; rápido = más fuerte (con curva suave, sin saltos).
public enum CurvaLapiz {
    public static let umbral: Double = 25      // por debajo, el dedo está prácticamente quieto
    public static let saturacion: Double = 1400 // a partir de aquí, volumen máximo
    public static let maximo: Float = 0.6
    /// Rampa al cambiar de volumen mientras se mueve (evita que suene a corte).
    public static let rampa: TimeInterval = 0.08
    /// Desvanecido al levantar el dedo.
    public static let salida: TimeInterval = 0.1
    /// Sin movimiento durante este tiempo, se considera quieto y baja a silencio.
    public static let quietoTras: TimeInterval = 0.08

    public static func volumen(velocidad: Double) -> Float {
        guard velocidad > umbral else { return 0 }
        let t = min(1, (velocidad - umbral) / (saturacion - umbral))
        return maximo * Float(pow(t, 0.6))
    }
}

/// Bucle de lápiz mientras se dibuja (Dibujo). Dos variantes grabadas (`lapiz_trazo_1/2.m4a`, bucles
/// sin costura) que se alternan en cada trazo. Respeta el interruptor de sonido de la app y suena
/// mezclado con la música (misma sesión `.playback`; no la toca si ya está lista).
@MainActor
public final class SonidoLapiz {
    public static let compartido = SonidoLapiz()

    private var reproductores: [AVAudioPlayer] = []
    private var actual: AVAudioPlayer?
    private var siguiente = 0
    private var ultimoMovimiento: CFTimeInterval = 0
    private var vigilancia: Timer?
    private var parada: DispatchWorkItem?
    /// Cuántos trazos han sonado (para pruebas).
    public private(set) var trazos = 0

    private init() {}

    /// Carga las dos variantes (se llama al abrir Dibujo). Sin archivos, no hace nada.
    public func precargar() {
        guard reproductores.isEmpty else { return }
        reproductores = (1...2).compactMap { n in
            guard let url = ArchivosSonido.urlArchivo("lapiz_trazo_\(n)"),
                  let r = try? AVAudioPlayer(contentsOf: url) else { return nil }
            r.numberOfLoops = -1
            r.volume = 0
            r.prepareToPlay()
            return r
        }
    }

    /// El dedo o el Pencil se apoya: empieza la variante siguiente, en silencio hasta que se mueva.
    public func empezar() {
        guard Sonidos.activado else { return }
        precargar()
        guard !reproductores.isEmpty else { return }
        parada?.cancel()
        actual?.stop()
        try? PreparacionSesionPublica.preparar()
        let r = reproductores[siguiente % reproductores.count]
        siguiente += 1
        trazos += 1
        r.volume = 0
        r.currentTime = 0
        r.play()
        actual = r
        ultimoMovimiento = CACurrentMediaTime()
        vigilancia?.invalidate()
        vigilancia = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.vigilar() }
        }
    }

    /// Movimiento con su velocidad (puntos por segundo).
    public func mover(velocidad: Double) {
        guard let r = actual else { return }
        ultimoMovimiento = CACurrentMediaTime()
        r.setVolume(Sonidos.activado ? CurvaLapiz.volumen(velocidad: velocidad) : 0, fadeDuration: CurvaLapiz.rampa)
    }

    /// Se levanta el dedo: desvanecido corto y parada.
    public func terminar() {
        vigilancia?.invalidate()
        vigilancia = nil
        guard let r = actual else { return }
        actual = nil
        r.setVolume(0, fadeDuration: CurvaLapiz.salida)
        let tarea = DispatchWorkItem { r.stop() }
        parada = tarea
        DispatchQueue.main.asyncAfter(deadline: .now() + CurvaLapiz.salida + 0.03, execute: tarea)
    }

    private func vigilar() {
        guard let r = actual, CACurrentMediaTime() - ultimoMovimiento > CurvaLapiz.quietoTras else { return }
        r.setVolume(0, fadeDuration: CurvaLapiz.rampa)
    }
}
