import Juegos
import SwiftUI
import Contenido
import Diseno

/// Tablero de juego: tablero arriba, bandeja de piezas debajo. Se arrastra con el dedo o el Apple Pencil.
struct TableroPuzzleView: View {
    @StateObject private var modelo: ModeloTablero
    @Environment(\.dismiss) private var cerrar
    @Environment(\.accessibilityReduceMotion) private var reducir
    @AppStorage("puzzle.guia") private var guia = false
    @State private var preguntaReinicio = false

    private let idioma = Idioma.actual

    init(imagen: ImagenPuzzle, dificultad: Dificultad, colocadasDemo: Int = 0) {
        _modelo = StateObject(wrappedValue: ModeloTablero(imagen: imagen, dificultad: dificultad, colocadasDemo: colocadasDemo))
    }

    var body: some View {
        VStack(spacing: 0) {
            cabecera
            GeometryReader { geo in mundo(geo.size) }
                .manitoGuia(.arrastrar(desde: UnitPoint(x: 0.5, y: 0.86), hasta: UnitPoint(x: 0.5, y: 0.35)),
                            clave: "puzzle", activa: !modelo.celebrando)
                .accessibilityElement(children: .contain)
                .accessibilityLabel(sustituir(L("puzzle.tablero"), ["t": modelo.imagen.titulo[idioma]]))
            barraInferior
        }
        .background(FondoDecorado(.puzzle))
        .overlay { if modelo.celebrando { celebracion } }
        .onAppear { PausaDormir.pausarSiSuena(); VozJuegos.decir(VozJuegos.instruccionPuzzle) }
        .toolbar(.hidden, for: .navigationBar)
        .confirmationDialog(L("puzzle.reiniciarPregunta"), isPresented: $preguntaReinicio, titleVisibility: .visible) {
            Button(L("puzzle.reiniciar"), role: .destructive) { withAnimation(movimiento) { modelo.reiniciar() } }
            Button(L("puzzle.cancelar"), role: .cancel) {}
        }
        .onDisappear { modelo.guardar() }
    }

    private var movimiento: Animation? { reducir ? nil : .snappy(duration: 0.3) }

    // MARK: Cabecera y barra

    private var cabecera: some View {
        HStack(spacing: 12) {
            Button { cerrar() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .bold))
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(Paleta.violetSoft))
                    .foregroundStyle(Paleta.violetInk)
            }
            .buttonStyle(PulsarEscala())
            .accessibilityLabel(L("puzzle.cerrar"))

            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: modelo.imagen.titulo[idioma])
                    .font(.baloo(20, .semi, relativoA: .title3))
                    .foregroundStyle(Paleta.ink)
                    .lineLimit(1)
                Text(verbatim: sustituir(L("puzzle.progreso"), ["c": "\(modelo.estado.colocadas)", "n": "\(modelo.estado.total)"]))
                    .font(.nunito(14, .negrita, relativoA: .subheadline))
                    .foregroundStyle(Paleta.muted)
                    .accessibilityLabel(sustituir(L("puzzle.progreso"), ["c": "\(modelo.estado.colocadas)", "n": "\(modelo.estado.total)"]))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private var barraInferior: some View {
        HStack(spacing: 8) {
            boton(L("puzzle.pista"), icono: "lightbulb", activo: modelo.pista != nil) { modelo.pedirPista() }
                .accessibilityHint(L("puzzle.pistaAyuda"))
            boton(L("puzzle.guia"), icono: guia ? "eye.fill" : "eye", activo: guia) { guia.toggle() }
                .accessibilityAddTraits(guia ? .isSelected : [])
            boton(L("puzzle.bordes"), icono: "square.dashed", activo: modelo.bordesPrimero) {
                withAnimation(movimiento) { modelo.alternarBordesPrimero() }
            }
            .accessibilityAddTraits(modelo.bordesPrimero ? .isSelected : [])
            boton(L("puzzle.reiniciar"), icono: "arrow.counterclockwise", activo: false) { preguntaReinicio = true }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private func boton(_ titulo: String, icono: String, activo: Bool, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            VStack(spacing: 2) {
                Image(systemName: icono).font(.system(size: 17, weight: .bold))
                Text(verbatim: titulo)
                    .font(.nunito(12, .negrita, relativoA: .caption))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(activo ? Paleta.violet : Paleta.violetSoft))
            .foregroundStyle(activo ? Color.white : Paleta.violetInk)
        }
        .buttonStyle(PulsarEscala())
    }

    // MARK: Mundo

    @ViewBuilder
    private func mundo(_ tam: CGSize) -> some View {
        let tamMundo = modelo.tamanoMundo
        let margen = GeometriaPuzzle.margen
        let lado = max(1, min(tam.width / (tamMundo.width + margen * 2), tam.height / (tamMundo.height + margen * 2)))
        let ox = (tam.width - tamMundo.width * lado) / 2
        let oy = (tam.height - tamMundo.height * lado) / 2

        ZStack(alignment: .topLeading) {
            tablero(lado: lado, ox: ox, oy: oy)
            if let imagen = modelo.uiImagen {
                ForEach(0 ..< modelo.estado.total, id: \.self) { i in
                    pieza(i, imagen: imagen, lado: lado, ox: ox, oy: oy)
                }
            }
        }
        .frame(width: tam.width, height: tam.height, alignment: .topLeading)
        .coordinateSpace(.named("mundo"))
        .onAppear { modelo.ajustarDisposicion(tam.width > tam.height ? .alLado : .debajo) }
        .onChange(of: tam.width > tam.height) { _, ancho in modelo.ajustarDisposicion(ancho ? .alLado : .debajo) }
    }

    private func tablero(lado: CGFloat, ox: CGFloat, oy: CGFloat) -> some View {
        let columnas = CGFloat(modelo.dificultad.columnas), filas = CGFloat(modelo.dificultad.filas)
        return ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Paleta.surface)
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Paleta.line, lineWidth: 2))
                .frame(width: columnas * lado, height: filas * lado)
                .offset(x: ox, y: oy)
            if guia, let imagen = modelo.uiImagen {
                Image(uiImage: imagen)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: columnas * lado, height: filas * lado)
                    .clipped()
                    .opacity(0.35)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .offset(x: ox, y: oy)
                ForEach(0 ..< modelo.estado.total, id: \.self) { i in
                    if !modelo.estado.encajadas[i] {
                        modelo.geometria
                            .camino(fila: modelo.estado.fila(de: i), columna: modelo.estado.columna(de: i),
                                    lado: lado, origen: CGPoint(x: ox, y: oy))
                            .stroke(Paleta.violetInk.opacity(0.75), lineWidth: 1.8)
                    }
                }
            }
            if let p = modelo.pista, !modelo.estado.encajadas[p] {
                huecoDePista(p, lado: lado, ox: ox, oy: oy)
            }
        }
        .accessibilityHidden(true)
    }

    /// Hueco de la pieza de la pista: relleno y contorno amarillos con pulso.
    private func huecoDePista(_ i: Int, lado: CGFloat, ox: CGFloat, oy: CGFloat) -> some View {
        let camino = modelo.geometria.camino(fila: modelo.estado.fila(de: i), columna: modelo.estado.columna(de: i),
                                             lado: lado, origen: CGPoint(x: ox, y: oy))
        return TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reducir)) { linea in
            let t = reducir ? 0 : linea.date.timeIntervalSinceReferenceDate
            let nivel = reducir ? 1 : 0.55 + 0.45 * sin(t * 5)
            ZStack {
                camino.fill(Paleta.sun.opacity(0.35 * nivel))
                camino.stroke(Paleta.sun, lineWidth: 4).opacity(nivel)
                camino.stroke(Paleta.sunInk.opacity(0.6), lineWidth: 1.2)
            }
        }
    }

    private func pieza(_ i: Int, imagen: UIImage, lado: CGFloat, ox: CGFloat, oy: CGFloat) -> some View {
        let estado = modelo.estado
        return PiezaArrastrable(
            modelo: modelo, indice: i, imagen: imagen, geometria: modelo.geometria,
            fila: estado.fila(de: i), columna: estado.columna(de: i), total: estado.total,
            posicion: estado.posiciones[i], encajada: estado.encajadas[i], resaltada: modelo.pista == i,
            lado: lado, ox: ox, oy: oy, reducir: reducir, celebrando: modelo.celebrando
        )
    }

    // MARK: Celebración

    private var celebracion: some View {
        TrofeoView(nombre: Self.nombreNino, otraVez: { withAnimation(movimiento) { modelo.reiniciar() } }, volver: { cerrar() })
            .transition(.opacity)
    }

    /// Nombre del niño (el que se guarda en el Inicio) o el de por defecto.
    static var nombreNino: String {
        let guardado = UserDefaults.standard.string(forKey: "nombre")?.trimmingCharacters(in: .whitespaces) ?? ""
        return guardado.isEmpty ? Biblioteca.catalogo.nombrePorDefecto[Idioma.actual] : guardado
    }
}

/// Una pieza que se arrastra. La posición del gesto vive en su propio `@State`: mientras el dedo
/// se mueve solo se redibuja esta pieza; el estado del puzzle se escribe una vez, al soltar.
private struct PiezaArrastrable: View {
    let modelo: ModeloTablero
    let indice: Int
    let imagen: UIImage
    let geometria: GeometriaPuzzle
    let fila: Int
    let columna: Int
    let total: Int
    let posicion: CGPoint
    let encajada: Bool
    let resaltada: Bool
    let lado: CGFloat
    let ox: CGFloat
    let oy: CGFloat
    let reducir: Bool
    /// Al ganar, las piezas del puzzle terminado dan un saltito escalonado.
    var celebrando = false

    @State private var salto = 0
    @State private var mano: CGSize = .zero
    @State private var activa = false
    @State private var encajes = 0

    var body: some View {
        let m = GeometriaPuzzle.margen * lado
        let cuadro = PiezaView.cuadro(lado: lado)
        PiezaView(imagen: imagen, geometria: geometria, fila: fila, columna: columna, lado: lado, elevada: activa, resaltada: resaltada)
            .temblar(fase: Double(indice % 7) * 0.13, activo: !encajada && !activa) // en la bandeja, casi imperceptible
            .rebotar(disparo: encajes, fuerza: 0.12)
            .overlay { RafagaEstrellas(disparo: encajes).frame(width: cuadro * 1.6, height: cuadro * 1.6) }
            .onChange(of: encajada) { _, ahora in if ahora { encajes += 1 } }
            .saltito(disparo: salto, altura: 10)
            .onChange(of: celebrando) { _, ahora in
                guard ahora else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15 + Double(indice) * 0.06) { salto += 1 }
            }
            .position(x: ox + posicion.x * lado - m + cuadro / 2, y: oy + posicion.y * lado - m + cuadro / 2)
            .offset(mano)
            .zIndex(encajada ? 0 : (activa ? 2 : 1))
            .animation(reducir ? nil : .snappy(duration: 0.18), value: encajada)
            .allowsHitTesting(!encajada)
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named("mundo"))
                    .onChanged { valor in
                        if !activa {
                            activa = true
                            modelo.levantar()
                        }
                        let punto = modelo.limitar(destino(valor.translation))
                        mano = CGSize(width: (punto.x - posicion.x) * lado, height: (punto.y - posicion.y) * lado)
                    }
                    .onEnded { valor in
                        let punto = destino(valor.translation)
                        mano = .zero
                        activa = false
                        modelo.soltar(indice, en: punto)
                    }
            )
            .accessibilityHidden(encajada)
            .accessibilityLabel(sustituir(L("puzzle.pieza"), ["i": "\(indice + 1)", "n": "\(total)"]))
            .accessibilityHint(L("puzzle.piezaAyuda"))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(named: Text(verbatim: L("puzzle.colocarAccion"))) { modelo.colocarDirecto(indice) }
    }

    private func destino(_ traslacion: CGSize) -> CGPoint {
        CGPoint(x: posicion.x + traslacion.width / lado, y: posicion.y + traslacion.height / lado)
    }
}
