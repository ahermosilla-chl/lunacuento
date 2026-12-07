import SwiftUI
import Contenido
import Diseno

/// Vista previa del cuento en F0: portada, datos y primera página. El lector-libro llega en F1.
struct CuentoVistaPreviaView: View {
    let cuento: Cuento
    let nombre: String

    private let idioma = Idioma.actual

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let portada = Ilustraciones.imagen(cuento.portada) {
                    Image(uiImage: portada)
                        .resizable()
                        .aspectRatio(2.0 / 3.0, contentMode: .fit)
                        .frame(maxHeight: 360)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .shadow(color: Paleta.ink.opacity(0.3), radius: 14, x: 0, y: 10)
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel(L("cuento.portada").replacingOccurrences(of: "{t}", with: cuento.titulo[idioma]))
                }
                Text(verbatim: cuento.titulo[idioma])
                    .font(.baloo(34, .negrita, relativoA: .largeTitle))
                    .foregroundStyle(Paleta.ink)
                Text(verbatim: personalizar(cuento.resumen[idioma], nombre: nombre))
                    .font(.nunito(18, .normal, relativoA: .body))
                    .foregroundStyle(Paleta.muted)
                HStack(spacing: 8) {
                    Insignia(L("cuento.edad").replacingOccurrences(of: "{e}", with: cuento.edad))
                    Insignia(L("cuento.minutos").replacingOccurrences(of: "{m}", with: String(cuento.minutos)))
                    Insignia(cuento.premium ? L("cuento.premium") : L("cuento.gratis"))
                }
                paginaUno
            }
            .padding(24)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(Paleta.bg)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var paginaUno: some View {
        if let pagina = cuento.paginas.first {
            VStack(alignment: .leading, spacing: 0) {
                if let arte = Ilustraciones.imagen(pagina.imagen) {
                    Image(uiImage: arte)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                }
                Text(verbatim: personalizar(pagina.texto[idioma], nombre: nombre))
                    .font(.baloo(22, .medio, relativoA: .title3))
                    .foregroundStyle(Paleta.paperInk)
                    .lineSpacing(6)
                    .padding(22)
            }
            .background(Paleta.paper)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Paleta.edge, lineWidth: 2))
            .shadow(color: Paleta.ink.opacity(0.2), radius: 12, x: 0, y: 8)
        }
    }
}
