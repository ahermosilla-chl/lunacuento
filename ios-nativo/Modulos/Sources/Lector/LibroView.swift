import SwiftUI
import Contenido
import Diseno

/// El libro: tapa que se abre, doble página (iPad horizontal) o página única, y hoja que sigue al dedo
/// con ancla en el lomo. Con "Reducir movimiento" no hay giros: la página cambia directo.
struct LibroView: View {
    let cuento: Cuento
    let nombre: String
    let idioma: Idioma
    let dormir: Bool
    let resaltado: NSRange?
    let conApertura: Bool
    @Binding var estado: EstadoLibro
    @Binding var solicitud: Direccion?
    let alCambiar: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var abierto: Bool
    @State private var progreso: Double = 0
    @State private var direccion: Direccion?
    @State private var girando = false

    init(cuento: Cuento, nombre: String, idioma: Idioma, dormir: Bool, resaltado: NSRange?, conApertura: Bool,
         estado: Binding<EstadoLibro>, solicitud: Binding<Direccion?>, alCambiar: @escaping () -> Void) {
        self.cuento = cuento
        self.nombre = nombre
        self.idioma = idioma
        self.dormir = dormir
        self.resaltado = resaltado
        self.conApertura = conApertura
        self._estado = estado
        self._solicitud = solicitud
        self.alCambiar = alCambiar
        self._abierto = State(initialValue: !conApertura)
    }

    private var estilo: EstiloPagina { EstiloPagina(dormir: dormir) }
    private let borde: CGFloat = 16

    var body: some View {
        GeometryReader { geo in
            let doble = UIDevice.current.userInterfaceIdiom == .pad && geo.size.width > geo.size.height && geo.size.width >= 700
            let tam = tamanoLibro(geo.size, doble: doble)
            let pw = doble ? (tam.width - borde * 2) / 2 : tam.width - borde * 2
            let ph = tam.height - borde * 2
            libro(doble: doble, tam: tam, pw: pw, ph: ph)
                .frame(width: tam.width, height: tam.height)
                .contentShape(Rectangle())
                .onTapGesture(count: 1, coordinateSpace: .local) { punto in
                    tocar(en: punto, ancho: tam.width)
                }
                .gesture(arrastre(ancho: pw))
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .onAppear {
            guard !abierto else { return }
            if reducir {
                abierto = true
                Sonidos.reproducir(.open)
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                    Sonidos.reproducir(.open)
                    withAnimation(.easeInOut(duration: 1.3)) { abierto = true }
                }
            }
        }
        .onChange(of: solicitud) { _, nueva in
            guard let pedida = nueva else { return }
            solicitud = nil
            if abierto, !girando, let paso = EntradaPagina.paso(pedida, estado: estado, reducirMovimiento: reducir) { completar(paso.direccion) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(personalizar(cuento.paginas[min(estado.indice, cuento.paginas.count - 1)].texto[idioma], nombre: nombre))
        .accessibilityAdjustableAction { sentido in
            switch sentido {
            case .increment: if abierto, !girando, estado.puedeAvanzar { completar(.adelante) }
            case .decrement: if abierto, !girando, estado.puedeRetroceder { completar(.atras) }
            @unknown default: break
            }
        }
    }

    // MARK: Tamaños

    private func tamanoLibro(_ disponible: CGSize, doble: Bool) -> CGSize {
        let ratio: CGFloat = doble ? 1.62 : 0.74
        let maxW = disponible.width - 8
        let maxH = disponible.height - 18
        var w = doble ? maxW : maxH * ratio
        var h = doble ? w / ratio : maxH
        if doble, h > maxH { h = maxH; w = h * ratio }
        if !doble, w > maxW { w = maxW; h = w / ratio }
        return CGSize(width: w, height: h)
    }

    // MARK: Libro

    private func libro(doble: Bool, tam: CGSize, pw: CGFloat, ph: CGFloat) -> some View {
        let giro = direccion != nil
        let anchoPaginas = doble ? pw * 2 : pw
        return ZStack {
            // Grosor de la tapa dura (losa más oscura debajo)
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(hexTexto: cuento.color))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.black.opacity(0.35)))
                .frame(width: tam.width, height: tam.height)
                .offset(y: 8)
                .shadow(color: .black.opacity(0.4), radius: 18, x: 0, y: 14)
            // Tapa dura visible alrededor de las páginas
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(hexTexto: cuento.color))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.white.opacity(0.22), lineWidth: 1.5))
                .frame(width: tam.width, height: tam.height)
            cantoHojas(doble: doble, ancho: anchoPaginas, alto: ph)
            ZStack {
                if doble {
                    paginasDobles(giro: giro, pw: pw, ph: ph)
                } else {
                    paginasUnicas(giro: giro, pw: pw, ph: ph)
                }
            }
            .frame(width: anchoPaginas, height: ph)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            if abierto, progreso == 0, estado.puedeAvanzar, !estado.esFinal {
                EsquinaPagina(dormir: dormir)
                    .frame(width: pw, height: ph)
                    .offset(x: doble ? pw / 2 : 0)
            }
            if !reducir || !abierto {
                cubierta(tam: tam)
            }
        }
    }

    // Doble página: izquierda ilustración, derecha texto; la hoja es la página derecha (o la izquierda al volver).
    @ViewBuilder
    private func paginasDobles(giro: Bool, pw: CGFloat, ph: CGFloat) -> some View {
        let i = estado.indice
        let izq = direccion == .atras ? i - 1 : i
        let der = direccion == .adelante ? i + 1 : i
        HStack(spacing: 0) {
            ladoIzquierdo(izq).frame(width: pw, height: ph)
            ladoDerecho(der).frame(width: pw, height: ph)
        }
        lomoDoble(ph: ph)
        if let d = direccion, !reducir {
            if d == .adelante {
                HojaGiratoria(
                    angulo: -180 * progreso, ancla: .leading, ocultarDorso: false,
                    frente: ladoDerecho(i).overlay(Color.black.opacity(sombraHoja)),
                    dorso: ladoIzquierdo(i + 1)
                )
                .frame(width: pw, height: ph)
                .shadow(color: .black.opacity(0.3 * sombraHoja * 3), radius: 10, x: -4, y: 0)
                .offset(x: pw / 2)
            } else {
                HojaGiratoria(
                    angulo: 180 * progreso, ancla: .trailing, ocultarDorso: false,
                    frente: ladoIzquierdo(i).overlay(Color.black.opacity(sombraHoja)),
                    dorso: ladoDerecho(i - 1)
                )
                .frame(width: pw, height: ph)
                .shadow(color: .black.opacity(0.3 * sombraHoja * 3), radius: 10, x: 4, y: 0)
                .offset(x: -pw / 2)
            }
        }
    }

    // Página única: la hoja gira sobre el lomo izquierdo hasta quedar de canto.
    @ViewBuilder
    private func paginasUnicas(giro: Bool, pw: CGFloat, ph: CGFloat) -> some View {
        let i = estado.indice
        let base = direccion == .adelante ? i + 1 : i
        unica(base).frame(width: pw, height: ph)
        lomoUnico(pw: pw, ph: ph)
        if let d = direccion, !reducir {
            if d == .adelante {
                HojaGiratoria(
                    angulo: -90 * progreso, ancla: .leading, ocultarDorso: true,
                    frente: unica(i).overlay(Color.black.opacity(sombraHoja)), dorso: Color.clear
                )
                .frame(width: pw, height: ph)
                .shadow(color: .black.opacity(0.3 * sombraHoja * 3), radius: 10, x: 6, y: 0)
            } else {
                HojaGiratoria(
                    angulo: -90 * (1 - progreso), ancla: .leading, ocultarDorso: true,
                    frente: unica(i - 1).overlay(Color.black.opacity(sombraHoja)), dorso: Color.clear
                )
                .frame(width: pw, height: ph)
                .shadow(color: .black.opacity(0.3 * sombraHoja * 3), radius: 10, x: 6, y: 0)
            }
        }
    }

    /// Canto de hojas apiladas: láminas que asoman por el borde derecho e inferior (y el izquierdo en doble página).
    private func cantoHojas(doble: Bool, ancho: CGFloat, alto: CGFloat) -> some View {
        ZStack {
            ForEach(Array((1...4).reversed()), id: \.self) { n in
                let extra = CGFloat(n) * 1.8
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(colorCanto(n))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.black.opacity(0.14), lineWidth: 0.6))
                    .frame(width: ancho + (doble ? extra * 2 : extra), height: alto + extra)
                    .offset(x: doble ? 0 : extra / 2, y: extra / 2)
            }
        }
        .allowsHitTesting(false)
    }

    /// Láminas del canto: cremas de día; en modo dormir, tonos oscuros y apagados (sin brillo).
    private func colorCanto(_ n: Int) -> Color {
        if dormir { return n % 2 == 0 ? Color(hexTexto: "#2A2128") : Color(hexTexto: "#33282F") }
        return n % 2 == 0 ? Paleta.edge : Paleta.paper
    }

    /// Lomo central de la doble página: línea y sombra a ambos lados.
    private func lomoDoble(ph: CGFloat) -> some View {
        ZStack {
            LinearGradient(colors: [.clear, .black.opacity(0.30), .clear], startPoint: .leading, endPoint: .trailing)
                .frame(width: 64, height: ph)
            Rectangle().fill(Color.black.opacity(0.4)).frame(width: 1.5, height: ph)
        }
        .allowsHitTesting(false)
    }

    /// Lomo de la página única: sombra pegada al borde izquierdo.
    private func lomoUnico(pw: CGFloat, ph: CGFloat) -> some View {
        ZStack(alignment: .leading) {
            LinearGradient(colors: [.black.opacity(0.32), .clear], startPoint: .leading, endPoint: .trailing)
                .frame(width: 36, height: ph)
            Rectangle().fill(Color.black.opacity(0.4)).frame(width: 2, height: ph)
        }
        .frame(width: pw, height: ph, alignment: .leading)
        .allowsHitTesting(false)
    }

    /// Sombra dinámica: crece con el avance de la hoja (máx. cerca de la mitad del giro).
    private var sombraHoja: Double {
        0.3 * min(progreso, 1 - progreso) * 2
    }

    @ViewBuilder
    private func ladoIzquierdo(_ i: Int) -> some View {
        if i >= 0 && i < cuento.paginas.count {
            PaginaIlustracion(nombre: Ilustraciones.nombrePagina(cuento.paginas[i].imagen, portada: cuento.portada), estilo: estilo,
                              escena: cuento.paginas[i].escena, color: cuento.color)
        } else {
            PapelVacio(estilo: estilo)
        }
    }

    @ViewBuilder
    private func ladoDerecho(_ i: Int) -> some View {
        if i >= 0 && i < cuento.paginas.count {
            PaginaTexto(
                texto: personalizar(cuento.paginas[i].texto[idioma], nombre: nombre),
                numero: i + 1,
                tamano: 25,
                estilo: estilo,
                resaltado: i == estado.indice && direccion == nil ? resaltado : nil
            )
        } else {
            PapelVacio(estilo: estilo)
        }
    }

    @ViewBuilder
    private func unica(_ i: Int) -> some View {
        if i >= 0 && i < cuento.paginas.count {
            PaginaUnica(
                cuento: cuento, indice: i, nombre: nombre, idioma: idioma, estilo: estilo,
                resaltado: i == estado.indice && direccion == nil ? resaltado : nil
            )
        } else {
            PapelVacio(estilo: estilo)
        }
    }

    // MARK: Tapa

    private func cubierta(tam: CGSize) -> some View {
        HojaGiratoria(
            angulo: abierto ? -180 : 0, ancla: .leading, ocultarDorso: true,
            frente: tapaFrente(tam: tam), dorso: Color.clear
        )
        .frame(width: tam.width, height: tam.height)
        .allowsHitTesting(false)
    }

    private func tapaFrente(tam: CGSize) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(hexTexto: cuento.color))
            if let portada = Ilustraciones.imagen(cuento.portada) {
                Image(uiImage: portada)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .padding(tam.height * 0.07)
            } else {
                // Plan B (ILUSTRACION-PENDIENTE): tapa de respaldo solo si falta la portada.
                PortadaRespaldo(titulo: cuento.titulo[idioma], colorHex: cuento.color, temas: cuento.temas)
                    .aspectRatio(2.0 / 3.0, contentMode: .fit)
                    .padding(tam.height * 0.07)
            }
        }
    }

    // MARK: Gestos

    private func avance(_ dx: CGFloat, _ d: Direccion) -> CGFloat {
        d == .adelante ? min(dx, 0) : max(dx, 0)
    }

    private func arrastre(ancho: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { valor in
                guard abierto, !girando, !reducir else { return }
                let dx = valor.translation.width
                if direccion == nil {
                    guard let d = GestoPagina.direccion(desplazamiento: dx), estado.puede(d) else { return }
                    direccion = d
                }
                guard let d = direccion else { return }
                progreso = Double(GestoPagina.progreso(desplazamiento: avance(dx, d), ancho: ancho))
            }
            .onEnded { valor in
                guard abierto, !girando else { return }
                let dx = valor.translation.width
                guard let d = direccion ?? GestoPagina.direccion(desplazamiento: dx), estado.puede(d) else {
                    direccion = nil
                    return
                }
                let decision = GestoPagina.decidir(
                    desplazamiento: avance(dx, d),
                    velocidad: valor.velocity.width,
                    ancho: ancho
                )
                if decision == .completar {
                    completar(d)
                } else if reducir {
                    direccion = nil
                } else {
                    cancelar()
                }
            }
    }

    private func tocar(en punto: CGPoint, ancho: CGFloat) {
        guard abierto, !girando else { return }
        if let paso = EntradaPagina.toque(x: punto.x, ancho: ancho, estado: estado, reducirMovimiento: reducir) {
            completar(paso.direccion)
        }
    }

    private func completar(_ d: Direccion) {
        guard estado.puede(d) else { return }
        direccion = d
        Sonidos.reproducir(.page)
        if reducir {
            confirmar(d)
            return
        }
        girando = true
        withAnimation(.spring(response: 0.5, dampingFraction: 0.85), completionCriteria: .logicallyComplete) {
            progreso = 1
        } completion: {
            confirmar(d)
        }
    }

    private func confirmar(_ d: Direccion) {
        var transaccion = Transaction()
        transaccion.disablesAnimations = true
        withTransaction(transaccion) {
            if d == .adelante { estado.avanzar() } else { estado.retroceder() }
            progreso = 0
            direccion = nil
            girando = false
        }
        alCambiar()
    }

    private func cancelar() {
        girando = true
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8), completionCriteria: .logicallyComplete) {
            progreso = 0
        } completion: {
            direccion = nil
            girando = false
        }
    }
}
