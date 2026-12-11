import Contenido
import Diseno
import SwiftUI

/// Memorice: parejas de portadas de los cuentos. Siempre empieza en fácil.
/// Los niveles se eligen con tres botones de cartas (2, 3 y 4 filas): no hace falta leer.
public struct MemoriceRaizView: View {
    public static let juego = "memorice"
    /// Clip de la instrucción hablada al entrar (si falta, no se lee nada).
    public static let clipInstruccion = "mem-instruccion"

    private let progreso: ProgresoMemorice
    private let semilla: UInt64?
    @State private var tablero: TableroMemorice
    @State private var confeti = 0
    @ObservedObject private var acceso = EstadoAcceso.compartido
    @State private var aciertos = 0
    @State private var fallos = 0
    @State private var bloqueado = false
    @Environment(\.horizontalSizeClass) private var clase
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    public init(progreso: ProgresoMemorice = ProgresoMemorice(), semilla: UInt64? = nil) {
        self.progreso = progreso
        self.semilla = semilla
        // Siempre empieza en fácil (niños de 3 años): el nivel se cambia con los íconos de arriba.
        _tablero = State(initialValue: TableroMemorice(nivel: .facil, semilla: semilla))
    }

    private var grande: Bool { clase == .regular }

    public var body: some View {
        GeometryReader { geo in
            let apaisado = geo.size.width > geo.size.height
            VStack(spacing: grande ? 20 : 14) {
                selectorNivel
                rejilla(en: geo.size, apaisado: apaisado)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .manitoGuia(.tocar(UnitPoint(x: 0.38, y: 0.18)), clave: "memorice", reinicio: tablero.intentos,
                                activa: !tablero.terminado)
            }
            .padding(.horizontal, grande ? 32 : 16)
            .padding(.vertical, grande ? 20 : 12)
        }
        .background(FondoDecorado(.juegos))
        .overlay { ConfetiView(disparo: confeti).allowsHitTesting(false) }
        .overlay { if tablero.terminado { celebracion } }
        .sensoryFeedback(.success, trigger: aciertos)
        .sensoryFeedback(.impact(weight: .light), trigger: fallos)
        .onAppear { VozJuegos.lector.leer(clips: [Self.clipInstruccion], idioma: .actual) }
        .onDisappear { VozJuegos.lector.detener() }
    }

    // MARK: Niveles

    private var selectorNivel: some View {
        HStack(spacing: 12) {
            ForEach(NivelMemorice.allCases) { n in
                let activo = tablero.nivel == n
                let bloqueado = !acceso.abierto(.nivelesMemorice, NivelMemorice.allCases.firstIndex(of: n) ?? 0)
                Button {
                    if bloqueado { EstadoAcceso.tocarBloqueado(); return }
                    Sonidos.tocar(.click)
                    nuevo(n)
                } label: {
                    MiniCartas(filas: n.rawValue + 1)
                        .frame(width: 30, height: 30)
                        .foregroundStyle(activo ? Color.white : Paleta.violetInk)
                        .frame(width: 64, height: 56)
                        .background(Capsule().fill(activo ? Paleta.violet : Paleta.violetSoft))
                        .candado(bloqueado, tamano: 24, etiqueta: EstadoAcceso.etiquetaBloqueado)
                }
                .buttonStyle(PulsarEscala(sonido: nil))
                .accessibilityLabel(n.titulo + ", " + T("\(n.pares) parejas", "\(n.pares) pairs"))
                .accessibilityAddTraits(activo ? .isSelected : [])
            }
            Spacer(minLength: 0)
            Button {
                Sonidos.tocar(.whoosh)
                nuevo(tablero.nivel)
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Paleta.violetInk)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(Paleta.violetSoft))
            }
            .buttonStyle(PulsarEscala(sonido: nil))
            .accessibilityLabel(T("Otra vez", "Again"))
        }
        .frame(maxWidth: 900)
    }

    // MARK: Tablero

    private func rejilla(en tam: CGSize, apaisado: Bool) -> some View {
        let columnas = tablero.nivel.columnas(apaisado: apaisado)
        let filas = tablero.cartas.count / columnas
        let sep: CGFloat = grande ? 16 : 10
        let alto = tam.height - (grande ? 120 : 96)
        let ancho = tam.width - (grande ? 64 : 32)
        // Cartas de proporción 3:4 que caben enteras (sin scroll).
        let porAncho = (ancho - sep * CGFloat(columnas - 1)) / CGFloat(columnas)
        let porAlto = ((alto - sep * CGFloat(filas - 1)) / CGFloat(filas)) * 0.75
        let lado = max(60, min(porAncho, porAlto, 220))
        return Grid(horizontalSpacing: sep, verticalSpacing: sep) {
            ForEach(0..<filas, id: \.self) { f in
                GridRow {
                    ForEach(0..<columnas, id: \.self) { c in
                        let i = f * columnas + c
                        CartaMemoriceView(carta: tablero.cartas[i], reducirMovimiento: reducirMovimiento)
                            .frame(width: lado, height: lado / 0.75)
                            .onTapGesture { tocar(i) }
                            .accessibilityElement()
                            .accessibilityLabel(etiqueta(tablero.cartas[i], indice: i))
                            .accessibilityAddTraits(.isButton)
                            .accessibilityAction { tocar(i) }
                    }
                }
            }
        }
    }

    private func etiqueta(_ carta: CartaMemorice, indice: Int) -> String {
        let pos = T("Carta \(indice + 1)", "Card \(indice + 1)")
        if carta.resuelta { return pos + ", " + carta.figura.nombre[.actual] + ", " + T("pareja encontrada", "matched") }
        if carta.bocaArriba { return pos + ", " + carta.figura.nombre[.actual] }
        return pos + ", " + T("boca abajo", "face down")
    }

    private func tocar(_ i: Int) {
        guard !bloqueado, !tablero.terminado else { return }
        let anim: Animation? = reducirMovimiento ? nil : .spring(response: 0.45, dampingFraction: 0.8)
        var resultado: TableroMemorice.Resultado = .ignorado
        withAnimation(anim) { resultado = tablero.voltear(i) }
        switch resultado {
        case .ignorado:
            return
        case .primera:
            Sonidos.tocar(.pop)
        case .pareja:
            Sonidos.reproducir(.chispa)
            aciertos += 1
            if tablero.terminado { ganar() }
        case .noPareja:
            Sonidos.tocar(.pop)
            fallos += 1
            bloqueado = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                withAnimation(anim) { tablero.taparPendientes() }
                bloqueado = false
            }
        }
    }

    private func ganar() {
        progreso.registrar(ganada: tablero.nivel, intentos: tablero.intentos)
        Sonidos.reproducir(.celebrate)
        VozJuegos.lector.leer(clips: [VozJuegos.clipsAcierto.randomElement() ?? "fb-ok-1"], idioma: .actual)
        confeti += 1
    }

    private func nuevo(_ n: NivelMemorice) {
        progreso.ultimoNivel = n
        bloqueado = false
        withAnimation(reducirMovimiento ? nil : .easeInOut(duration: 0.25)) {
            tablero = TableroMemorice(nivel: n, semilla: semilla)
        }
    }

    // MARK: Celebración

    private var celebracion: some View {
        VStack(spacing: 18) {
            Image(systemName: "star.fill")
                .font(.system(size: 72))
                .foregroundStyle(Paleta.sun)
                .symbolEffect(.bounce, options: .nonRepeating, isActive: !reducirMovimiento)
                .accessibilityHidden(true)
            Button {
                Sonidos.tocar(.whoosh)
                nuevo(tablero.nivel)
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(Paleta.sunInk)
                    .frame(width: 96, height: 96)
                    .background(Circle().fill(Paleta.sun))
            }
            .buttonStyle(PulsarEscala(sonido: nil))
            .accessibilityLabel(T("¡Muy bien! Jugar otra vez", "Well done! Play again"))
        }
        .padding(32)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Paleta.surface))
        .shadow(color: Paleta.ink.opacity(0.18), radius: 18, y: 10)
        .transition(.scale.combined(with: .opacity))
    }
}

/// Una carta: dorso violeta con luna; frente con la portada del cuento. Giro 3D (directo con Reducir movimiento).
struct CartaMemoriceView: View {
    let carta: CartaMemorice
    let reducirMovimiento: Bool

    private var visible: Bool { carta.bocaArriba || carta.resuelta }

    var body: some View {
        ZStack {
            dorso.opacity(visible ? 0 : 1)
            frente
                .opacity(visible ? 1 : 0)
                .rotation3DEffect(.degrees(reducirMovimiento ? 0 : 180), axis: (0, 1, 0))
        }
        .rotation3DEffect(.degrees(reducirMovimiento ? 0 : (visible ? 180 : 0)), axis: (0, 1, 0), perspective: 0.5)
        .scaleEffect(carta.resuelta && !reducirMovimiento ? 0.94 : 1)
        .contentShape(Rectangle())
    }

    private var forma: RoundedRectangle { RoundedRectangle(cornerRadius: 16, style: .continuous) }

    private var dorso: some View {
        forma.fill(Paleta.violet)
            .overlay(Image(systemName: "moon.stars.fill").font(.system(size: 30, weight: .bold)).foregroundStyle(Paleta.sun))
            .overlay(forma.strokeBorder(Paleta.violetInk, lineWidth: 3))
            .shadow(color: Paleta.ink.opacity(0.15), radius: 6, y: 4)
    }

    private var frente: some View {
        // La portada va encima de un marco fijo: con scaledToFill no agranda la carta.
        Paleta.violetSoft
            .overlay {
                if let ui = Ilustraciones.imagen(carta.figura.recurso) {
                    Image(uiImage: ui).resizable().scaledToFill()
                }
            }
            .clipShape(forma)
        .overlay(forma.strokeBorder(carta.resuelta ? Paleta.mint : Paleta.line, lineWidth: carta.resuelta ? 5 : 2))
        .shadow(color: Paleta.ink.opacity(0.12), radius: 6, y: 4)
    }
}

/// Ícono de nivel: una mini rejilla de cartas (2, 3 o 4 filas).
struct MiniCartas: View {
    let filas: Int
    var body: some View {
        VStack(spacing: 2) {
            ForEach(0..<filas, id: \.self) { _ in
                HStack(spacing: 2) {
                    ForEach(0..<min(filas, 3), id: \.self) { _ in RoundedRectangle(cornerRadius: 1.5) }
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// Ilustración de la tarjeta Memorice: dos portadas iguales y un dorso.
public struct IlustracionMemorice: View {
    public init() {}
    public var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            let fig = FiguraMemorice.todas.first
            ZStack {
                Paleta.violetSoft
                HStack(spacing: s * 0.06) {
                    ForEach(0..<2, id: \.self) { _ in
                        Group {
                            if let f = fig, let ui = Ilustraciones.imagen(f.recurso) {
                                Image(uiImage: ui).resizable().scaledToFill()
                            } else { Paleta.violet }
                        }
                        .frame(width: s * 0.42, height: s * 0.56)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Paleta.violet)
                        .overlay(Image(systemName: "moon.stars.fill").font(.system(size: s * 0.14)).foregroundStyle(Paleta.sun))
                        .frame(width: s * 0.42, height: s * 0.56)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
