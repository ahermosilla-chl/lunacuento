import SwiftUI
import Contenido
import Diseno

/// Pantalla de arranque: logo Lunacuento sobre el cielo nocturno (~6 s) con `intro_magia`; luego un destello
/// con chispas y se va. Con "Reducir movimiento": logo fijo ~2 s y cambio directo. Tocar salta tras 2 s.
struct ArranqueView: View {
    let alTerminar: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var aparecer = false
    @State private var destello = false
    @State private var chispas = 0
    @State private var puedeSaltar = false
    @State private var terminado = false

    static let duracion: Double = 6
    static let duracionReducida: Double = 2
    static let saltarTras: Double = 2

    var body: some View {
        ZStack {
            CieloNocturno(enfoqueX: 0.5)
            VStack(spacing: 14) {
                ZStack {
                    Circle().fill(Paleta.sun.opacity(0.18)).frame(width: 150, height: 150)
                    Circle().fill(Paleta.sun).frame(width: 96, height: 96)
                        .shadow(color: Paleta.sun.opacity(0.6), radius: 24)
                }
                Text(verbatim: "Lunacuento")
                    .font(.baloo(52, .negrita, relativoA: .largeTitle))
                    .foregroundStyle(Paleta.moonText)
                    .shadow(color: Paleta.night.opacity(0.6), radius: 8, y: 3)
            }
            .scaleEffect(reducir ? 1 : (aparecer ? 1 : 0.7))
            .opacity(reducir || aparecer ? 1 : 0)
            .overlay { RafagaEstrellas(disparo: chispas).frame(width: 420, height: 420) }
            Color.white.opacity(destello ? 0.85 : 0).allowsHitTesting(false)
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture { if puedeSaltar { terminar() } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Lunacuento"))
        .task {
            Sonidos.reproducir(.introMagia)
            if !reducir {
                withAnimation(.spring(response: 1.2, dampingFraction: 0.6)) { aparecer = true }
            }
            try? await Task.sleep(nanoseconds: UInt64(Self.saltarTras * 1_000_000_000))
            puedeSaltar = true
            let resto = (reducir ? Self.duracionReducida : Self.duracion) - Self.saltarTras
            if resto > 0 { try? await Task.sleep(nanoseconds: UInt64(resto * 1_000_000_000)) }
            terminar()
        }
    }

    private func terminar() {
        guard !terminado else { return }
        terminado = true
        Sonidos.reproducir(.entradaInicio)
        if reducir { alTerminar(); return }
        chispas += 1
        withAnimation(.easeOut(duration: 0.18)) { destello = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { alTerminar() }
    }
}
