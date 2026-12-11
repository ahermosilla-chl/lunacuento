import SwiftUI
import Contenido
import Diseno

/// Imagen de Contenido/Ilustraciones o, si aún no existe (ítems y animales por generar), un recuadro
/// con el nombre en grande para poder jugar igual.
struct ImagenOFaltante: View {
    let imagen: String
    let nombre: String
    var rellenar = false

    var body: some View {
        if let ui = Ilustraciones.imagen(imagen) {
            Image(uiImage: ui).resizable().aspectRatio(contentMode: rellenar ? .fill : .fit)
                .frame(maxWidth: rellenar ? .infinity : nil, maxHeight: rellenar ? .infinity : nil)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        } else {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Paleta.violetSoft)
                .overlay {
                    Text(verbatim: nombre)
                        .font(.baloo(30, .negrita, relativoA: .title))
                        .foregroundStyle(Paleta.violetInk)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.4)
                        .padding(8)
                }
                .aspectRatio(1, contentMode: .fit)
        }
    }
}

/// Escena de Comprensión: el animal animado. Las preguntas sin animal y las de cuento no tienen escena.
public struct EscenaComprensionView: View {
    let escena: EscenaComprension
    let banco: BancoComprension
    @Environment(\.reaccionJuego) private var reaccion
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var respira = false
    @State private var saltos = 0
    @State private var cabeza: Double = 0
    @State private var vuela: String?
    @State private var vuelo: CGFloat = 0   // 0 = abajo, 1 = en la boca
    @State private var mastica: CGFloat = 1
    @State private var alegria = 0

    public init(escena: EscenaComprension, banco: BancoComprension = .compartido) {
        self.escena = escena
        self.banco = banco
    }

    public var body: some View {
        GeometryReader { g in
            let lado = min(g.size.width, g.size.height)
            ZStack {
                switch escena {
                case let .animal(id, _):
                    animal(id, lado: lado * 0.8)
                    if let v = vuela {
                        ImagenOFaltante(imagen: banco.imagenOpcion(v), nombre: banco.nombreOpcion(v))
                            .frame(width: lado * 0.3 * (1 - 0.7 * vuelo))
                            .offset(y: (1 - vuelo) * g.size.height * 0.45)
                            .opacity(vuelo >= 1 ? 0 : 1)
                    }
                case .pregunta, .cuento:
                    EmptyView() // sin dibujo: la sesión muestra solo el enunciado y las opciones grandes
                }
            }
            .frame(width: g.size.width, height: g.size.height)
        }
        .overlay { RafagaEstrellas(disparo: alegria).frame(width: 260, height: 260).allowsHitTesting(false) }
        .task { await vivir() }
        .onChange(of: reaccion.aciertos) { _, _ in acerto() }
        .onChange(of: reaccion.errores) { _, _ in decirQueNo() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: etiqueta))
    }

    private var etiqueta: String {
        switch escena {
        case let .animal(id, _): return banco.animales[id]?.texto() ?? id
        case .pregunta: return T("Elige una respuesta", "Pick an answer")
        case let .cuento(id): return Biblioteca.cuento(id: id)?.titulo[.actual] ?? id
        }
    }

    private func animal(_ id: String, lado: CGFloat) -> some View {
        let nombre = banco.animales[id]
        return ImagenOFaltante(imagen: nombre?.imagen ?? "animal-\(id)", nombre: nombre?.texto() ?? id)
            .frame(width: lado, height: lado)
            .scaleEffect(x: 1, y: (respira ? 1.025 : 1) * mastica, anchor: .bottom)
            .rotationEffect(.degrees(cabeza), anchor: .bottom)
            .saltito(disparo: saltos, altura: lado * 0.06)
    }

    /// Respiración suave, balanceo de cabeza y un saltito cada pocos segundos. Quieto con Reducir movimiento.
    private func vivir() async {
        guard !reducir else { return }
        withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) { respira = true }
        var n = 0
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: 3_200_000_000)
            if Task.isCancelled { return }
            n += 1
            if n.isMultiple(of: 2) {
                saltos += 1
            } else {
                withAnimation(.easeInOut(duration: 0.35)) { cabeza = 4 }
                try? await Task.sleep(nanoseconds: 350_000_000)
                withAnimation(.easeInOut(duration: 0.45)) { cabeza = 0 }
            }
        }
    }

    /// Acierto: "come" = el ítem vuela al animal, se achica y el animal mastica; "idle" = salto de alegría.
    private func acerto() {
        alegria += 1
        guard case let .animal(_, come) = escena else { saltos += 1; return }
        if reducir {
            withAnimation(nil) { mastica = 1.03 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { mastica = 1 }
            return
        }
        guard come, let elegido = reaccion.acertada else {
            saltos += 1
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { saltos += 1 }
            return
        }
        vuelo = 0
        vuela = elegido
        withAnimation(.easeIn(duration: 0.55)) { vuelo = 1 }
        for i in 0..<3 {
            let t = 0.6 + Double(i) * 0.22
            DispatchQueue.main.asyncAfter(deadline: .now() + t) {
                withAnimation(.easeOut(duration: 0.1)) { mastica = 0.94 }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + t + 0.11) {
                withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) { mastica = 1 }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) { saltos += 1 }
    }

    /// Error: la cabeza dice "no" (corto, sin castigo).
    private func decirQueNo() {
        guard !reducir, case .animal = escena else { return }
        Task {
            for angulo in [-7.0, 7.0, -5.0, 0.0] {
                withAnimation(.easeInOut(duration: 0.1)) { cabeza = angulo }
                try? await Task.sleep(nanoseconds: 110_000_000)
            }
        }
    }
}

/// Pantalla de Comprensión: elegir nivel y jugar.
public struct ComprensionRaizView: View {
    public static let juego = "comprension"

    @Environment(\.horizontalSizeClass) private var clase
    @AppStorage("nombre") private var nombreGuardado = ""
    @State private var jugando: NivelComprension?
    @ObservedObject private var acceso = EstadoAcceso.compartido
    @State private var estrellas: [Int: Int] = [:]
    private let registro: RegistroEstrellas
    private let banco: BancoComprension

    public init(registro: RegistroEstrellas = RegistroEstrellas(), banco: BancoComprension = .compartido) {
        self.registro = registro
        self.banco = banco
    }

    private var grande: Bool { clase == .regular }
    private var nombre: String {
        nombreGuardado.isEmpty ? Biblioteca.catalogo.nombrePorDefecto[.actual] : nombreGuardado
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: grande ? 28 : 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: T("¿Qué sabes?", "What do you know?"))
                        .font(.baloo(grande ? 52 : 40, .negrita, relativoA: .largeTitle))
                        .foregroundStyle(Paleta.ink)
                    Text(verbatim: T("Elige tu nivel", "Pick your level"))
                        .font(.nunito(grande ? 22 : 18, .semi, relativoA: .title3))
                        .foregroundStyle(Paleta.muted)
                }
                let columnas = grande ? Array(repeating: GridItem(.flexible(), spacing: 20), count: 3) : [GridItem(.flexible())]
                LazyVGrid(columns: columnas, spacing: grande ? 20 : 16) {
                    ForEach(NivelComprension.allCases) { tarjeta($0) }
                }
            }
            .padding(.horizontal, grande ? 40 : 20)
            .padding(.top, 24)
            .padding(.bottom, 32)
            .frame(maxWidth: 1100)
            .frame(maxWidth: .infinity)
        }
        .background(FondoDecorado(.juegos))
        .onAppear(perform: cargar)
        .fullScreenCover(item: $jugando, onDismiss: cargar) { nivel in
            SesionPreguntasView(
                juego: Self.juego, nivel: nivel.rawValue, registro: registro,
                nuevaSesion: {
                    var g = GeneradorComprension(nivel: nivel, banco: banco, nombre: nombre)
                    return g.sesion()
                },
                escena: { EscenaComprensionView(escena: $0, banco: banco) },
                opcionesCuadradas: true,
                sinEscena: { escena in
                    switch escena {
                    case .cuento: return .paginas
                    case .pregunta: return .cuadrados
                    case .animal: return nil
                    }
                },
                contenidoOpcion: { id in
                    ImagenOFaltante(imagen: banco.imagenOpcion(id), nombre: banco.nombreOpcion(id), rellenar: id.hasPrefix("pagina-"))
                },
                etiquetaOpcion: { banco.nombreOpcion($0) },
                alVolver: { jugando = nil }
            )
        }
    }

    private func cargar() {
        for n in NivelComprension.allCases { estrellas[n.rawValue] = registro.estrellas(juego: Self.juego, nivel: n.rawValue) }
    }

    private func tarjeta(_ nivel: NivelComprension) -> some View {
        let bloqueado = !acceso.abierto(.nivelesComprension, NivelComprension.allCases.firstIndex(of: nivel) ?? 0)
        let ganadas = estrellas[nivel.rawValue, default: 0]
        let fondo: Color = nivel == .uno ? Paleta.mintSoft : (nivel == .dos ? Paleta.sunSoft : Paleta.violetSoft)
        return Button {
            if bloqueado { EstadoAcceso.tocarBloqueado(); return }
            Sonidos.tocar(.chispa)
            jugando = nivel
        } label: {
            // iPad: tarjeta vertical para que el título use todo el ancho de la columna (antes se partía en 3 líneas).
            let disposicion = grande ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14)) : AnyLayout(HStackLayout(spacing: 16))
            disposicion {
                // Dibujo del nivel: se reconoce sin leer.
                HStack(spacing: -10) {
                    ForEach(Self.dibujosNivel(nivel), id: \.self) { r in
                        if let ui = Ilustraciones.imagen(r) {
                            Image(uiImage: ui).resizable().scaledToFit()
                                .frame(width: grande ? 64 : 52, height: grande ? 64 : 52)
                        }
                    }
                }
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: T("Nivel \(nivel.rawValue)", "Level \(nivel.rawValue)"))
                        .font(.nunito(16, .extra))
                        .foregroundStyle(Paleta.muted)
                    Text(verbatim: nivel.titulo)
                        .font(.baloo(grande ? 32 : 28, .negrita, relativoA: .title))
                        .foregroundStyle(Paleta.ink)
                    HStack(spacing: 4) {
                        ForEach(0..<3, id: \.self) { i in
                            Image(systemName: i < ganadas ? "star.fill" : "star")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(i < ganadas ? Paleta.sunInk : Paleta.muted.opacity(0.6))
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(T("\(ganadas) de 3 estrellas", "\(ganadas) of 3 stars"))
                }
                Spacer(minLength: 0)
                Image(systemName: "play.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Color.white)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(Paleta.violet))
                    .frame(maxWidth: grande ? .infinity : nil, alignment: .trailing)
            }
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: grande ? 150 : 120)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(fondo))
            .shadow(color: Paleta.ink.opacity(0.12), radius: 12, y: 8)
        }
        .candado(bloqueado, tamano: 36, etiqueta: EstadoAcceso.etiquetaBloqueado)
        .buttonStyle(PulsarEscala(sonido: nil))
    }

    /// Dibujos de cada nivel: animal y comida; casa y objeto; portada de un cuento.
    static func dibujosNivel(_ n: NivelComprension) -> [String] {
        switch n {
        case .uno: return ["animal-conejo", "item-zanahoria"]
        case .dos: return ["item-nido", "item-paraguas"]
        case .tres: return ["portada-lampara-de-la-luna"]
        }
    }
}

/// Ilustración de Comprensión para Inicio y la pestaña Juegos: conejo y zanahoria si existen; si no, "?".
public struct IlustracionComprension: View {
    public init() {}
    public var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            ZStack {
                Paleta.mintSoft
                if let conejo = Ilustraciones.imagen("animal-conejo"), let zanahoria = Ilustraciones.imagen("item-zanahoria") {
                    Image(uiImage: conejo).resizable().scaledToFit().frame(width: s * 0.7).offset(x: -s * 0.08)
                    Image(uiImage: zanahoria).resizable().scaledToFit().frame(width: s * 0.32).offset(x: s * 0.28, y: s * 0.24)
                } else {
                    Circle().fill(Paleta.surface).frame(width: s * 0.7)
                    Text(verbatim: "?")
                        .font(.balooFija(s * 0.5, .negrita))
                        .foregroundStyle(Paleta.violetInk)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
