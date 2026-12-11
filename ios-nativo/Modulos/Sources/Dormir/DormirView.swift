import Contenido
import Diseno
import SwiftUI

extension SonidoDormir {
    /// Nombre visible (ES/EN, `Localizable.xcstrings`).
    public var nombre: String { L("dormir.sonido.\(rawValue)") }

    /// Ícono (SF Symbols; sin emojis).
    var simbolo: String {
        switch self {
        case .lluvia: return "cloud.rain.fill"
        case .grillos: return "leaf.fill"
        case .mar: return "water.waves"
        case .ruidoBlanco: return "wind"
        case .cajaMusica: return "music.note"
        }
    }
}

/// "Hora de dormir": cielo nocturno con luna, 5 sonidos grandes, temporizador de 10/20/30 min y un botón
/// grande de pausa. Al terminar, la luna se apaga y queda "Buenas noches, {nombre}" (igual que el lector).
/// Cerrar la pantalla no corta el sonido: sigue con la pantalla bloqueada hasta que termine el tiempo.
public struct DormirView: View {
    private let nombre: String
    private let alCerrar: () -> Void

    @ObservedObject private var motor = MotorDormir.compartido
    @ObservedObject private var acceso = EstadoAcceso.compartido
    @State private var elegido: SonidoDormir = .lluvia
    @State private var minutos = 20
    @Environment(\.horizontalSizeClass) private var claseAncho
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    public init(nombre: String, alCerrar: @escaping () -> Void) {
        self.nombre = nombre
        self.alCerrar = alCerrar
    }

    private var regular: Bool { claseAncho == .regular }

    public var body: some View {
        ZStack {
            Paleta.night3.ignoresSafeArea()
            CieloNocturno(enfoqueX: 0.5).ignoresSafeArea()
            if motor.terminado {
                PantallaBuenasNoches(texto: L("reader.goodnight") + ", " + nombre, pista: L("reader.tapBack"),
                                     compacto: !regular) {
                    motor.detener()
                    alCerrar()
                }
                .transition(.opacity)
            } else {
                contenido
            }
        }
        .animation(reducirMovimiento ? nil : .easeInOut(duration: 1.2), value: motor.terminado)
        .atenderCompra(ingles: Idioma.actual == .en) // el candado de un sonido abre el portón aquí encima
        .onAppear {
            if let s = motor.sonido { elegido = s }
            minutos = motor.temporizador.minutos
        }
    }

    private var contenido: some View {
        ScrollView {
            VStack(spacing: regular ? 28 : 20) {
                barraSuperior
                TimelineView(.periodic(from: .now, by: 1)) { _ in
                    VStack(spacing: 12) {
                        luna
                        textoTiempo
                    }
                }
                Text(verbatim: L("dormir.elige"))
                    .font(.nunito(regular ? 20 : 17, .extra, relativoA: .headline))
                    .foregroundStyle(Paleta.moonMuted)
                rejillaSonidos
                chipsMinutos
                botonPrincipal
            }
            .padding(.horizontal, regular ? 40 : 20)
            .padding(.bottom, 32)
            .frame(maxWidth: 820)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private var barraSuperior: some View {
        HStack {
            Button {
                Sonidos.tocar(.click)
                alCerrar()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Paleta.moonText)
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(Paleta.night2))
            }
            .buttonStyle(PulsarEscala(sonido: nil))
            .accessibilityLabel(L("reader.close"))
            Spacer()
            Text(verbatim: L("dormir.titulo"))
                .font(.baloo(regular ? 40 : 30, .negrita, relativoA: .largeTitle))
                .foregroundStyle(Paleta.moonText)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Color.clear.frame(width: 48, height: 48)
        }
        .padding(.top, 8)
    }

    /// Luna: encendida mientras suena; en el último minuto se apaga con el volumen; en pausa, tenue.
    private var luna: some View {
        let brillo: Double = {
            guard motor.sonido != nil else { return 0.85 }
            guard motor.sonando else { return 0.45 }
            let resto = motor.restante
            return resto < TemporizadorSuenio.fundidoSalida ? max(0.2, resto / TemporizadorSuenio.fundidoSalida) : 1
        }()
        let lado: CGFloat = regular ? 150 : 112
        return ZStack {
            Circle()
                .fill(Paleta.sun.opacity(0.18 * brillo))
                .frame(width: lado * 1.5, height: lado * 1.5)
            Circle()
                .fill(Paleta.sun)
                .frame(width: lado, height: lado)
                .opacity(brillo)
            Circle()
                .strokeBorder(Paleta.sun, lineWidth: 3)
                .frame(width: lado, height: lado)
        }
        .animation(reducirMovimiento ? nil : .easeInOut(duration: 0.8), value: brillo)
        .accessibilityHidden(true)
    }

    private var textoTiempo: some View {
        let t = motor.sonido == nil ? TimeInterval(minutos * 60) : motor.restante
        let s = Int(t.rounded(.up))
        let reloj = String(format: "%d:%02d", s / 60, s % 60)
        return Text(verbatim: motor.sonido == nil
                    ? L("dormir.apagarEn").replacingOccurrences(of: "{m}", with: "\(minutos)")
                    : L("dormir.quedan").replacingOccurrences(of: "{t}", with: reloj))
            .font(.nunito(regular ? 22 : 18, .extra, relativoA: .title3))
            .monospacedDigit()
            .foregroundStyle(Paleta.moonText)
    }

    private var rejillaSonidos: some View {
        let columnas = [GridItem(.adaptive(minimum: regular ? 140 : 100), spacing: 12)]
        return LazyVGrid(columns: columnas, spacing: 12) {
            ForEach(SonidoDormir.allCases) { s in tarjeta(s) }
        }
    }

    private func tarjeta(_ s: SonidoDormir) -> some View {
        let activo = elegido == s
        let sonandoEste = motor.sonido == s && motor.sonando
        let bloqueado = !acceso.abierto(.sonidosDormir, SonidoDormir.allCases.firstIndex(of: s) ?? 0)
        return Button {
            if bloqueado { EstadoAcceso.tocarBloqueado(); return }
            Sonidos.tocar(.click)
            elegido = s
            if motor.sonido == nil {
                motor.reproducir(s, minutos: minutos)
            } else {
                motor.cambiarSonido(s)
                if !motor.sonando { motor.reanudar() }
            }
        } label: {
            VStack(spacing: 10) {
                Image(systemName: s.simbolo)
                    .font(.system(size: regular ? 38 : 30, weight: .semibold))
                    .foregroundStyle(activo ? Paleta.sun : Paleta.moonText)
                    .symbolEffect(.pulse, options: .repeating, isActive: sonandoEste && !reducirMovimiento)
                Text(verbatim: s.nombre)
                    .font(.nunito(regular ? 18 : 15, .extra, relativoA: .callout))
                    .foregroundStyle(Paleta.moonText)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: regular ? 130 : 104)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(activo ? Paleta.night : Paleta.night2))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(activo ? Paleta.sun : Color.clear, lineWidth: 3))
            .candado(bloqueado, etiqueta: EstadoAcceso.etiquetaBloqueado)
        }
        .buttonStyle(PulsarEscala(sonido: nil))
        .accessibilityLabel(s.nombre)
        .accessibilityValue(sonandoEste ? L("dormir.sonando") : "")
        .accessibilityAddTraits(activo ? .isSelected : [])
    }

    private var chipsMinutos: some View {
        HStack(spacing: 10) {
            ForEach(TemporizadorSuenio.opciones, id: \.self) { m in
                let activo = minutos == m
                Button {
                    Sonidos.tocar(.click)
                    minutos = m
                    if motor.sonido != nil { motor.cambiarMinutos(m) }
                } label: {
                    Text(verbatim: "\(m) min")
                        .font(.nunito(17, .extra, relativoA: .callout))
                        .foregroundStyle(activo ? Paleta.sunInk : Paleta.moonText)
                        .padding(.horizontal, 18)
                        .frame(minHeight: 48)
                        .background(Capsule().fill(activo ? Paleta.sun : Paleta.night2))
                }
                .buttonStyle(PulsarEscala(sonido: nil))
                .accessibilityLabel(L("dormir.apagarEn").replacingOccurrences(of: "{m}", with: "\(m)"))
                .accessibilityAddTraits(activo ? .isSelected : [])
            }
        }
    }

    /// Botón grande (≥ 88 pt): reproducir o pausar.
    private var botonPrincipal: some View {
        let sonando = motor.sonando
        return Button {
            Sonidos.tocar(.click)
            if motor.sonido == nil { motor.reproducir(elegido, minutos: minutos) } else { motor.alternar() }
        } label: {
            Image(systemName: sonando ? "pause.fill" : "play.fill")
                .font(.system(size: regular ? 44 : 38, weight: .bold))
                .foregroundStyle(Paleta.sunInk)
                .frame(width: regular ? 112 : 96, height: regular ? 112 : 96)
                .background(Circle().fill(Paleta.sun))
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(PulsarEscala(sonido: nil))
        .accessibilityLabel(sonando ? L("reader.pause") : L("dormir.reproducir"))
        .accessibilityValue(motor.sonido.map { "\($0.nombre), " + L("dormir.quedan").replacingOccurrences(of: "{t}", with: "\(Int(motor.restante / 60) + 1) min") } ?? "")
    }
}
