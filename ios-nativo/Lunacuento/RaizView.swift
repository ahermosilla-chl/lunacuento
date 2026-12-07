import SwiftUI

/// Pantallas que se pueden abrir directo con el argumento `-pantalla` (las capturas de CI lo usan).
enum Pantalla: String {
    case inicio, diseno, cuento

    static var inicial: Pantalla {
        UserDefaults.standard.string(forKey: "pantalla").flatMap(Pantalla.init(rawValue:)) ?? .inicio
    }
}

struct RaizView: View {
    var body: some View {
        switch Pantalla.inicial {
        case .inicio: InicioView()
        case .diseno: DisenoView()
        case .cuento: InicioView(abrirPrimerCuento: true)
        }
    }
}
