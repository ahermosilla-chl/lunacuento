import SwiftUI
import Diseno

@main
struct LunacuentoApp: App {
    init() {
        Fuentes.registrar()
    }

    var body: some Scene {
        WindowGroup {
            RaizView()
        }
    }
}
