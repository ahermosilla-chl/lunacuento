import Contenido
import Foundation
import MediaPlayer

/// Cola de la "Noche de cuentos": orden de la biblioteca, solo cuentos desbloqueados, y al acabar vuelve
/// al primero (bucle infinito). Pura, para probarla sin audio.
public enum ColaNoche {
    /// Pausa entre un cuento y el siguiente.
    public static let pausaEntreCuentos: TimeInterval = 3
    /// Temporizador por defecto al empezar la noche de cuentos.
    public static let temporizadorPorDefecto = OpcionTemporizador.minutos60

    public static func disponibles(_ cuentos: [Cuento], desbloqueado: (Cuento) -> Bool = { !$0.premium }) -> [Cuento] {
        cuentos.filter(desbloqueado)
    }

    /// El cuento que sigue a `id`. Si `id` no está en la lista (p. ej. es premium), empieza por el primero.
    public static func siguiente(despues id: String, en cuentos: [Cuento],
                                 desbloqueado: (Cuento) -> Bool = { !$0.premium }) -> Cuento? {
        let lista = disponibles(cuentos, desbloqueado: desbloqueado)
        guard !lista.isEmpty else { return nil }
        guard let i = lista.firstIndex(where: { $0.id == id }) else { return lista[0] }
        return lista[(i + 1) % lista.count]
    }
}

/// Título en "Ahora suena" (pantalla bloqueada / Centro de control) y botones de pausa y siguiente.
final class ReproduccionRemota {
    static let compartida = ReproduccionRemota()
    private var objetivos: [Any] = []

    func activar(titulo: String, alternar: @escaping () -> Void, siguiente: @escaping () -> Void) {
        desactivar()
        let centro = MPRemoteCommandCenter.shared()
        centro.playCommand.isEnabled = true
        centro.pauseCommand.isEnabled = true
        centro.togglePlayPauseCommand.isEnabled = true
        centro.nextTrackCommand.isEnabled = true
        objetivos = [
            centro.playCommand.addTarget { _ in alternar(); return .success },
            centro.pauseCommand.addTarget { _ in alternar(); return .success },
            centro.togglePlayPauseCommand.addTarget { _ in alternar(); return .success },
            centro.nextTrackCommand.addTarget { _ in siguiente(); return .success },
        ]
        titular(titulo, sonando: true)
    }

    func titular(_ titulo: String, sonando: Bool) {
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: titulo,
            MPMediaItemPropertyArtist: "Lunacuento",
            MPNowPlayingInfoPropertyPlaybackRate: sonando ? 1.0 : 0.0,
        ]
    }

    func desactivar() {
        let centro = MPRemoteCommandCenter.shared()
        for o in objetivos {
            centro.playCommand.removeTarget(o)
            centro.pauseCommand.removeTarget(o)
            centro.togglePlayPauseCommand.removeTarget(o)
            centro.nextTrackCommand.removeTarget(o)
        }
        objetivos = []
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }
}
