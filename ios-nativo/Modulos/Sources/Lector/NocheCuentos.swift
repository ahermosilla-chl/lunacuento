import Contenido
import Foundation
import MediaPlayer

/// El cuento que se ofrece al terminar otro ("Siguiente cuento"): el siguiente abierto en el orden del
/// estante; tras el último vuelve al primero. Pura, para probarla sin audio. Nunca empieza solo.
public enum ColaNoche {
    /// El cuento que sigue a `id`. Si `id` no está en la lista, empieza por el primero.
    public static func siguiente(despues id: String, en lista: [Cuento]) -> Cuento? {
        guard !lista.isEmpty else { return nil }
        guard let i = lista.firstIndex(where: { $0.id == id }) else { return lista[0] }
        return lista[(i + 1) % lista.count]
    }
}

/// Título en "Ahora suena" (pantalla bloqueada / Centro de control) y botones de pausa y siguiente.
final class ReproduccionRemota {
    static let compartida = ReproduccionRemota()
    private var objetivos: [Any] = []

    func activar(titulo: String, alternar: @escaping () -> Void, siguiente: (() -> Void)? = nil) {
        desactivar()
        let centro = MPRemoteCommandCenter.shared()
        centro.playCommand.isEnabled = true
        centro.pauseCommand.isEnabled = true
        centro.togglePlayPauseCommand.isEnabled = true
        centro.nextTrackCommand.isEnabled = siguiente != nil
        objetivos = [
            centro.playCommand.addTarget { _ in alternar(); return .success },
            centro.pauseCommand.addTarget { _ in alternar(); return .success },
            centro.togglePlayPauseCommand.addTarget { _ in alternar(); return .success },
            centro.nextTrackCommand.addTarget { _ in siguiente?(); return siguiente == nil ? .commandFailed : .success },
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
