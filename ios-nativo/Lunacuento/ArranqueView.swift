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
            // Enfoque a la izquierda (valor por defecto): en iPhone vertical se ven completos el niño y el zorro.
            CieloNocturno()
            GeometryReader { geo in
                let escala = Self.escalaLogo(alto: geo.size.height)
                logo
                    .scaleEffect(escala)
                    .position(x: geo.size.width / 2,
                              y: Self.centroLogoY(alto: geo.size.height, margenSuperior: geo.safeAreaInsets.top, escala: escala))
            }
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

    /// Luna + "Lunacuento". Mide ~235 pt de alto sin escalar.
    private var logo: some View {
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
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .scaleEffect(reducir ? 1 : (aparecer ? 1 : 0.7))
        .opacity(reducir || aparecer ? 1 : 0)
        .overlay { RafagaEstrellas(disparo: chispas).frame(width: 420, height: 420) }
    }

    static let altoLogo: CGFloat = 235

    /// En pantallas bajas (iPhone chico, iPad horizontal no) el logo se achica un poco para caber en el cielo.
    static func escalaLogo(alto: CGFloat) -> CGFloat { min(1, max(0.75, alto / 820)) }

    /// Centro vertical del logo en el tercio superior (≈22 % del alto): el niño y el zorro empiezan en ~40 %
    /// de la ilustración, así que el título no los tapa. Nunca sube bajo la barra de estado.
    static func centroLogoY(alto: CGFloat, margenSuperior: CGFloat, escala: CGFloat) -> CGFloat {
        let medio = altoLogo * escala / 2
        return max(alto * 0.22, margenSuperior + medio + 8)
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
