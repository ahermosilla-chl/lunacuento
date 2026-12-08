import SwiftUI
import Contenido
import Diseno

/// Sacudida suave horizontal (error sin castigo).
struct Sacudida: GeometryEffect {
    var avance: CGFloat
    var animatableData: CGFloat {
        get { avance }
        set { avance = newValue }
    }
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 7 * sin(avance * .pi * 4), y: 0))
    }
}

/// Vista genérica de una sesión de preguntas: escena arriba, enunciado grande y 3–4 opciones grandes.
/// Acierto: destello, estrellas y sonido, y avanza. Error: sacudida, la opción se apaga y se reintenta;
/// tras 2 errores se resalta la correcta. Al final: 1–3 estrellas, "Otra vez" y "Volver".
public struct SesionPreguntasView<Escena: Equatable, DibujoEscena: View>: View {
    let juego: String
    let nivel: Int
    let nuevaSesion: () -> Sesion<Escena>
    let escena: (Escena) -> DibujoEscena
    let alVolver: () -> Void
    let registro: RegistroEstrellas

    @Environment(\.accessibilityReduceMotion) private var reducir
    @Environment(\.horizontalSizeClass) private var clase
    @State private var sesion: Sesion<Escena>
    @State private var ronda = 0
    @State private var destello: Int?
    @State private var sacudidas: [Int: CGFloat] = [:]
    @State private var rafaga = 0
    @State private var avanzando = false
    @State private var estrellasVisibles = 0

    public init(juego: String, nivel: Int, registro: RegistroEstrellas = RegistroEstrellas(),
                nuevaSesion: @escaping () -> Sesion<Escena>,
                @ViewBuilder escena: @escaping (Escena) -> DibujoEscena,
                alVolver: @escaping () -> Void) {
        self.juego = juego
        self.nivel = nivel
        self.registro = registro
        self.nuevaSesion = nuevaSesion
        self.escena = escena
        self.alVolver = alVolver
        _sesion = State(initialValue: nuevaSesion())
    }

    private var grande: Bool { clase == .regular }

    public var body: some View {
        ZStack {
            Paleta.bg.ignoresSafeArea()
            VStack(spacing: grande ? 24 : 16) {
                barra
                if let p = sesion.actual {
                    pregunta(p).id("\(ronda)-\(sesion.indice)")
                } else {
                    final
                }
            }
            .padding(.horizontal, grande ? 40 : 18)
            .padding(.bottom, 16)
            .frame(maxWidth: 900)
        }
        .onDisappear { VozJuegos.lector.detener() }
    }

    // MARK: Barra

    private var barra: some View {
        HStack(spacing: 12) {
            Button {
                VozJuegos.lector.detener()
                Sonidos.tocar(.click)
                alVolver()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Paleta.violetInk)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(Paleta.surface))
                    .shadow(color: Paleta.ink.opacity(0.12), radius: 8, y: 4)
            }
            .buttonStyle(PulsarEscala(sonido: nil))
            .accessibilityLabel(T("Volver", "Back"))
            Spacer(minLength: 0)
            // Progreso: un punto por pregunta.
            HStack(spacing: 8) {
                ForEach(0..<sesion.preguntas.count, id: \.self) { i in
                    Circle()
                        .fill(i < sesion.indice ? Paleta.sun : (i == sesion.indice ? Paleta.violet : Paleta.line))
                        .frame(width: 14, height: 14)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(T("Pregunta \(min(sesion.indice + 1, sesion.preguntas.count)) de \(sesion.preguntas.count)",
                                  "Question \(min(sesion.indice + 1, sesion.preguntas.count)) of \(sesion.preguntas.count)"))
            Spacer(minLength: 0)
            Color.clear.frame(width: 56, height: 56)
        }
        .padding(.top, 8)
    }

    // MARK: Pregunta

    private func pregunta(_ p: Pregunta<Escena>) -> some View {
        VStack(spacing: grande ? 24 : 16) {
            escena(p.escena)
                .padding(16)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Paleta.surface))
                .shadow(color: Paleta.ink.opacity(0.08), radius: 12, y: 6)
            HStack(spacing: 12) {
                Text(verbatim: p.enunciado())
                    .font(.baloo(grande ? 40 : 30, .negrita, relativoA: .title))
                    .foregroundStyle(Paleta.ink)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity)
                Button { leer(p) } label: {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Color.white)
                        .frame(width: 56, height: 56)
                        .background(Circle().fill(Paleta.violet))
                }
                .buttonStyle(PulsarEscala(sonido: nil))
                .accessibilityLabel(T("Escuchar la pregunta", "Hear the question"))
            }
            HStack(spacing: grande ? 18 : 12) {
                ForEach(p.opciones.indices, id: \.self) { i in opcion(p, i) }
            }
        }
        .task {
            // Se lee sola al aparecer (si el sonido está encendido).
            try? await Task.sleep(nanoseconds: 350_000_000)
            leer(p)
        }
    }

    private func opcion(_ p: Pregunta<Escena>, _ i: Int) -> some View {
        let apagada = sesion.apagadas.contains(i)
        let resaltar = sesion.mostrarCorrecta && i == p.correcta
        let acierta = destello == i
        let forma = RoundedRectangle(cornerRadius: 24, style: .continuous)
        return Button { tocar(i) } label: {
            Text(verbatim: p.opciones[i])
                .font(.baloo(grande ? 56 : 42, .negrita, relativoA: .largeTitle))
                .foregroundStyle(acierta ? Paleta.sunInk : Paleta.ink)
                .frame(maxWidth: .infinity, minHeight: grande ? 104 : 80)
                .background(forma.fill(acierta ? Paleta.sun : Paleta.surface))
                .overlay(forma.strokeBorder(resaltar ? Paleta.sun : Paleta.line, lineWidth: resaltar ? 5 : 2))
                .overlay(alignment: .topTrailing) {
                    if acierta {
                        Image(systemName: "star.fill")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(Paleta.sunInk)
                            .padding(8)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .overlay { if acierta { RafagaEstrellas(disparo: rafaga).frame(width: 200, height: 200) } }
                .shadow(color: Paleta.ink.opacity(apagada ? 0 : 0.1), radius: 8, y: 5)
                .opacity(apagada ? 0.3 : 1)
                .scaleEffect(resaltar && !reducir ? 1.04 : 1)
                .animation(reducir ? nil : .easeInOut(duration: 0.25), value: resaltar)
        }
        .buttonStyle(PulsarEscala(sonido: nil))
        .modifier(Sacudida(avance: sacudidas[i, default: 0]))
        .disabled(apagada || avanzando)
        .accessibilityLabel(Text(verbatim: p.opciones[i]))
    }

    private func leer(_ p: Pregunta<Escena>) {
        VozJuegos.lector.leer(p.enunciado(), idAudio: p.idAudio, idioma: .actual)
    }

    private func tocar(_ i: Int) {
        switch sesion.responder(i) {
        case .acierto:
            avanzando = true
            Sonidos.tocar(.magia)
            rafaga += 1
            withAnimation(reducir ? nil : .spring(response: 0.3, dampingFraction: 0.6)) { destello = i }
            DispatchQueue.main.asyncAfter(deadline: .now() + (reducir ? 0.6 : 1.0)) { siguiente() }
        case .error:
            Sonidos.tocar(.click)
            if reducir { return }
            withAnimation(.easeInOut(duration: 0.4)) { sacudidas[i, default: 0] += 1 }
        case .ignorada:
            break
        }
    }

    private func siguiente() {
        VozJuegos.lector.detener()
        destello = nil
        avanzando = false
        sesion.avanzar()
        if sesion.terminada { terminar() }
    }

    // MARK: Final

    private func terminar() {
        registro.guardar(sesion.estrellas, juego: juego, nivel: nivel)
        Sonidos.reproducir(.celebrate)
        estrellasVisibles = 0
        if reducir { estrellasVisibles = sesion.estrellas; return }
        for i in 0..<sesion.estrellas {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3 + Double(i) * 0.35) {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) { estrellasVisibles = i + 1 }
                Sonidos.reproducir(.chispa)
            }
        }
    }

    private var final: some View {
        VStack(spacing: 28) {
            Spacer(minLength: 0)
            HStack(spacing: 18) {
                ForEach(0..<3, id: \.self) { i in
                    let ganada = i < sesion.estrellas
                    let visible = i < estrellasVisibles
                    Image(systemName: ganada && visible ? "star.fill" : "star")
                        .font(.system(size: grande ? 96 : 72, weight: .bold))
                        .foregroundStyle(ganada && visible ? Paleta.sun : Paleta.line)
                        .scaleEffect(ganada && visible ? 1 : 0.85)
                }
            }
            .overlay { RafagaEstrellas(disparo: estrellasVisibles).frame(width: 320, height: 320) }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(T("\(sesion.estrellas) de 3 estrellas", "\(sesion.estrellas) of 3 stars"))
            Text(verbatim: sesion.estrellas == 3 ? T("¡Perfecto!", "Perfect!") : T("¡Muy bien!", "Well done!"))
                .font(.baloo(grande ? 52 : 40, .negrita, relativoA: .largeTitle))
                .foregroundStyle(Paleta.ink)
            HStack(spacing: 16) {
                botonFinal(T("Volver", "Back"), simbolo: "chevron.left", primario: false) {
                    VozJuegos.lector.detener()
                    alVolver()
                }
                botonFinal(T("Otra vez", "Again"), simbolo: "arrow.clockwise", primario: true) {
                    sesion = nuevaSesion()
                    ronda += 1
                    estrellasVisibles = 0
                }
            }
            Spacer(minLength: 0)
        }
    }

    private func botonFinal(_ texto: String, simbolo: String, primario: Bool, accion: @escaping () -> Void) -> some View {
        Button {
            Sonidos.tocar(.click)
            accion()
        } label: {
            Label(texto, systemImage: simbolo)
                .font(.nunito(22, .extra, relativoA: .title3))
                .foregroundStyle(primario ? Color.white : Paleta.violetInk)
                .padding(.horizontal, 28)
                .frame(minHeight: 64)
                .background(Capsule().fill(primario ? Paleta.violet : Paleta.surface))
                .overlay(Capsule().strokeBorder(primario ? Color.clear : Paleta.line, lineWidth: 2))
                .shadow(color: primario ? Paleta.violetInk : Paleta.line, radius: 0, y: 4)
        }
        .buttonStyle(PulsarEscala(sonido: nil))
    }
}
