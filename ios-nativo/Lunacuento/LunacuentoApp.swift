import SwiftUI
import Contenido
import Diseno
import Dormir
import Compras

@main
struct LunacuentoApp: App {
    init() {
        Fuentes.registrar()
        PausaDormir.pausar = { MotorDormir.compartido.pausar() } // cuentos y juegos con voz la pausan
        #if DEBUG
        // Solo para CI: retrasa el primer cuadro para poder capturar la pantalla de arranque del sistema.
        let segundos = UserDefaults.standard.double(forKey: "retrasoArranque")
        if segundos > 0 {
            Thread.sleep(forTimeInterval: min(segundos, 15))
        }
        // Solo para CI: simula progreso de lectura ("-progresoDemo id:N") para ver la tarjeta "Sigue leyendo".
        if let demo = UserDefaults.standard.string(forKey: "progresoDemo") {
            let partes = demo.split(separator: ":")
            if partes.count == 2, let pagina = Int(partes[1]) {
                AlmacenProgreso().guardar(cuento: String(partes[0]), pagina: pagina)
            }
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RaizView()
                .task {
                    // Compra única (StoreKit 2): candado → portón → pantalla de compra.
                    EstadoAcceso.pedirCompra = { SolicitudCompra.compartida.pedir() }
                    SolicitudCompra.vista = { AnyView(CompraView()) }
                    Tienda.compartida.iniciar()
                }
        }
    }
}
