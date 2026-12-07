import SwiftUI
import Diseno

@main
struct LunacuentoApp: App {
    init() {
        Fuentes.registrar()
        #if DEBUG
        // Solo para CI: retrasa el primer cuadro para poder capturar la pantalla de arranque del sistema.
        let segundos = UserDefaults.standard.double(forKey: "retrasoArranque")
        if segundos > 0 {
            Thread.sleep(forTimeInterval: min(segundos, 15))
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RaizView()
        }
    }
}
