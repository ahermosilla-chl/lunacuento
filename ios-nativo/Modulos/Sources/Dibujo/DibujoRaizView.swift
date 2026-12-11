import Contenido
import Diseno
import SwiftUI

enum DestinoDibujo: Hashable {
    case libre
    case lamina(String)
    case galeria
}

/// Entrada del módulo Dibujo: papel libre, láminas para colorear y Mis dibujos.
public struct DibujoRaizView: View {
    private let galeria: GaleriaDibujos
    private let laminas = CatalogoLaminas.todas
    private let demo: DestinoDibujo?

    @State private var ruta: [DestinoDibujo] = []
    @ObservedObject private var acceso = EstadoAcceso.compartido
    @Environment(\.horizontalSizeClass) private var claseAncho

    /// `demo`: "libre", "galeria" o el id de una lámina (para abrir directo en capturas).
    public init(galeria: GaleriaDibujos = .estandar, demo: String? = nil) {
        self.galeria = galeria
        self.demo = demo.map { d -> DestinoDibujo in
            switch d {
            case "libre": return .libre
            case "galeria": return .galeria
            default: return .lamina(d)
            }
        }
    }

    public var body: some View {
        NavigationStack(path: $ruta) {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    cabecera
                    modos
                    Text(verbatim: T("Elige una lámina", "Pick a picture"))
                        .font(.baloo(22, .semi, relativoA: .title2))
                        .foregroundStyle(Paleta.ink)
                        .accessibilityAddTraits(.isHeader)
                    rejilla
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .frame(maxWidth: 900)
                .frame(maxWidth: .infinity)
            }
            .background(FondoDecorado(.dibujo))
            .navigationDestination(for: DestinoDibujo.self) { destino in
                switch destino {
                case .libre:
                    TallerDibujoView(lamina: nil, galeria: galeria)
                case .lamina(let id):
                    TallerDibujoView(lamina: laminas.first { $0.id == id }, galeria: galeria)
                case .galeria:
                    GaleriaDibujosView(galeria: galeria)
                }
            }
            .onAppear { if let demo, ruta.isEmpty { ruta = [demo] } }
        }
    }

    private var cabecera: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: T("¡A dibujar!", "Let's draw!"))
                .font(.baloo(34, .negrita, relativoA: .largeTitle))
                .foregroundStyle(Paleta.ink)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: T("Pinta con el dedo o el lápiz", "Paint with your finger or pencil"))
                .font(.nunito(16, .semi, relativoA: .body))
                .foregroundStyle(Paleta.muted)
        }
    }

    private var modos: some View {
        HStack(spacing: 14) {
            tarjetaModo(T("Papel libre", "Free paper"), icono: "scribble.variable", fondo: Paleta.mintSoft) {
                ruta.append(.libre)
            }
            tarjetaModo(T("Mis dibujos", "My drawings"), icono: "photo.on.rectangle.angled", fondo: Paleta.sunSoft) {
                ruta.append(.galeria)
            }
        }
    }

    private func tarjetaModo(_ titulo: String, icono: String, fondo: Color, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            VStack(spacing: 10) {
                Image(systemName: icono)
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(Paleta.violetInk)
                    .accessibilityHidden(true)
                Text(verbatim: titulo)
                    .font(.baloo(20, .semi, relativoA: .headline))
                    .foregroundStyle(Paleta.ink)
            }
            .frame(maxWidth: .infinity, minHeight: 120)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(fondo))
            .shadow(color: Paleta.ink.opacity(0.08), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(PulsarEscala())
    }

    private var rejilla: some View {
        let columnas = [GridItem(.adaptive(minimum: claseAncho == .regular ? 200 : 150), spacing: 14)]
        return LazyVGrid(columns: columnas, spacing: 14) {
            ForEach(Array(laminas.enumerated()), id: \.element.id) { i, lamina in
                let bloqueada = !acceso.abierto(.laminas, i)
                Button {
                    if bloqueada { EstadoAcceso.tocarBloqueado(); return }
                    ruta.append(.lamina(lamina.id))
                } label: {
                    VStack(spacing: 6) {
                        MiniaturaLamina(lamina: lamina)
                            .candado(bloqueada, etiqueta: EstadoAcceso.etiquetaBloqueado)
                        Text(verbatim: lamina.titulo)
                            .font(.nunito(16, .negrita))
                            .foregroundStyle(Paleta.ink)
                    }
                }
                .buttonStyle(PulsarEscala())
                .accessibilityLabel(lamina.titulo)
            }
        }
    }
}

/// Miniatura de una lámina sobre papel blanco (también de noche).
struct MiniaturaLamina: View {
    let lamina: Lamina
    @State private var imagen: UIImage?

    var body: some View {
        ZStack {
            Color.white
            if let imagen {
                Image(uiImage: imagen).resizable().scaledToFit().padding(6)
            }
        }
        .aspectRatio(3 / 2, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Paleta.line, lineWidth: 1))
        .shadow(color: Paleta.ink.opacity(0.10), radius: 8, x: 0, y: 4)
        .task(id: lamina.id) {
            let l = lamina
            imagen = await Task.detached(priority: .utility) { () -> UIImage? in
                guard let ui = CatalogoLaminas.imagen(l) else { return nil }
                return ui.preparingThumbnail(of: CGSize(width: 420, height: 280))
            }.value
        }
    }
}
