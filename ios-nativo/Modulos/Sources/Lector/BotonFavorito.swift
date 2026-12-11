import Contenido
import Diseno
import SwiftUI

/// Corazón del lector: agrega o quita el cuento de favoritos (Mi biblioteca).
struct BotonFavorito: View {
    let cuentoId: String
    @State private var favorito = false
    @State private var latido = 0
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    var body: some View {
        Button {
            favorito = AlmacenProgreso().alternarFavorito(cuentoId)
            Sonidos.tocar(favorito ? .chispa : .click)
            if favorito { latido += 1 }
        } label: {
            Image(systemName: favorito ? "heart.fill" : "heart")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(favorito ? Paleta.rose : Paleta.moonText)
                .frame(width: 48, height: 48)
                .background(Circle().fill(Paleta.night2))
                .symbolEffect(.bounce, value: reducirMovimiento ? 0 : latido)
        }
        .buttonStyle(PulsarEscala(sonido: nil))
        .sensoryFeedback(.success, trigger: latido)
        .accessibilityLabel(favorito ? L("reader.favRemove") : L("reader.favAdd"))
        .accessibilityAddTraits(favorito ? .isSelected : [])
        .onAppear { favorito = AlmacenProgreso().esFavorito(cuentoId) }
    }
}
