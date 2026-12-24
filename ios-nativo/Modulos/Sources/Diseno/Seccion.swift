import SwiftUI

private struct ClaveCerrarSeccion: EnvironmentKey {
    static let defaultValue: (() -> Void)? = nil
}

public extension EnvironmentValues {
    /// Cómo volver al Inicio desde una sección (Cuentos, Pintar, Jugar). La app ya no tiene barra de
    /// pestañas: cada sección muestra su botón de volver si recibe esta acción.
    var cerrarSeccion: (() -> Void)? {
        get { self[ClaveCerrarSeccion.self] }
        set { self[ClaveCerrarSeccion.self] = newValue }
    }
}

/// Botón redondo de volver (≥52 pt). Sobre fondos claros es violeta suave; sobre noche, blanco.
public struct BotonVolver: View {
    private let etiqueta: String
    private let sobreNoche: Bool
    private let accion: () -> Void

    public init(etiqueta: String, sobreNoche: Bool = false, accion: @escaping () -> Void) {
        self.etiqueta = etiqueta
        self.sobreNoche = sobreNoche
        self.accion = accion
    }

    public var body: some View {
        Button(action: accion) {
            Image(systemName: "chevron.left")
                .font(.system(size: 19, weight: .heavy))
                .foregroundStyle(Paleta.violetInk)
                .frame(width: 52, height: 52)
                .background(Circle().fill(sobreNoche ? Color.white : Paleta.violetSoft))
        }
        .buttonStyle(PulsarEscala())
        .accessibilityLabel(etiqueta)
    }
}

/// Cabecera de una sección: botón de volver (si la sección se abrió desde el Inicio), título y subtítulo.
/// El título se achica antes que cortarse (también en iPad con letra grande).
public struct CabeceraSeccion: View {
    @Environment(\.cerrarSeccion) private var cerrar
    private let titulo: String
    private let subtitulo: String?
    private let volver: String
    private let sobreNoche: Bool

    public init(_ titulo: String, subtitulo: String? = nil, volver: String, sobreNoche: Bool = false) {
        self.titulo = titulo
        self.subtitulo = subtitulo
        self.volver = volver
        self.sobreNoche = sobreNoche
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 14) {
            if let cerrar {
                BotonVolver(etiqueta: volver, sobreNoche: sobreNoche, accion: cerrar)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: titulo)
                    .font(.baloo(34, .negrita, relativoA: .largeTitle))
                    .foregroundStyle(sobreNoche ? Paleta.moonText : Paleta.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if let subtitulo {
                    Text(verbatim: subtitulo)
                        .font(.nunito(16, .semi, relativoA: .body))
                        .foregroundStyle(sobreNoche ? Paleta.moonMuted : Paleta.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }
    }
}
