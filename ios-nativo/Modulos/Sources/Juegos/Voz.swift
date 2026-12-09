import AVFoundation
import os
import Contenido
import Diseno

/// Lee en voz alta. Regla del dueño: en los juegos la voz es SIEMPRE grabada (ElevenLabs);
/// nunca la voz del sistema, ni como respaldo. Una frase es una lista de clips que suenan en cola.
public protocol LectorEnunciados: AnyObject {
    /// Reproduce los clips en orden. Si falta alguno no suena nada (y queda un log).
    func leer(clips: [String], idioma: Idioma)
    /// Como `leer`, pero si ya hay una frase sonando la deja terminar y suena después.
    func encolar(clips: [String], idioma: Idioma)
    func detener()
    /// Segundos que faltan para que termine todo lo que está sonando o en cola.
    func restante() -> TimeInterval
    /// Duración total de la frase (s), para no cortarla; 0 si falta algún clip.
    func duracion(clips: [String], idioma: Idioma) -> TimeInterval
}

public enum VozJuegos {
    public static var lector: LectorEnunciados = VozGrabada()

    /// Clips de retroalimentación (`docs/juegos/voz-audio.md`).
    public static let clipsAcierto = ["fb-ok-1", "fb-ok-2", "fb-ok-3", "fb-ok-4"]
    public static let clipsReintento = ["fb-reintento-1", "fb-reintento-2"]
}

/// Clips m4a de `Resources/Voz/<es|en>/<id>.m4a`, encadenados con ~60 ms de aire. Respeta `Sonidos.activado`.
public final class VozGrabada: NSObject, LectorEnunciados, AVAudioPlayerDelegate {
    static let aire: TimeInterval = 0.06
    private static let log = Logger(subsystem: "com.lunacuento.app", category: "VozJuegos")

    private var reproductor: AVAudioPlayer?
    private var cola: [URL] = []
    /// Cambia al detener: un clip que termina tarde no encadena el siguiente de una frase vieja.
    private var turno = 0

    public override init() { super.init() }

    /// URL del clip en el paquete, o nil si no existe.
    public static func url(_ clip: String, idioma: Idioma) -> URL? {
        Bundle.module.url(forResource: clip, withExtension: "m4a", subdirectory: "Voz/\(idioma.rawValue)")
    }

    /// Clips que faltan (vacío = la frase se puede decir entera).
    public static func faltantes(_ clips: [String], idioma: Idioma) -> [String] {
        clips.filter { url($0, idioma: idioma) == nil }
    }

    public func leer(clips: [String], idioma: Idioma) {
        detener()
        guard Sonidos.activado, !clips.isEmpty else { return }
        let faltan = Self.faltantes(clips, idioma: idioma)
        guard faltan.isEmpty else {
            Self.log.error("Faltan clips de voz (\(idioma.rawValue, privacy: .public)): \(faltan.joined(separator: ", "), privacy: .public). No se lee nada.")
            return
        }
        try? PreparacionSesionPublica.preparar()
        cola = clips.compactMap { Self.url($0, idioma: idioma) }
        siguiente(turno: turno)
    }

    public func encolar(clips: [String], idioma: Idioma) {
        guard reproductor?.isPlaying == true || !cola.isEmpty else { return leer(clips: clips, idioma: idioma) }
        guard Sonidos.activado, !clips.isEmpty else { return }
        let faltan = Self.faltantes(clips, idioma: idioma)
        guard faltan.isEmpty else {
            Self.log.error("Faltan clips de voz (\(idioma.rawValue, privacy: .public)): \(faltan.joined(separator: ", "), privacy: .public). No se lee nada.")
            return
        }
        cola += clips.compactMap { Self.url($0, idioma: idioma) }
    }

    public func restante() -> TimeInterval {
        var total: TimeInterval = 0
        if let r = reproductor, r.isPlaying { total += max(r.duration - r.currentTime, 0) }
        for u in cola { total += Self.aire + ((try? AVAudioPlayer(contentsOf: u))?.duration ?? 0) }
        return total
    }

    public func detener() {
        turno += 1
        cola = []
        reproductor?.stop()
        reproductor = nil
    }

    public func duracion(clips: [String], idioma: Idioma) -> TimeInterval {
        var total: TimeInterval = 0
        for c in clips {
            guard let u = Self.url(c, idioma: idioma), let p = try? AVAudioPlayer(contentsOf: u) else { return 0 }
            total += p.duration
        }
        return total + Self.aire * Double(max(clips.count - 1, 0))
    }

    private func siguiente(turno t: Int) {
        guard t == turno, !cola.isEmpty else { return }
        let u = cola.removeFirst()
        do {
            let p = try AVAudioPlayer(contentsOf: u)
            p.delegate = self
            reproductor = p
            p.play()
        } catch {
            Self.log.error("No se pudo reproducir \(u.lastPathComponent, privacy: .public): \(error.localizedDescription, privacy: .public)")
            detener()
        }
    }

    public func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let t = turno
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.aire) { [weak self] in self?.siguiente(turno: t) }
    }
}
