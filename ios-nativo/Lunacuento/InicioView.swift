import SwiftUI
import Contenido
import Diseno
import Juegos
import Dormir

/// Las zonas de la app a las que lleva el Inicio (el número es la pestaña).
enum Acceso: Int, CaseIterable {
    case cuentos = 1, puzzle = 2, dibujo = 3, mates = 4, comprension = 5

    /// Pestaña que abre (Mates y Comprensión viven en la pestaña Juegos).
    var pestana: Int { self == .comprension ? 4 : rawValue }

    var imagen: String {
        switch self {
        case .cuentos: return "acceso-leer"
        case .puzzle: return "acceso-puzzle"
        case .dibujo: return "acceso-pintar"
        case .mates, .comprension: return "" // sin ilustración: se dibujan con SwiftUI
        }
    }

    var simbolo: String {
        switch self {
        case .cuentos: return "play.fill"
        case .puzzle: return "puzzlepiece.extension.fill"
        case .dibujo: return "paintbrush.pointed.fill"
        case .mates: return "plus.forwardslash.minus"
        case .comprension: return "questionmark"
        }
    }

    var clave: String {
        switch self {
        case .cuentos: return "nav.stories"
        case .puzzle: return "inicio.puzzle"
        case .dibujo: return "inicio.dibujo"
        case .mates: return "inicio.mates"
        case .comprension: return "inicio.comprension"
        }
    }

    /// Color de acento (borde fino en modo noche).
    var acento: Color {
        switch self {
        case .cuentos: return Paleta.violet
        case .puzzle: return Paleta.sun
        case .dibujo: return Paleta.mint
        case .mates: return Paleta.sky
        case .comprension: return Paleta.mint
        }
    }

    var fondo: Color {
        switch self {
        case .cuentos: return Paleta.violetSoft
        case .puzzle: return Paleta.sunSoft
        case .dibujo: return Paleta.mintSoft
        case .mates: return Paleta.sunSoft
        case .comprension: return Paleta.mintSoft
        }
    }
}

/// Inicio: cielo vivo con saludo, tres tarjetas grandes (Cuentos, Puzzle, Dibujo), "Sigue leyendo" y "Mis dibujos".
/// iPhone: cielo arriba y tarjetas debajo. iPad horizontal: cielo a un lado y tarjetas al otro.
/// iPad vertical: cielo arriba y tarjetas en fila, llenando toda la pantalla.
struct InicioView: View {
    @Binding var pestana: Int
    /// Juego abierto en la pestaña Juegos (Mates o Comprensión desde Inicio).
    @Binding var rutaJuegos: [Juego]
    let nombre: String
    @AppStorage("nombre") private var nombreGuardado = ""

    @Environment(\.horizontalSizeClass) private var claseAncho
    @State private var ruta: [String] = []
    @ObservedObject private var acceso = EstadoAcceso.compartido
    @State private var editando = false
    @State private var borrador = ""
    @State private var aviso: String?
    @State private var dibujos: [URL] = []
    @State private var dormirAbierto = false
    @State private var porton = false
    @State private var ajustes = false
    @ObservedObject private var motorDormir = MotorDormir.compartido
    @Environment(\.colorScheme) private var esquema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var toques: [Int: Int] = [:]
    @Namespace private var espacio

    private let idioma = Idioma.actual

    private var regular: Bool { claseAncho == .regular }
    private var ultimo: (cuento: Cuento, pagina: Int)? {
        guard let u = AlmacenProgreso().ultimo(), let c = Biblioteca.cuento(id: u.cuentoId) else { return nil }
        return (c, u.pagina)
    }

    var body: some View {
        NavigationStack(path: $ruta) {
            GeometryReader { geo in disposicion(geo.size) }
                .background(Paleta.bg)
                .ignoresSafeArea(edges: .top)
                .toolbar(.hidden, for: .navigationBar)
                .destinoLector(nombre: nombre, espacio: espacio)
                .onAppear { dibujos = Self.buscarDibujos() }
        }
        .avisoCorto($aviso)
        .sheet(isPresented: $porton) {
            PortonAdultos(ingles: Idioma.actual == .en) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { ajustes = true }
            }
        }
        .sheet(isPresented: $ajustes) { AjustesView() }
        .fullScreenCover(isPresented: $dormirAbierto) {
            DormirView(nombre: nombre) { dormirAbierto = false }
        }
        .alert(L("inicio.nombreEtiqueta"), isPresented: $editando) {
            TextField(L("inicio.nombre"), text: $borrador)
            Button(L("mobile.done")) {
                nombreGuardado = borrador.trimmingCharacters(in: .whitespaces)
            }
            Button(L("gate.cancel"), role: .cancel) {}
        }
    }

    // MARK: Disposición por tamaño

    @ViewBuilder
    private func disposicion(_ tam: CGSize) -> some View {
        if regular && tam.width > tam.height {
            // iPad horizontal: cielo a la izquierda, tarjetas a la derecha.
            let alturaExtras = 96 + (ultimo == nil ? 0 : 110) + (dibujos.isEmpty ? 0 : 150)
            let altura = min(max((tam.height - 200 - CGFloat(alturaExtras)) / CGFloat(Acceso.allCases.count), 120), 290)
            // El cielo va de fondo (llega hasta el borde inferior, sin franja blanca); a la derecha, las tarjetas.
            HStack(spacing: 0) {
                Color.clear.frame(width: tam.width * 0.48)
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(spacing: 16) { ForEach(Acceso.allCases, id: \.self) { tarjetaAncha($0, altura: altura) } }
                        extras
                    }
                    .padding(28)
                    // La barra de pestañas de iPadOS flota arriba: el contenido empieza debajo de ella.
                    .padding(.top, 64)
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(maxWidth: .infinity)
            }
            .frame(width: tam.width, height: tam.height)
            .background(alignment: .topLeading) {
                cielo(enfoqueX: 0.2, fraccion: nil)
                    .frame(width: tam.width * 0.48, height: tam.height + Self.margenInferior)
            }
        } else if regular {
            // iPad vertical: cielo y tarjetas en fila, repartidos por toda la altura (sin mitad vacía).
            VStack(spacing: 0) {
                // El cielo se estira: toma toda la altura que no usan las tarjetas.
                cielo(enfoqueX: 0.35, fraccion: nil)
                    .frame(minHeight: 300, maxHeight: .infinity)
                VStack(alignment: .leading, spacing: 24) {
                    HStack(alignment: .top, spacing: 18) { ForEach(Acceso.allCases, id: \.self) { tarjetaCuadrada($0) } }
                    extras
                }
                .padding(.horizontal, 28)
                .padding(.top, 28)
                .padding(.bottom, 20)
            }
        } else {
            // iPhone vertical.
            ScrollView {
                VStack(spacing: 0) {
                    // La luna queda entera bajo la barra de estado: el cielo parte debajo del recorte
                    // y la franja de arriba toma el color del cielo.
                    cielo(enfoqueX: 0.9, fraccion: nil, margenSuperior: Self.margenSuperior)
                        .frame(height: 300 + Self.margenSuperior)
                    VStack(alignment: .leading, spacing: 16) {
                        tarjetaAncha(.cuentos)
                        HStack(alignment: .top, spacing: 14) {
                            tarjetaCuadrada(.puzzle)
                            tarjetaCuadrada(.dibujo)
                        }
                        HStack(alignment: .top, spacing: 14) {
                            tarjetaCuadrada(.mates)
                            tarjetaCuadrada(.comprension)
                        }
                        extras
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 28)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    /// "Sigue leyendo" (solo con progreso) y "Mis dibujos" (solo si hay).
    @ViewBuilder
    private var extras: some View {
        tarjetaDormir
            .entradaEnCascada(orden: 4)
            .frame(maxWidth: 640)
        if let u = ultimo {
            tarjetaSigueLeyendo(u.cuento, pagina: u.pagina)
                .entradaEnCascada(orden: 4)
                .frame(maxWidth: 640)
        }
        if !dibujos.isEmpty {
            filaDibujos.entradaEnCascada(orden: 5)
        }
    }

    // MARK: Cielo con saludo

    /// Alto del recorte/barra de estado (la vista ignora el área segura superior).
    private static var margenSuperior: CGFloat {
        let ventana = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
        return ventana?.safeAreaInsets.top ?? 59
    }

    /// Alto del área segura inferior (la vista ignora solo la superior; el cielo del iPad apaisado llega al borde).
    private static var margenInferior: CGFloat {
        let ventana = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
        return ventana?.safeAreaInsets.bottom ?? 0
    }

    private func cielo(enfoqueX: CGFloat, fraccion: CGFloat?, margenSuperior: CGFloat = 0) -> some View {
        ZStack(alignment: .topLeading) {
            CieloNocturno(enfoqueX: enfoqueX, fraccionSuperior: fraccion, paralaje: 10, margenSuperior: margenSuperior)
            saludo.entradaEnCascada(orden: 0)
        }
        .clipped()
    }

    /// Saludo arriba a la izquierda: el castillo queda a la derecha y no se tapa.
    private var saludo: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 10) {
                Text(verbatim: L("app.nombre"))
                    .font(.baloo(regular ? 30 : 24, .negrita, relativoA: .title2))
                    .foregroundStyle(Paleta.moonText)
                    .shadow(color: Paleta.night3.opacity(0.8), radius: 6, x: 0, y: 2)
                // Ajustes para adultos (tras el portón): discreto, sobre el cielo.
                Button {
                    porton = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Paleta.moonText)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Paleta.night2))
                }
                .buttonStyle(PulsarEscala())
                .accessibilityLabel(L("ajustes.abrir"))
            }
            HStack(spacing: 10) {
                Text(verbatim: personalizar(L("inicio.hola"), nombre: nombre))
                    .font(.baloo(regular ? 44 : 32, .negrita, relativoA: .largeTitle))
                    .foregroundStyle(Paleta.moonText)
                    .shadow(color: Paleta.night3.opacity(0.9), radius: 8, x: 0, y: 2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Button {
                    borrador = nombreGuardado
                    editando = true
                } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Paleta.sunInk)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Paleta.sun))
                }
                .buttonStyle(PulsarEscala())
                .destelloOcasional()
                .accessibilityLabel(L("mobile.change"))
            }
        }
        .accessibilityElement(children: .contain)
        .padding(.horizontal, 20)
        .padding(.top, regular ? 48 : 62)
        .frame(maxWidth: regular ? 520 : 260, alignment: .leading)
    }

    // MARK: Tarjetas de acceso

    /// Rebote elástico + chispas + sonido; después abre la sección (con Reducir movimiento, directo).
    private func ir(_ acceso: Acceso) {
        toques[acceso.rawValue, default: 0] += 1
        Sonidos.reproducir(.chispa)
        let destino = acceso.pestana
        let juego: Juego? = acceso == .mates ? .mates : (acceso == .comprension ? .comprension : nil)
        let abrir = {
            if let juego { rutaJuegos = [juego] }
            pestana = destino
        }
        // Se escucha el nombre (voz grabada) y luego se abre; sin clip, como antes.
        let clip = juego?.clipNombre ?? VozJuegos.clipPestana(destino) ?? ""
        VozJuegos.decirYLuego(clip) {
            if reducirMovimiento { abrir(); return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { abrir() }
        }
    }

    private func circuloAccion(_ acceso: Acceso, medida: CGFloat) -> some View {
        Image(systemName: acceso.simbolo)
            .font(.system(size: medida * 0.42, weight: .bold))
            .foregroundStyle(Color.white)
            .frame(width: medida, height: medida)
            .background(Circle().fill(Paleta.violet))
            .accessibilityHidden(true)
    }

    private func ilustracion(_ acceso: Acceso) -> some View {
        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                if acceso == .mates {
                    IlustracionMates()
                } else if acceso == .comprension {
                    IlustracionComprension()
                } else if let ui = Ilustraciones.imagen(acceso.imagen) {
                    Image(uiImage: ui).resizable().scaledToFill()
                } else {
                    Paleta.violetSoft
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .respirar(fase: Double(acceso.rawValue) * 0.7)
            .flotar(amplitud: 4, grados: 1.5, periodo: 2.6 + Double(acceso.rawValue) * 0.3, fase: Double(acceso.rawValue) * 0.4)
    }

    /// Claro: color propio de cada acceso. Noche: el mismo tinte violeta para las tres y el color
    /// del acceso solo en el borde fino.
    @ViewBuilder
    private func fondoTarjeta(_ acceso: Acceso, radio: CGFloat) -> some View {
        let forma = RoundedRectangle(cornerRadius: radio, style: .continuous)
        if esquema == .dark {
            forma.fill(Paleta.night2.opacity(0.35))
                .overlay(forma.strokeBorder(acceso.acento.opacity(0.8), lineWidth: 1))
        } else {
            forma.fill(acceso.fondo)
        }
    }

    /// Tarjeta ancha: ilustración a la izquierda, título y botón de acción.
    private func tarjetaAncha(_ acceso: Acceso, altura: CGFloat = 136) -> some View {
        Button { ir(acceso) } label: {
            HStack(spacing: 16) {
                ilustracion(acceso).frame(width: altura - 24)
                Text(verbatim: L(acceso.clave))
                    .font(.baloo(altura > 180 ? 40 : 30, .negrita, relativoA: .title))
                    .foregroundStyle(Paleta.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                circuloAccion(acceso, medida: altura > 180 ? 68 : 56)
            }
            .padding(12)
            .frame(maxWidth: .infinity)
            .background(fondoTarjeta(acceso, radio: 30))
            .overlay { RafagaEstrellas(disparo: toques[acceso.rawValue, default: 0]).frame(width: 220, height: 220) }
            .shadow(color: Paleta.ink.opacity(0.14), radius: 12, x: 0, y: 8)
        }
        .buttonStyle(PulsarEscala())
        .rebotar(disparo: toques[acceso.rawValue, default: 0], fuerza: 0.06)
        .accessibilityLabel(L(acceso.clave))
        .entradaEnCascada(orden: acceso.rawValue + 1)
    }

    /// Tarjeta cuadrada: ilustración arriba, título y botón de acción abajo.
    private func tarjetaCuadrada(_ acceso: Acceso) -> some View {
        Button { ir(acceso) } label: {
            VStack(spacing: 10) {
                ilustracion(acceso)
                HStack(spacing: 8) {
                    Text(verbatim: L(acceso.clave))
                        .font(.baloo(regular ? 26 : 22, .negrita, relativoA: .title2))
                        .foregroundStyle(Paleta.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                    circuloAccion(acceso, medida: 44)
                }
                .padding(.horizontal, 4)
            }
            .padding(10)
            .frame(maxWidth: .infinity)
            .background(fondoTarjeta(acceso, radio: 28))
            .overlay { RafagaEstrellas(disparo: toques[acceso.rawValue, default: 0]).frame(width: 220, height: 220) }
            .shadow(color: Paleta.ink.opacity(0.14), radius: 12, x: 0, y: 8)
        }
        .buttonStyle(PulsarEscala())
        .rebotar(disparo: toques[acceso.rawValue, default: 0], fuerza: 0.06)
        .accessibilityLabel(L(acceso.clave))
        .entradaEnCascada(orden: acceso.rawValue + 1)
    }

    // MARK: Mis dibujos

    /// Los dibujos guardados (PNG) viven en Documents/Dibujos; el módulo Dibujo los escribirá ahí.
    private static func buscarDibujos() -> [URL] {
        guard let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return [] }
        let carpeta = base.appendingPathComponent("Dibujos", isDirectory: true)
        let archivos = (try? FileManager.default.contentsOfDirectory(at: carpeta, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        return archivos.filter { $0.pathExtension.lowercased() == "png" }
            .sorted { ($0.lastPathComponent) > ($1.lastPathComponent) }
            .prefix(8).map { $0 }
    }

    private var filaDibujos: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: L("library.drawings"))
                .font(.baloo(22, .semi, relativoA: .title3))
                .foregroundStyle(Paleta.ink)
                .accessibilityAddTraits(.isHeader)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(dibujos, id: \.self) { url in
                        Button { ir(.dibujo) } label: {
                            Group {
                                if let ui = UIImage(contentsOfFile: url.path) {
                                    Image(uiImage: ui).resizable().scaledToFill()
                                } else {
                                    Paleta.mintSoft
                                }
                            }
                            .frame(width: 96, height: 96)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Paleta.line, lineWidth: 2))
                        }
                        .buttonStyle(PulsarEscala())
                        .accessibilityLabel(L("library.drawings"))
                    }
                }
            }
        }
    }

    /// "Hora de dormir": abre los sonidos para dormir. Tarjeta de noche con luna; si ya suena, lo dice.
    private var tarjetaDormir: some View {
        Button {
            Sonidos.tocar(.chispa)
            dormirAbierto = true
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "moon.zzz.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(Paleta.sun)
                    .frame(width: 56, height: 56)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: L("dormir.titulo"))
                        .font(.baloo(22, .negrita, relativoA: .headline))
                        .foregroundStyle(Paleta.moonText)
                    Text(verbatim: motorDormir.sonando ? (motorDormir.sonido?.nombre ?? "") + " · " + L("dormir.sonando") : L("dormir.abrir"))
                        .font(.nunito(15, .semi, relativoA: .subheadline))
                        .foregroundStyle(Paleta.moonMuted)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: motorDormir.sonando ? "speaker.wave.2.fill" : "play.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Paleta.sunInk)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(Paleta.sun))
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Paleta.night))
        }
        .buttonStyle(PulsarEscala(sonido: nil))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(L("dormir.titulo"))
        .accessibilityValue(motorDormir.sonando ? L("dormir.sonando") : "")
    }

    private func tarjetaSigueLeyendo(_ cuento: Cuento, pagina: Int) -> some View {
        let total = cuento.paginas.count
        let bloqueado = !acceso.cuentoAbierto(cuento.id)
        return Button {
            if bloqueado { EstadoAcceso.tocarBloqueado(); return }
            ruta.append(cuento.id)
        } label: {
            HStack(spacing: 14) {
                if let portada = Ilustraciones.imagen(cuento.portada) {
                    Image(uiImage: portada)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 52, height: 78)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                } else {
                    // Plan B (ILUSTRACION-PENDIENTE): solo si falta la portada; hoy todas existen.
                    PortadaRespaldo(titulo: cuento.titulo[idioma], colorHex: cuento.color, temas: cuento.temas, conTitulo: false)
                        .frame(width: 52, height: 78)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: L("continue.title"))
                        .font(.nunito(13, .extra, relativoA: .caption))
                        .textCase(.uppercase)
                        .foregroundStyle(Paleta.violetInk)
                    Text(verbatim: cuento.titulo[idioma])
                        .font(.baloo(20, .semi, relativoA: .headline))
                        .foregroundStyle(Paleta.ink)
                        .lineLimit(1)
                    ZStack(alignment: .leading) {
                        Capsule().fill(Paleta.violetSoft)
                        Capsule().fill(Paleta.violet)
                            .frame(width: 160 * CGFloat(pagina + 1) / CGFloat(total))
                    }
                    .frame(width: 160, height: 8)
                    .accessibilityHidden(true)
                }
                Spacer(minLength: 0)
                Image(systemName: "play.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Color.white)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(Paleta.violet))
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Paleta.surface))
            .shadow(color: Paleta.ink.opacity(0.18), radius: 14, x: 0, y: 8)
        }
        .candado(bloqueado, etiqueta: EstadoAcceso.etiquetaBloqueado)
        .buttonStyle(PulsarEscala())
        .accessibilityLabel(
            L("continue.title") + ": " + cuento.titulo[idioma] + ". "
                + L("continue.page").replacingOccurrences(of: "{a}", with: String(pagina + 1)).replacingOccurrences(of: "{b}", with: String(total))
        )
    }
}

