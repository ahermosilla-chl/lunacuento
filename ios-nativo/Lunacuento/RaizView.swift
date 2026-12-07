import SwiftUI
import Contenido
import Diseno
import Lector

/// Pantallas que se pueden abrir directo con el argumento `-pantalla` (las capturas de CI lo usan).
enum Pantalla: String {
    case inicio, estante, lector, dormir, final, diseno

    static var inicial: Pantalla {
        UserDefaults.standard.string(forKey: "pantalla").flatMap(Pantalla.init(rawValue:)) ?? .inicio
    }
}

struct RaizView: View {
    @AppStorage("nombre") private var nombreGuardado = ""
    @State private var pestana = 0

    private let catalogo = Biblioteca.catalogo
    private let idioma = Idioma.actual

    private var nombre: String {
        nombreGuardado.isEmpty ? catalogo.nombrePorDefecto[idioma] : nombreGuardado
    }

    var body: some View {
        contenido
            #if DEBUG
            .onAppear(perform: girarSiPiden)
            #endif
    }

    #if DEBUG
    /// Solo para CI: "-orientacion landscape" gira la escena (capturas del iPad horizontal).
    private func girarSiPiden() {
        guard UserDefaults.standard.string(forKey: "orientacion") == "landscape",
              let escena = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
        escena.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeLeft))
    }
    #endif

    @ViewBuilder
    private var contenido: some View {
        switch Pantalla.inicial {
        case .inicio, .estante:
            TabView(selection: $pestana) {
                InicioView(pestana: $pestana, nombre: nombre)
                    .tabItem { Label(L("nav.home"), systemImage: "house.fill") }
                    .tag(0)
                EstanteView(nombre: nombre)
                    .tabItem { Label(L("nav.stories"), systemImage: "books.vertical.fill") }
                    .tag(1)
            }
            .tint(Paleta.violetInk)
            .onAppear { if Pantalla.inicial == .estante { pestana = 1 } }
        case .lector, .dormir, .final:
            lectorDirecto
        case .diseno:
            DisenoView()
        }
    }

    /// Lector abierto directo para capturas: -pagina N, -cuento id.
    private var lectorDirecto: some View {
        let ud = UserDefaults.standard
        let cuento = ud.string(forKey: "cuento").flatMap(Biblioteca.cuento(id:)) ?? catalogo.cuentos[0]
        let pagina = Pantalla.inicial == .final ? cuento.paginas.count : ud.integer(forKey: "pagina")
        return LectorView(
            cuento: cuento, nombre: nombre, paginaInicial: pagina,
            dormirInicial: Pantalla.inicial == .dormir, conApertura: false
        )
    }
}
