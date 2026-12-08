import Contenido
import Diseno
import SwiftUI
import UIKit

/// Celebración del Puzzle (~6 s): cielo con rayos girando, el trofeo se arma en 5 partes que vuelan desde los
/// bordes, pulso con estrella girando, confeti y "¡Lo lograste, {nombre}!". Tocar acelera la secuencia.
/// Con "Reducir movimiento": sin vuelos ni confeti; el trofeo aparece con fundido, mismos sonidos y botones.
struct TrofeoView: View {
    let nombre: String
    let otraVez: () -> Void
    let volver: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reducir
    /// Partes ya encajadas (0…5): base, tallo, copa, asas, estrella.
    @State private var partes = 0
    @State private var completo = false
    @State private var pulso = false
    @State private var giro = 0.0
    @State private var confeti = 0
    @State private var chispas = 0
    @State private var textoVisible = false
    @State private var rebotesTexto = 0
    @State private var velocidad = 1.0

    static let totalPartes = 5
    private let golpe = UIImpactFeedbackGenerator(style: .medium)
    private let aviso = UINotificationFeedbackGenerator()

    var body: some View {
        ZStack {
            Paleta.night.opacity(0.8).ignoresSafeArea()
            RayosGirando(reducir: reducir).ignoresSafeArea().opacity(0.55)
            VStack(spacing: 18) {
                Spacer(minLength: 0)
                trofeo
                    .frame(width: 220, height: 260)
                    .scaleEffect(pulso ? 1.12 : 1)
                    .overlay { RafagaEstrellas(disparo: chispas).frame(width: 360, height: 360) }
                if textoVisible {
                    Text(verbatim: L("puzzle.lograsteNombre").replacingOccurrences(of: "{n}", with: nombre))
                        .font(.baloo(36, .negrita, relativoA: .largeTitle))
                        .foregroundStyle(Paleta.moonText)
                        .multilineTextAlignment(.center)
                        .rebotar(disparo: rebotesTexto, fuerza: 0.25)
                        .transition(.scale.combined(with: .opacity))
                    VStack(spacing: 10) {
                        BotonPildora(L("puzzle.otraVez"), accion: otraVez)
                        Button(action: volver) {
                            Text(verbatim: L("puzzle.volver"))
                                .font(.nunito(17, .negrita, relativoA: .body))
                                .foregroundStyle(Paleta.moonText)
                                .frame(minWidth: 120, minHeight: 48)
                        }
                    }
                    .transition(.opacity)
                }
                Spacer(minLength: 0)
            }
            .padding(28)
            ConfetiView(disparo: confeti).ignoresSafeArea()
        }
        .contentShape(Rectangle())
        .onTapGesture { velocidad = 3 } // acelera, no corta
        .task { await secuencia() }
        .onAppear { MusicaFondo.atenuar(0.4) } // 0,3 × 0,4 ≈ 0,12
        .onDisappear { MusicaFondo.atenuar(1) }
        .accessibilityAddTraits(.isModal)
    }

    // MARK: Secuencia

    private func esperar(_ s: Double) async {
        try? await Task.sleep(nanoseconds: UInt64(s / velocidad * 1_000_000_000))
    }

    private func secuencia() async {
        golpe.prepare()
        Sonidos.reproducir(.trofeoArma)
        if reducir {
            withAnimation(.easeInOut(duration: 0.8)) { partes = Self.totalPartes }
            await esperar(0.9)
        } else {
            await esperar(0.35)
            for _ in 0 ..< Self.totalPartes {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) { partes += 1 }
                golpe.impactOccurred()
                chispas += 1
                await esperar(0.4)
            }
        }
        // Última parte: pulso, estrella girando, confeti, fanfarria y vivas.
        completo = true
        Sonidos.reproducir(.trofeoFanfarria)
        Sonidos.reproducir(.trofeoVivas)
        aviso.notificationOccurred(.success)
        if !reducir {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.4)) { pulso = true }
            withAnimation(.linear(duration: 2.4).repeatForever(autoreverses: false)) { giro = 360 }
            confeti += 1
            chispas += 1
        }
        withAnimation(reducir ? .easeInOut(duration: 0.4) : .spring(response: 0.5, dampingFraction: 0.5)) { textoVisible = true }
        await esperar(0.25)
        if !reducir {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) { pulso = false }
            rebotesTexto += 1
            await esperar(1.4)
            confeti += 1 // lluvia continua ~3 s
            await esperar(1.4)
            rebotesTexto += 1
        }
    }

    // MARK: Trofeo dibujado

    /// Cada parte entra desde un borde distinto y encaja con rebote.
    private func parte<V: View>(_ i: Int, desde: CGSize, @ViewBuilder _ vista: () -> V) -> some View {
        let lista = partes > i
        return vista()
            .offset(reducir || lista ? .zero : desde)
            .opacity(lista ? 1 : 0)
            .scaleEffect(reducir || lista ? 1 : 0.6)
    }

    private var trofeo: some View {
        let oro = Paleta.sun
        let sombra = Color(red: 0.85, green: 0.6, blue: 0.1)
        return ZStack {
            // 0: base
            parte(0, desde: CGSize(width: 0, height: 500)) {
                RoundedRectangle(cornerRadius: 8).fill(sombra).frame(width: 130, height: 28)
                    .overlay(RoundedRectangle(cornerRadius: 6).fill(oro).frame(width: 110, height: 12))
            }
            .offset(y: 112)
            // 1: tallo
            parte(1, desde: CGSize(width: -420, height: 0)) {
                VStack(spacing: 0) {
                    Rectangle().fill(oro).frame(width: 22, height: 40)
                    Capsule().fill(sombra).frame(width: 60, height: 14)
                }
            }
            .offset(y: 72)
            // 2: copa
            parte(2, desde: CGSize(width: 0, height: -520)) {
                Copa().fill(oro).frame(width: 140, height: 120)
                    .overlay(Copa().stroke(sombra, lineWidth: 4).frame(width: 140, height: 120))
            }
            .offset(y: -10)
            // 3: asas
            parte(3, desde: CGSize(width: 420, height: 0)) {
                HStack(spacing: 118) {
                    Circle().trim(from: 0.25, to: 0.75).stroke(oro, lineWidth: 10).frame(width: 50, height: 60)
                    Circle().trim(from: 0.25, to: 0.75).stroke(oro, lineWidth: 10).frame(width: 50, height: 60)
                        .rotationEffect(.degrees(180))
                }
            }
            .offset(y: -20)
            // 4: estrella
            parte(4, desde: CGSize(width: 0, height: -600)) {
                EstrellaForma().fill(Color.white).frame(width: 46, height: 46)
                    .shadow(color: oro, radius: completo ? 10 : 0)
                    .rotationEffect(.degrees(giro))
            }
            .offset(y: -10)
        }
        .accessibilityElement()
        .accessibilityLabel(L("puzzle.lograste"))
    }
}

/// Copa del trofeo: borde recto arriba y fondo redondeado.
struct Copa: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.midX, y: r.maxY), control: CGPoint(x: r.maxX, y: r.maxY * 0.9))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.minY), control: CGPoint(x: r.minX, y: r.maxY * 0.9))
        p.closeSubpath()
        return p
    }
}

struct EstrellaForma: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.midY)
        let radio = min(r.width, r.height) / 2
        for k in 0 ..< 10 {
            let rr = k % 2 == 0 ? radio : radio * 0.45
            let a = Double(k) / 10 * 2 * .pi - .pi / 2
            let pt = CGPoint(x: c.x + cos(a) * rr, y: c.y + sin(a) * rr)
            if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

/// Rayos de luz que giran despacio detrás del trofeo (quietos con "Reducir movimiento").
struct RayosGirando: View {
    let reducir: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reducir)) { linea in
            Canvas { c, tam in
                let t = reducir ? 0 : linea.date.timeIntervalSinceReferenceDate
                let centro = CGPoint(x: tam.width / 2, y: tam.height * 0.42)
                let largo = max(tam.width, tam.height)
                let n = 12
                for i in 0 ..< n {
                    let a = Double(i) / Double(n) * 2 * .pi + t * 0.25
                    var p = Path()
                    p.move(to: centro)
                    p.addLine(to: CGPoint(x: centro.x + cos(a - 0.09) * largo, y: centro.y + sin(a - 0.09) * largo))
                    p.addLine(to: CGPoint(x: centro.x + cos(a + 0.09) * largo, y: centro.y + sin(a + 0.09) * largo))
                    p.closeSubpath()
                    c.fill(p, with: .color(Paleta.sun.opacity(0.16)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
