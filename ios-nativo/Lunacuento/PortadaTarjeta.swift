import SwiftUI
import Contenido
import Diseno

/// Portada de un cuento con su título y edad. Los libros "Pronto" llevan cinta.
struct PortadaTarjeta: View {
    let imagen: String
    let titulo: String
    let edad: String
    let pronto: Bool
    let premium: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                if let portada = Ilustraciones.imagen(imagen) {
                    Image(uiImage: portada)
                        .resizable()
                        .aspectRatio(2.0 / 3.0, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .saturation(pronto ? 0.55 : 1)
                        .shadow(color: Paleta.ink.opacity(0.28), radius: 10, x: 0, y: 8)
                } else {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Paleta.violetSoft)
                        .aspectRatio(2.0 / 3.0, contentMode: .fit)
                }
                if pronto {
                    CintaPronto(L("inicio.pronto")).padding(8)
                } else if premium {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Paleta.sunInk)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(Paleta.sun))
                        .padding(8)
                        .accessibilityLabel(L("cuento.premium"))
                }
            }
            Text(verbatim: titulo)
                .font(.baloo(18, .semi, relativoA: .headline))
                .foregroundStyle(Paleta.ink)
                .multilineTextAlignment(.leading)
                .lineLimit(2)
            Text(verbatim: L("cuento.edad").replacingOccurrences(of: "{e}", with: edad))
                .font(.nunito(14, .semi, relativoA: .footnote))
                .foregroundStyle(Paleta.muted)
        }
        .accessibilityElement(children: .combine)
    }
}
