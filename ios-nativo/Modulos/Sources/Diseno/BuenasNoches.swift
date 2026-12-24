import SwiftUI

/// Pantalla "Buenas noches": solo el saludo y la luna, sobre el fondo de noche. La comparten el modo dormir
/// del lector y los sonidos para dormir. Tocarla vuelve (VoiceOver lo dice con `pista`).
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
                Image(systemName: "moon.fill")
                    .font(.system(size: compacto ? 84 : 120))
                    .foregroundStyle(Paleta.sun)
                    .accessibilityHidden(true)
                Text(verbatim: texto)
                    .font(.baloo(compacto ? 38 : 54, .negrita, relativoA: .largeTitle))
                    .foregroundStyle(Paleta.moonText)
                    .multilineTextAlignment(.center)
            }
            .padding(24)
        }
        .contentShape(Rectangle())
        .onTapGesture { alTocar() }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(pista)
    }
}
