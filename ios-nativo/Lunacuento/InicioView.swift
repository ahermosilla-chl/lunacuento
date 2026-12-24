import SwiftUI
import Contenido
import Diseno
import Dibujo
import Juegos
import Lector
import Puzzle

/// Secciones que se abren desde el Inicio (a pantalla completa; la app no tiene barra de pestañas).
enum Seccion: String, Identifiable {
    case estante, pintar, jugar
    var id: String { rawValue }

    var clave: String {
        switch self {
        case .estante: return "inicio.estante"
        case .pintar: return "inicio.pintar"
        case .jugar: return "inicio.jugar"
        }
    }

    var simbolo: String {
        switch self {
        case .estante: return "books.vertical.fill"
        case .pintar: return "paintbrush.pointed.fill"
        case .jugar: return "puzzlepiece.extension.fill"
        }
    }

    /// Clip grabado con el nombre de la sección (para quien aún no lee).
    var clip: String {
        switch self {
        case .estante: return "sec-cuentos"
        case .pintar: return "sec-pintar"
        case .jugar: return "sec-jugar"
        }
    }
}

/// Inicio (1.3): la portada de un cuento a pantalla completa y un toque para escuchar. Deslizar cambia de
/// cuento. Abajo, tres accesos claros: Cuentos (el estante), Pintar y Jugar. Arriba, las treinta lunas y la
/// entrada de Ajustes para adultos. Sin nombre del niño, sin texto de más.
struct InicioView: View {
    @ObservedObject private var acceso = EstadoAcceso.compartido
    @Environment(\.horizontalSizeClass) private var claseAncho
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var ruta: [String] = []
    @State private var actual: String = ""
    @State private var seccion: Seccion?
    @State private var lamina: String?
    @State private var porton = false
    @State private var ajustes = false
    @State private var lunasAbiertas = false
    @State private var lunas = TreintaLunas().encendidas
    @State private var rutaJuegos: [Juego] = []
    @Namespace private var espacio

    private let idioma = Idioma.actual

    /// Cuentos del carrusel: los abiertos, en el orden del estante.
    private var cuentos: [Cuento] { acceso.cuentosAbiertos }

    private var seleccionado: Cuento? { cuentos.first { $0.id == actual } ?? cuentos.first }

    var body: some View {
        NavigationStack(path: $ruta) {
            GeometryReader { geo in
                let horizontal = geo.size.width > geo.size.height
                ZStack {
                    Paleta.night3.ignoresSafeArea()
                    if horizontal {
                        disposicionHorizontal(geo.size)
                    } else {
                        disposicionVertical(geo.size)
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { id in
                if let cuento = Biblioteca.cuento(id: id) {
                    LectorDestino(cuento: cuento, espacio: espacio) { c in pintar(c) }
                }
            }
            .onAppear {
                if actual.isEmpty { actual = inicial() }
                lunas = TreintaLunas().encendidas
                MusicaFondo.ambito(.inicio)
            }
        }
        .sheet(isPresented: $porton) {
            PortonAdultos(ingles: idioma == .en) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { ajustes = true }
            }
        }
        .sheet(isPresented: $ajustes) { AjustesView() }
        .sheet(isPresented: $lunasAbiertas) { TreintaLunasView() }
        .fullScreenCover(item: $seccion) { s in
            Group {
                switch s {
                case .estante: EstanteView()
                case .pintar: DibujoRaizView(demo: lamina)
                case .jugar: JuegosRaizView(ruta: $rutaJuegos, puzzle: { AnyView(PuzzleRaizView()) })
                }
            }
            .environment(\.cerrarSeccion, { seccion = nil })
            .atenderCompra(ingles: idioma == .en)
            .onAppear { MusicaFondo.ambito(s == .jugar ? .jugar : .inicio) }
            .onDisappear {
                lamina = nil
                rutaJuegos = []
                MusicaFondo.ambito(.inicio)
            }
        }
    }

    /// El cuento que se muestra al abrir: el que quedó a medias o el primero.
    private func inicial() -> String {
        if let u = AlmacenProgreso().ultimo(), cuentos.contains(where: { $0.id == u.cuentoId }) { return u.cuentoId }
        return cuentos.first?.id ?? ""
    }

    /// "Pintar" al terminar un cuento: cierra el lector y abre su lámina (si está abierta; si no, el portón).
    private func pintar(_ cuento: Cuento) {
        let id = cuento.colorear.replacingOccurrences(of: "colorear-", with: "")
        let laminas = CatalogoLaminas.todas
        ruta = []
        if let i = laminas.firstIndex(where: { $0.id == id }), !acceso.abierto(.laminas, i) {
            EstadoAcceso.tocarBloqueado()
            return
        }
        lamina = laminas.contains(where: { $0.id == id }) ? id : nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { seccion = .pintar }
    }

    private func escuchar(_ cuento: Cuento) {
        Sonidos.tocar(.pop)
        ruta = [cuento.id]
    }

    // MARK: Vertical (iPhone y iPad vertical): la portada a sangre

    private func disposicionVertical(_ tam: CGSize) -> some View {
        ZStack(alignment: .bottom) {
            // El paginador deja unos puntos libres arriba: se sube para que la portada llegue al borde.
            carrusel(aSangre: true)
                .padding(.top, -24)
                .ignoresSafeArea()
            VStack(spacing: 14) {
                if let c = seleccionado { titulo(c).padding(.horizontal, 24) }
                if let c = seleccionado { botonEscuchar(c) }
                puntos
                accesos
            }
            .padding(.top, 18)
            .padding(.bottom, 10)
            .frame(maxWidth: .infinity)
            .background(
                UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30, style: .continuous)
                    .fill(Paleta.night3)
                    .ignoresSafeArea(edges: .bottom)
            )
        }
        .overlay(alignment: .top) { barraSuperior }
    }

    // MARK: Horizontal (iPad y iPhone acostado): el libro a un lado y los botones al otro

    private func disposicionHorizontal(_ tam: CGSize) -> some View {
        HStack(spacing: 0) {
            carrusel(aSangre: false)
                .frame(width: tam.width * 0.5)
                .padding(.vertical, 20)
            VStack(spacing: 18) {
                Spacer(minLength: 0)
                if let c = seleccionado { titulo(c) }
                if let c = seleccionado { botonEscuchar(c) }
                puntos
                Spacer(minLength: 0)
                accesos
            }
            .padding(.horizontal, 28)
            .padding(.top, 76)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity)
        }
        .background { CieloNocturno(enfoqueX: 1).ignoresSafeArea().overlay(Paleta.night3.opacity(0.72).ignoresSafeArea()) }
        .overlay(alignment: .top) { barraSuperior }
    }

    // MARK: Piezas

    /// Portadas que se deslizan. Tocar la portada también empieza el cuento.
    private func carrusel(aSangre: Bool) -> some View {
        TabView(selection: $actual) {
            ForEach(cuentos) { c in
                Button {
                    escuchar(c)
                } label: {
                    GeometryReader { g in
                        portada(c, tam: g.size, aSangre: aSangre)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L("inicio.escucharCuento").replacingOccurrences(of: "{t}", with: c.titulo[idioma]))
                .accessibilityHint(L("inicio.desliza"))
                .tag(c.id)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .onChange(of: actual) { _, _ in Sonidos.tocar(.click) }
    }

    @ViewBuilder
    private func portada(_ c: Cuento, tam: CGSize, aSangre: Bool) -> some View {
        let imagen = Ilustraciones.imagen(c.portada)
        if aSangre {
            ZStack {
                Color(hexTexto: c.color)
                if let imagen {
                    Image(uiImage: imagen).resizable().scaledToFill()
                        .frame(width: tam.width, height: tam.height)
                        .clipped()
                }
            }
            .frame(width: tam.width, height: tam.height)
            .matchedTransitionSource(id: c.id, in: espacio)
        } else {
            // En horizontal la portada va en un marco 4:5 anclado arriba: se ve la escena y no la franja
            // baja de la tapa (reservada para el título, que aquí va al lado).
            let alto = min(tam.height, tam.width * 1.25 * 0.9)
            ZStack(alignment: .top) {
                Color(hexTexto: c.color)
                if let imagen {
                    Image(uiImage: imagen).resizable().scaledToFill()
                        .frame(width: alto / 1.25, height: alto, alignment: .top)
                        .clipped()
                }
            }
            .frame(width: alto / 1.25, height: alto)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: .black.opacity(0.45), radius: 18, y: 12)
            .matchedTransitionSource(id: c.id, in: espacio)
            .frame(width: tam.width, height: tam.height)
        }
    }

    private func titulo(_ c: Cuento) -> some View {
        Text(verbatim: c.titulo[idioma])
            .font(.baloo(claseAncho == .regular ? 40 : 30, .negrita, relativoA: .largeTitle))
            .foregroundStyle(Paleta.moonText)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.6)
            .accessibilityAddTraits(.isHeader)
            .id(c.id)
            .transition(.opacity)
            .animation(reducirMovimiento ? nil : .easeInOut(duration: 0.2), value: actual)
    }

    private func botonEscuchar(_ c: Cuento) -> some View {
        Button {
            escuchar(c)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "play.fill").font(.system(size: 24, weight: .bold))
                Text(verbatim: L("inicio.escuchar")).font(.baloo(28, .negrita, relativoA: .title))
            }
            .foregroundStyle(Paleta.sunInk)
            .padding(.horizontal, 44)
            .frame(minHeight: 72)
            .background(Capsule().fill(Paleta.sun))
        }
        .buttonStyle(PulsarEscala(sonido: nil))
        .accessibilityLabel(L("inicio.escucharCuento").replacingOccurrences(of: "{t}", with: c.titulo[idioma]))
    }

    @ViewBuilder
    private var puntos: some View {
        if cuentos.count > 1 {
            let i = cuentos.firstIndex { $0.id == actual } ?? 0
            HStack(spacing: 7) {
                ForEach(Array(cuentos.enumerated()), id: \.element.id) { n, _ in
                    Circle()
                        .fill(n == i ? Paleta.sun : Paleta.moonMuted.opacity(0.5))
                        .frame(width: n == i ? 11 : 8, height: n == i ? 11 : 8)
                }
            }
            .frame(height: 12)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(L("inicio.cuentoDe").replacingOccurrences(of: "{a}", with: "\(i + 1)")
                .replacingOccurrences(of: "{b}", with: "\(cuentos.count)"))
        }
    }

    /// Los tres accesos: Cuentos, Pintar y Jugar. Ícono grande y palabra corta.
    private var accesos: some View {
        HStack(spacing: 12) {
            ForEach([Seccion.estante, .pintar, .jugar]) { s in
                Button {
                    Sonidos.tocar(.click)
                    VozJuegos.decir(s.clip)
                    seccion = s
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: s.simbolo).font(.system(size: 24, weight: .bold))
                        Text(verbatim: L(s.clave))
                            .font(.nunito(16, .extra, relativoA: .callout))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(Paleta.moonText)
                    .frame(maxWidth: 170, minHeight: 68)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Paleta.night2))
                }
                .buttonStyle(PulsarEscala(sonido: nil))
                .accessibilityLabel(L(s.clave))
            }
        }
        .padding(.horizontal, 16)
    }

    /// Arriba: las treinta lunas a la izquierda y Ajustes para adultos a la derecha (tras el portón).
    private var barraSuperior: some View {
        HStack {
            Button {
                Sonidos.tocar(.chispa)
                lunasAbiertas = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "moon.fill").font(.system(size: 18, weight: .bold)).foregroundStyle(Paleta.sun)
                    Text(verbatim: "\(lunas)").font(.baloo(20, .negrita, relativoA: .headline)).foregroundStyle(Paleta.moonText)
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
                .background(Capsule().fill(Paleta.night3.opacity(0.92)))
            }
            .buttonStyle(PulsarEscala(sonido: nil))
            .accessibilityLabel(L("lunas.abrir").replacingOccurrences(of: "{a}", with: "\(lunas)"))
            Spacer(minLength: 0)
            Button {
                porton = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Paleta.moonText)
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(Paleta.night3.opacity(0.92)))
            }
            .buttonStyle(PulsarEscala())
            .accessibilityLabel(L("ajustes.abrir"))
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }
}

/// Treinta lunas: una por cada noche con cuento. Sin rachas: lo encendido no se apaga.
struct TreintaLunasView: View {
    @Environment(\.dismiss) private var cerrar
    @Environment(\.horizontalSizeClass) private var claseAncho
    private let lunas = TreintaLunas()

    var body: some View {
        let encendidas = lunas.encendidas
        let grande = claseAncho == .regular
        ZStack {
            Paleta.night3.ignoresSafeArea()
            VStack(spacing: 20) {
                Text(verbatim: L("lunas.titulo"))
                    .font(.baloo(grande ? 44 : 34, .negrita, relativoA: .largeTitle))
                    .foregroundStyle(Paleta.moonText)
                    .accessibilityAddTraits(.isHeader)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 6), spacing: grande ? 18 : 10) {
                    ForEach(0 ..< TreintaLunas.porCielo, id: \.self) { i in
                        Image(systemName: "moon.fill")
                            .font(.system(size: grande ? 40 : 26, weight: .bold))
                            .foregroundStyle(i < encendidas ? Paleta.sun : Paleta.night2)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
                .frame(maxWidth: grande ? 600 : 420)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(L("lunas.cuenta").replacingOccurrences(of: "{a}", with: "\(encendidas)"))
                Text(verbatim: L("lunas.nota"))
                    .font(.nunito(grande ? 21 : 17, .semi, relativoA: .body))
                    .foregroundStyle(Paleta.moonMuted)
                    .multilineTextAlignment(.center)
                BotonPildora(L("mobile.done")) { cerrar() }
            }
            .padding(28)
        }
        .presentationDetents([.medium, .large])
    }
}
