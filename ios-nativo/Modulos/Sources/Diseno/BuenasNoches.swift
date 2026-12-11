import SwiftUI

/// Pantalla "Buenas noches, {nombre}" (fondo de noche, luna amarilla). La comparten el modo dormir del
/// lector y los sonidos para dormir: mismo texto y mismo estilo. Tocarla vuelve.
public struct PantallaBuenasNoches: View {
    private let texto: String
    private let pista: String
    private let compacto: Bool
    private let alTocar: () -> Void

    public init(texto: String, pista: String, compacto: Bool, alTocar: @escaping () -> Void) {
        self.texto = texto
        self.pista = pista
        self.compacto = compacto
        self.alTocar = alTocar
    }

    public var body: some View {
        ZStack {
            Paleta.night3.ignoresSafeArea()
            VStack(spacing: 18) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(Paleta.sun)
                    .accessibilityHidden(true)
                Text(verbatim: texto)
                    .font(.baloo(compacto ? 38 : 54, .negrita, relativoA: .largeTitle))
                    .foregroundStyle(Paleta.moonText)
                    .multilineTextAlignment(.center)
                Text(verbatim: pista)
                    .font(.nunito(17, .semi, relativoA: .body))
                    .foregroundStyle(Paleta.moonMuted)
            }
            .padding(24)
        }
        .contentShape(Rectangle())
        .onTapGesture { alTocar() }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}
