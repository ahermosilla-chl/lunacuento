import Contenido
import Diseno
import PencilKit
import SwiftUI

/// Recibe los trazos del lienzo (dedo o Apple Pencil) y los pasa a la vista en coordenadas del cuadrado unitario.
final class ReceptorTrazos: NSObject, PKCanvasViewDelegate {
    let lienzo = PKCanvasView()
    var alTrazar: ([CGPoint]) -> Void = { _ in }
    private var ignorar = false

    override init() {
        super.init()
        lienzo.drawingPolicy = .anyInput
        lienzo.backgroundColor = .clear
        lienzo.isOpaque = false
        lienzo.isScrollEnabled = false
        lienzo.tool = PKInkingTool(.marker, color: UIColor(Paleta.violet), width: 26)
        lienzo.delegate = self
    }

    func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
        guard !ignorar, let trazo = canvasView.drawing.strokes.last else { return }
        let lado = max(canvasView.bounds.width, 1)
        let puntos = trazo.path.map { CGPoint(x: $0.location.x / lado, y: $0.location.y / lado) }
        limpiar()
        alTrazar(puntos)
    }

    func limpiar() {
        ignorar = true
        lienzo.drawing = PKDrawing()
        ignorar = false
    }
}

/// Letras: traza la mayúscula siguiendo la guía. Al completarla aparece "L de Luna" con su dibujo y su voz.
public struct LetrasRaizView: View {
    public static let clipInstruccion = "let-instruccion"

    private let progreso: ProgresoLetras
    private let letras: [LetraTrazo]
    @State private var nivel: NivelLetras
    @State private var indice: Int
    @State private var hechos = 0
    @State private var completa = false
    @State private var error = 0
    @State private var aciertos = 0
    @State private var confeti = 0
    @State private var eligiendo = false
    @State private var receptor = ReceptorTrazos()
    @ObservedObject private var acceso = EstadoAcceso.compartido
    @Environment(\.horizontalSizeClass) private var clase
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    public init(progreso: ProgresoLetras = ProgresoLetras(), letraInicial: String? = nil) {
        self.progreso = progreso
        let letras = AlfabetoTrazos.letras(.actual)
        self.letras = letras
        // Siempre empieza en fácil (niños de 3 años).
        _nivel = State(initialValue: .facil)
        _indice = State(initialValue: letraInicial.flatMap { l in letras.firstIndex { $0.id == l } } ?? 0)
    }

    private var grande: Bool { clase == .regular }
    private var letra: LetraTrazo { letras[indice] }
    private var palabra: PalabraLetra? { PalabraLetra.de(letra.id, idioma: .actual) }

    public var body: some View {
        GeometryReader { geo in
            let apaisado = geo.size.width > geo.size.height
            let lado = min(apaisado ? geo.size.height - 110 : geo.size.width - 40, apaisado ? geo.size.width * 0.55 : geo.size.height - 260, 640)
            VStack(spacing: grande ? 18 : 12) {
                barra
                Spacer(minLength: 0)
                let disposicion = apaisado ? AnyLayout(HStackLayout(spacing: 28)) : AnyLayout(VStackLayout(spacing: 16))
                disposicion {
                    papel(lado: max(lado, 200))
                    if completa { tarjetaPalabra(compacta: !apaisado) } else { flechas(apaisado: apaisado) }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, grande ? 32 : 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
        }
        .background(FondoDecorado(.juegos))
        .overlay { ConfetiView(disparo: confeti).allowsHitTesting(false) }
        .sensoryFeedback(.success, trigger: aciertos)
        .sensoryFeedback(.error, trigger: error)
        .sheet(isPresented: $eligiendo) { selectorLetras }
        .onAppear {
            receptor.alTrazar = { puntos in trazado(puntos) }
            VozJuegos.lector.leer(clips: [Self.clipInstruccion], idioma: .actual)
        }
        .onDisappear { VozJuegos.lector.detener() }
    }

    // MARK: Barra

    private var barra: some View {
        HStack(spacing: 12) {
            ForEach(NivelLetras.allCases) { n in
                let activo = nivel == n
                Button {
                    Sonidos.tocar(.click)
                    nivel = n
                    progreso.ultimoNivel = n
                    reiniciar()
                } label: {
                    // Grosor de la línea guía: gruesa (fácil), media, fina (difícil).
                    Capsule()
                        .frame(width: 30, height: CGFloat(4 - n.rawValue) * 4 + 2)
                        .foregroundStyle(activo ? Color.white : Paleta.violetInk)
                        .frame(width: 64, height: 56)
                        .background(Capsule().fill(activo ? Paleta.violet : Paleta.violetSoft))
                }
                .buttonStyle(PulsarEscala(sonido: nil))
                .accessibilityLabel(n.titulo)
                .accessibilityAddTraits(activo ? .isSelected : [])
            }
            Spacer(minLength: 0)
            Button {
                Sonidos.tocar(.click)
                eligiendo = true
            } label: {
                Image(systemName: "square.grid.3x3.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Paleta.violetInk)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(Paleta.violetSoft))
            }
            .buttonStyle(PulsarEscala(sonido: nil))
            .accessibilityLabel(T("Elegir letra", "Pick a letter"))
        }
        .frame(maxWidth: 900)
    }

    // MARK: Papel con la guía

    private func papel(lado: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Paleta.surface)
                .shadow(color: Paleta.ink.opacity(0.1), radius: 12, y: 6)
            guia(lado: lado)
            LienzoPencil(lienzo: receptor.lienzo, activo: !completa)
        }
        .frame(width: lado, height: lado)
        .manitoGuia(.trazar(guiaManito), clave: "letras", reinicio: aciertos + error + indice * 100, activa: !completa)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(T("Letra \(letra.id)", "Letter \(letra.id)"))
        .accessibilityValue(completa ? (palabra?.texto ?? "") : T("Trazo \(hechos + 1) de \(letra.trazos.count)", "Stroke \(hechos + 1) of \(letra.trazos.count)"))
        .accessibilityHint(T("Sigue la línea con el dedo", "Follow the line with your finger"))
    }

    /// Recorrido de la manito: el trazo que toca ahora.
    private var guiaManito: [UnitPoint] {
        guard hechos < letra.trazos.count else { return [] }
        return letra.trazos[hechos].controles(paso: 0.15).map { UnitPoint(x: $0.x, y: $0.y) }
    }

    private func camino(_ t: TrazoLetra, _ lado: CGFloat) -> Path {
        Path { p in
            p.addLines(t.puntos.map { CGPoint(x: $0.x * lado, y: $0.y * lado) })
        }
    }

    private func guia(lado: CGFloat) -> some View {
        let grosor = lado * (nivel == .facil ? 0.12 : nivel == .medio ? 0.09 : 0.07)
        return ZStack {
            ForEach(Array(letra.trazos.enumerated()), id: \.offset) { i, t in
                camino(t, lado)
                    .stroke(i < hechos ? Paleta.violet : Paleta.violetSoft,
                            style: StrokeStyle(lineWidth: grosor, lineCap: .round, lineJoin: .round))
            }
            if !completa, hechos < letra.trazos.count {
                let t = letra.trazos[hechos]
                camino(t, lado)
                    .stroke(Paleta.violetInk.opacity(0.55),
                            style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [8, 10]))
                // Punto de inicio (verde) y flecha de dirección.
                Circle().fill(Paleta.mint)
                    .frame(width: grosor * 0.9, height: grosor * 0.9)
                    .position(x: t.inicio.x * lado, y: t.inicio.y * lado)
                if nivel.muestraFlechas {
                    let p0 = t.inicio, p1 = t.controles(paso: 0.08).dropFirst().first ?? t.fin
                    Image(systemName: "arrow.right")
                        .font(.system(size: grosor * 0.5, weight: .heavy))
                        .foregroundStyle(Color.white)
                        .rotationEffect(.radians(atan2(p1.y - p0.y, p1.x - p0.x)))
                        .position(x: p0.x * lado, y: p0.y * lado)
                }
            }
        }
        .frame(width: lado, height: lado)
        .accessibilityHidden(true)
    }

    private func flechas(apaisado: Bool) -> some View {
        let disposicion = apaisado ? AnyLayout(VStackLayout(spacing: 16)) : AnyLayout(HStackLayout(spacing: 24))
        return disposicion {
            botonRedondo("arrow.left", etiqueta: T("Letra anterior", "Previous letter")) { mover(-1) }
            botonRedondo("arrow.counterclockwise", etiqueta: T("Borrar", "Erase")) { reiniciar() }
            botonRedondo("arrow.right", etiqueta: T("Letra siguiente", "Next letter")) { mover(1) }
        }
    }

    private func botonRedondo(_ simbolo: String, etiqueta: String, accion: @escaping () -> Void) -> some View {
        Button {
            Sonidos.tocar(.click)
            accion()
        } label: {
            Image(systemName: simbolo)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Paleta.violetInk)
                .frame(width: 64, height: 64)
                .background(Circle().fill(Paleta.violetSoft))
        }
        .buttonStyle(PulsarEscala(sonido: nil))
        .accessibilityLabel(etiqueta)
    }

    // MARK: "L de Luna"

    private func tarjetaPalabra(compacta: Bool) -> some View {
        VStack(spacing: 12) {
            if let ilus = palabra?.ilustracion, let ui = Ilustraciones.imagen(ilus) {
                Image(uiImage: ui).resizable().scaledToFill()
                    .frame(width: compacta ? 120 : 220, height: compacta ? 120 : 220)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .accessibilityHidden(true)
            }
            Text(verbatim: palabra?.texto ?? letra.id)
                .font(.baloo(compacta ? 30 : 40, .negrita, relativoA: .title))
                .foregroundStyle(Paleta.ink)
            HStack(spacing: 18) {
                botonRedondo("speaker.wave.2.fill", etiqueta: T("Escuchar", "Listen")) { decir() }
                Button {
                    Sonidos.tocar(.whoosh)
                    mover(1)
                } label: {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(Paleta.sunInk)
                        .frame(width: 88, height: 88)
                        .background(Circle().fill(Paleta.sun))
                }
                .buttonStyle(PulsarEscala(sonido: nil))
                .accessibilityLabel(T("Letra siguiente", "Next letter"))
            }
        }
        .transition(reducirMovimiento ? .opacity : .scale.combined(with: .opacity))
    }

    // MARK: Elegir letra

    private var selectorLetras: some View {
        let hechas = progreso.hechas(nivel)
        return ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 12)], spacing: 12) {
                ForEach(Array(letras.enumerated()), id: \.offset) { i, l in
                    let bloqueada = !acceso.abierto(.letras, i)
                    Button {
                        if bloqueada {
                            eligiendo = false // primero se cierra la hoja de letras
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { EstadoAcceso.tocarBloqueado() }
                            return
                        }
                        Sonidos.tocar(.click)
                        indice = i
                        reiniciar()
                        eligiendo = false
                    } label: {
                        Text(verbatim: l.id)
                            .font(.balooFija(36, .negrita))
                            .foregroundStyle(i == indice ? Color.white : Paleta.violetInk)
                            .frame(width: 72, height: 72)
                            .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(i == indice ? Paleta.violet : Paleta.violetSoft))
                            .overlay(alignment: .topTrailing) {
                                if hechas.contains(l.id) {
                                    Image(systemName: "star.fill").font(.system(size: 16)).foregroundStyle(Paleta.sun)
                                        .padding(4)
                                }
                            }
                            .candado(bloqueada, tamano: 26, etiqueta: EstadoAcceso.etiquetaBloqueado)
                    }
                    .buttonStyle(PulsarEscala(sonido: nil))
                    .accessibilityLabel(T("Letra \(l.id)", "Letter \(l.id)"))
                    .accessibilityValue(hechas.contains(l.id) ? T("hecha", "done") : "")
                }
            }
            .padding(24)
        }
        .presentationDetents([.medium, .large])
        .background(Paleta.bg)
    }

    // MARK: Lógica

    private func trazado(_ puntos: [CGPoint]) {
        guard !completa, hechos < letra.trazos.count else { return }
        let r = EvaluadorTrazo.evaluar(puntos, contra: letra.trazos[hechos], nivel: nivel)
        guard r.valido else {
            Sonidos.tocar(.pop)
            error += 1
            return
        }
        Sonidos.tocar(.paint)
        aciertos += 1
        withAnimation(reducirMovimiento ? nil : .easeOut(duration: 0.2)) { hechos += 1 }
        if hechos == letra.trazos.count {
            progreso.marcar(letra.id, nivel: nivel)
            Sonidos.reproducir(.celebrate)
            confeti += 1
            withAnimation(reducirMovimiento ? nil : .spring(response: 0.45, dampingFraction: 0.8)) { completa = true }
            decir()
        }
    }

    private func decir() {
        guard let p = palabra else { return }
        VozJuegos.lector.leer(clips: [p.clip], idioma: .actual)
    }

    /// Las flechas recorren solo las letras abiertas (en gratis, A–E).
    private func mover(_ paso: Int) {
        let total = acceso.completo || acceso.pendiente ? letras.count : min(BloqueAcceso.letras.gratis, letras.count)
        indice = ((min(indice, total - 1) + paso) % total + total) % total
        reiniciar()
    }

    private func reiniciar() {
        receptor.limpiar()
        hechos = 0
        withAnimation(reducirMovimiento ? nil : .easeInOut(duration: 0.2)) { completa = false }
    }
}

/// Ilustración de la tarjeta Letras: "L" grande junto a la portada de la luna.
public struct IlustracionLetras: View {
    public init() {}
    public var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            ZStack {
                Paleta.sunSoft
                HStack(spacing: s * 0.08) {
                    Text(verbatim: "L")
                        .font(.balooFija(s * 0.62, .negrita))
                        .foregroundStyle(Paleta.violetInk)
                    if let ui = Ilustraciones.imagen("portada-lampara-de-la-luna") {
                        Image(uiImage: ui).resizable().scaledToFill()
                            .frame(width: s * 0.5, height: s * 0.62)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }
}
