import SwiftUI
import Diseno

@main
struct LunacuentoApp: App {
    init() {
        Fuentes.registrar()
        #if DEBUG
        // Solo para CI: retrasa el primer cuadro para poder capturar la pantalla de arranque del sistema.
        if let segundos = UserDefaults.standard.object(forKey: "retrasoArranque") as? Double {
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
