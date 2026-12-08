import Combine
import SwiftUI
import Contenido
import Diseno

/// Pantalla del lector: barra superior, libro, controles, modo dormir con temporizador y pantalla final.
public struct LectorView: View {
    /// Cuento en pantalla: cambia solo en la noche de cuentos (pasa al siguiente).
    @State private var cuento: Cuento
    let nombre: String
    private let nocheInicial: Bool
    let conApertura: Bool

    @Environment(\.dismiss) private var cerrar
    @Environment(\.horizontalSizeClass) private var claseAncho
    @StateObject private var narrador = NarradorVoz()
    @State private var estado: EstadoLibro
    @State private var solicitud: Direccion?
    @State private var escuchando = false
    @State private var rafaga = 0
    @State private var dormir: Bool
    @State private var temporizador: TemporizadorDormir?
    @State private var buenasNoches: Bool
    /// Noche de cuentos: al terminar un cuento en modo dormir sigue el siguiente (bucle).
    @State private var noche = false
    @State private var brilloOriginal: CGFloat?
    @FocusState private var foco: Bool

    private let idioma = Idioma.actual
    private let reloj = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    public init(cuento: Cuento, nombre: String, paginaInicial: Int = 0, dormirInicial: Bool = false,
                conApertura: Bool = true, buenasNochesInicial: Bool = false, nocheInicial: Bool = false) {
        self._cuento = State(initialValue: cuento)
        self.nocheInicial = nocheInicial
        self.nombre = nombre
        self.conApertura = conApertura
        self._estado = State(initialValue: EstadoLibro(total: cuento.paginas.count, indice: paginaInicial))
        self._dormir = State(initialValue: dormirInicial)
        self._buenasNoches = State(initialValue: buenasNochesInicial)
    }

    private var compacto: Bool { claseAncho == .compact }

    public var body: some View {
        ZStack {
            fondo.ignoresSafeArea()
            if estado.esFinal {
                pantallaFinal
            } else {
                VStack(spacing: 0) {
                    barraSuperior
                    LibroView(
                        cuento: cuento, nombre: nombre, idioma: idioma, dormir: dormir,
                        resaltado: escuchando ? narrador.rango : nil, conApertura: conApertura,
                        estado: $estado, solicitud: $solicitud, alCambiar: alCambiarPagina
                    )
                    .id(cuento.id) // el siguiente cuento de la noche entra con su propia apertura
                    .padding(.horizontal, 8)
                    controles
                }
            }
            if buenasNoches {
                pantallaBuenasNoches
                    .transition(.opacity)
            }
        }
        .overlay { RafagaEstrellas(disparo: rafaga) }
        .focusable()
        .focused($foco)
        .focusEffectDisabled()
        .onKeyPress(phases: .down) { tecla in
            guard let d = Direccion(tecla: tecla.key) else { return .ignored }
            pedir(d)
            return .handled
        }
        .onReceive(reloj) { ahora in
            guard let t = temporizador else { return }
            if t.haTerminado(ahora: ahora) { terminarNoche(); return }
            // Último minuto: la música y la voz bajan poco a poco.
            let v = t.volumen(ahora: ahora)
            if v < 1 {
                MusicaFondo.atenuar(v, duracion: 0.9)
                narrador.volumen = v
            }
        }
        .onChange(of: dormir) { _, activo in
            UIApplication.shared.isIdleTimerDisabled = activo || noche
            atenuarBrillo(activo)
            if !activo {
                temporizador = nil
                terminarModoNoche()
                MusicaFondo.atenuar(1)
                narrador.volumen = 1
            }
            MusicaFondo.modoDormir(activo) // más lenta y más baja
            if !activo { temporizador = nil }
            if escuchando { leer() }
        }
        .onChange(of: estado.indice) { _, nuevo in
            let almacen = AlmacenProgreso()
            if nuevo >= cuento.paginas.count {
                if !noche { // de noche no hay fanfarria: solo sigue el próximo cuento
                    Sonidos.reproducir(.celebrate)
                    rafaga += 1
                }
                almacen.terminar(cuento: cuento.id)
            } else {
                almacen.guardar(cuento: cuento.id, pagina: nuevo)
            }
        }
        .onAppear {
            foco = true
            UIApplication.shared.isIdleTimerDisabled = dormir
            atenuarBrillo(dormir)
            MusicaFondo.lector(true) // bucle de cuentos (en modo dormir, la sintetizada suave)
            MusicaFondo.modoDormir(dormir)
            if estado.indice < cuento.paginas.count {
                AlmacenProgreso().guardar(cuento: cuento.id, pagina: estado.indice)
            }
            narrador.alTerminar = {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                    if escuchando { solicitud = .adelante }
                }
            }
            if nocheInicial { iniciarNoche() }
        }
        .onDisappear {
            narrador.detener()
            terminarModoNoche()
            atenuarBrillo(false)
            MusicaFondo.atenuar(1)
            MusicaFondo.lector(false)
            MusicaFondo.modoDormir(false)
            MusicaFondo.ducking(false)
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    // MARK: Fondo

    @ViewBuilder
    private var fondo: some View {
        if dormir {
            Paleta.night3
        } else {
            ZStack {
                CieloNocturno(enfoqueX: 0.5)
                Paleta.night3.opacity(0.7)
            }
        }
    }

    // MARK: Barra superior

    /// iPad: una fila. iPhone: botones arriba y el título debajo, para que nada se aplaste.
    /// Si los botones no caben con texto (iPhone chico o letra grande), quedan solo con ícono.
    private var barraSuperior: some View {
        Group {
            if compacto {
                VStack(spacing: 6) {
                    ViewThatFits(in: .horizontal) {
                        filaBotones(conTexto: true)
                        filaBotones(conTexto: false)
                    }
                    tituloCuento
                }
            } else {
                HStack(spacing: 12) {
                    botonVolver(conTexto: true)
                    tituloCuento
                    iconosBarra
                    menuDormir(conTexto: true)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private func filaBotones(conTexto: Bool) -> some View {
        HStack(spacing: 10) {
            botonVolver(conTexto: conTexto)
            Spacer(minLength: 0)
            iconosBarra
            menuDormir(conTexto: conTexto)
        }
    }

    private var iconosBarra: some View {
        HStack(spacing: 10) {
            BotonMusica(etiquetaActiva: L("musica.activada"), etiquetaApagada: L("musica.apagada"))
            MenuPistas(enLector: true) // elegir pista (también en la noche de cuentos)
            BotonSonido(etiquetaActivo: L("sonido.activado"), etiquetaApagado: L("sonido.apagado"))
        }
    }

    private var tituloCuento: some View {
        Text(verbatim: cuento.titulo[idioma])
            .font(.baloo(compacto ? 20 : 24, .semi, relativoA: .title3))
            .foregroundStyle(Paleta.moonText)
            .lineLimit(compacto ? 2 : 1)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity)
            .accessibilityAddTraits(.isHeader)
    }

    private func botonVolver(conTexto: Bool) -> some View {
        Button {
            cerrar()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "chevron.left").font(.system(size: 15, weight: .bold))
                if conTexto {
                    Text(verbatim: L("nav.stories")).font(.nunito(16, .extra, relativoA: .callout))
                        .lineLimit(1).fixedSize()
                }
            }
            .foregroundStyle(Paleta.violetInk)
            .padding(.horizontal, conTexto ? 16 : 0)
            .frame(minWidth: 48, minHeight: 48)
            .background(Capsule().fill(Color.white))
        }
        .buttonStyle(PulsarEscala())
        .accessibilityLabel(L("reader.toLibrary"))
    }

    private func menuDormir(conTexto: Bool) -> some View {
        Menu {
            Button(L("reader.timerMin").replacingOccurrences(of: "{m}", with: "10")) { activarDormir(.minutos10) }
            Button(L("reader.timerMin").replacingOccurrences(of: "{m}", with: "20")) { activarDormir(.minutos20) }
            Button(L("reader.timerMin").replacingOccurrences(of: "{m}", with: "60")) { activarDormir(.minutos60) }
            Button(L("reader.timerAllNight")) { activarDormir(.todaLaNoche) }
            Divider()
            Button {
                iniciarNoche()
            } label: {
                Label(L("reader.storyNight"), systemImage: "moon.stars.fill")
            }
            if dormir {
                Button(L("reader.sleepOn"), role: .destructive) { dormir = false }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: dormir ? "moon.zzz.fill" : "moon.fill").font(.system(size: 15, weight: .bold))
                if conTexto {
                    Text(verbatim: L("reader.sleepShort")).font(.nunito(16, .extra, relativoA: .callout))
                        .lineLimit(1).fixedSize()
                }
            }
            .foregroundStyle(dormir ? Paleta.sunInk : Paleta.moonText)
            .padding(.horizontal, conTexto ? 16 : 0)
            .frame(minWidth: 48, minHeight: 48)
            .background(Capsule().fill(dormir ? Paleta.sun : Paleta.night2))
        }
        .accessibilityLabel(L("reader.sleep"))
    }

    // MARK: Controles

    private var controles: some View {
        VStack(spacing: 10) {
            if compacto { puntos }
            HStack(spacing: 16) {
                botonCirculo("chevron.left", etiqueta: L("reader.prevPage"), fondo: Color.white, tinta: Paleta.violetInk, activo: estado.puedeRetroceder) {
                    pedir(.atras)
                }
                Spacer(minLength: 0)
                Button {
                    alternarEscuchar()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: escuchando ? "pause.fill" : "play.fill").font(.system(size: 16, weight: .bold))
                        Text(verbatim: escuchando ? L("reader.pause") : L("reader.listen"))
                            .font(.baloo(20, .semi, relativoA: .headline))
                    }
                    .foregroundStyle(Paleta.sunInk)
                    .padding(.horizontal, 26)
                    .frame(minHeight: 56)
                    .background(Capsule().fill(Paleta.sun))
                }
                .buttonStyle(PulsarEscala())
                if !compacto { puntos }
                Spacer(minLength: 0)
                botonCirculo("chevron.right", etiqueta: L("reader.nextPage"), fondo: Paleta.sun, tinta: Paleta.sunInk, activo: estado.puedeAvanzar) {
                    pedir(.adelante)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 14)
    }

    private func botonCirculo(_ icono: String, etiqueta: String, fondo: Color, tinta: Color, activo: Bool, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            Image(systemName: icono)
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(tinta)
                .frame(width: 56, height: 56)
                .background(Circle().fill(fondo))
        }
        .buttonStyle(PulsarEscala())
        .opacity(activo ? 1 : 0.4)
        .disabled(!activo)
        .accessibilityLabel(etiqueta)
    }

    private var puntos: some View {
        HStack(spacing: 8) {
            ForEach(0..<cuento.paginas.count, id: \.self) { n in
                Circle()
                    .fill(n == estado.indice ? Paleta.sun : Paleta.moonMuted.opacity(0.55))
                    .frame(width: n == estado.indice ? 14 : 10, height: n == estado.indice ? 14 : 10)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            L("reader.pageOf")
                .replacingOccurrences(of: "{a}", with: String(min(estado.indice + 1, cuento.paginas.count)))
                .replacingOccurrences(of: "{b}", with: String(cuento.paginas.count))
        )
    }

    // MARK: Pantallas

    private var pantallaFinal: some View {
        VStack(spacing: 24) {
            Spacer()
            Text(verbatim: L("reader.endMsg").replacingOccurrences(of: "{n}", with: nombre))
                .font(.baloo(compacto ? 34 : 46, .negrita, relativoA: .largeTitle))
                .foregroundStyle(Paleta.moonText)
                .multilineTextAlignment(.center)
            BotonPildora(L("reader.again")) {
                estado.reiniciar()
                AlmacenProgreso().guardar(cuento: cuento.id, pagina: 0)
            }
            Button {
                cerrar()
            } label: {
                Text(verbatim: L("reader.toLibrary"))
                    .font(.baloo(18, .semi, relativoA: .headline))
                    .foregroundStyle(Paleta.moonText)
                    .padding(.horizontal, 24)
                    .frame(minHeight: 52)
                    .overlay(Capsule().strokeBorder(Paleta.moonMuted, lineWidth: 2))
            }
            .buttonStyle(PulsarEscala())
            Spacer()
        }
        .padding(24)
    }

    private var pantallaBuenasNoches: some View {
        ZStack {
            Paleta.night3.ignoresSafeArea()
            VStack(spacing: 18) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(Paleta.sun)
                    .accessibilityHidden(true)
                Text(verbatim: L("reader.goodnight") + ", " + nombre)
                    .font(.baloo(compacto ? 38 : 54, .negrita, relativoA: .largeTitle))
                    .foregroundStyle(Paleta.moonText)
                    .multilineTextAlignment(.center)
                Text(verbatim: L("reader.tapBack"))
                    .font(.nunito(17, .semi, relativoA: .body))
                    .foregroundStyle(Paleta.moonMuted)
            }
            .padding(24)
        }
        .contentShape(Rectangle())
        .onTapGesture { cerrar() }
        .accessibilityAddTraits(.isButton)
    }

    // MARK: Acciones

    private func pedir(_ direccion: Direccion) {
        if estado.puede(direccion) { solicitud = direccion }
    }

    private func activarDormir(_ opcion: OpcionTemporizador) {
        Sonidos.reproducir(.whoosh)
        temporizador = TemporizadorDormir(opcion: opcion)
        dormir = true
    }

    // MARK: Noche de cuentos

    /// Empieza la playlist desde este cuento, en modo dormir y con 60 min por defecto.
    private func iniciarNoche() {
        noche = true
        temporizador = TemporizadorDormir(opcion: ColaNoche.temporizadorPorDefecto)
        dormir = true
        UIApplication.shared.isIdleTimerDisabled = true
        MusicaFondo.mantenerEnFondo(true)
        ReproduccionRemota.compartida.activar(titulo: cuento.titulo[idioma], alternar: {
            alternarEscuchar()
            ReproduccionRemota.compartida.titular(cuento.titulo[idioma], sonando: escuchando)
        }, siguiente: { siguienteCuento() })
        if !escuchando {
            escuchando = true
            leer()
        }
    }

    private func terminarModoNoche() {
        guard noche else { return }
        noche = false
        MusicaFondo.mantenerEnFondo(false)
        ReproduccionRemota.compartida.desactivar()
    }

    /// Pasa al siguiente cuento (vuelve al primero al acabar la lista).
    private func siguienteCuento() {
        guard noche, let sig = ColaNoche.siguiente(despues: cuento.id, en: Biblioteca.catalogo.cuentos) else { return }
        narrador.detener()
        cuento = sig
        estado = EstadoLibro(total: sig.paginas.count, indice: 0)
        ReproduccionRemota.compartida.titular(sig.titulo[idioma], sonando: true)
        escuchando = true
        // Deja terminar la apertura del libro antes de leer.
        DispatchQueue.main.asyncAfter(deadline: .now() + (conApertura ? 2.6 : 0.3)) {
            if noche, escuchando, estado.indice == 0, cuento.id == sig.id { leer() }
        }
    }

    /// Modo dormir: el brillo baja; al salir vuelve al de antes.
    private func atenuarBrillo(_ activo: Bool) {
        let pantalla = UIScreen.main
        if activo {
            if brilloOriginal == nil { brilloOriginal = pantalla.brightness }
            pantalla.brightness = min(brilloOriginal ?? 0.3, 0.3)
        } else if let b = brilloOriginal {
            pantalla.brightness = b
            brilloOriginal = nil
        }
    }

    private func terminarNoche() {
        terminarModoNoche()
        temporizador = nil
        narrador.detener()
        escuchando = false
        withAnimation(.easeInOut(duration: 0.8)) { buenasNoches = true }
    }

    private func alternarEscuchar() {
        if escuchando {
            escuchando = false
            narrador.detener()
        } else {
            escuchando = true
            leer()
        }
    }

    private func leer() {
        guard estado.indice < cuento.paginas.count else { return }
        let texto = personalizar(cuento.paginas[estado.indice].texto[idioma], nombre: nombre)
        // Voz grabada si existe para este cuento, idioma y página y el nombre es el de la grabación.
        let grabacion = Narraciones.pagina(cuento: cuento.id, idioma: idioma, indice: estado.indice, nombre: nombre)
        narrador.hablar(texto, idioma: idioma, lento: dormir, grabacion: grabacion)
    }

    private func alCambiarPagina() {
        if estado.esFinal, noche, dormir {
            // Noche de cuentos: pausa suave y sigue el próximo cuento, sin anunciar nada.
            narrador.detener()
            let terminado = cuento.id
            DispatchQueue.main.asyncAfter(deadline: .now() + ColaNoche.pausaEntreCuentos) {
                if noche, cuento.id == terminado { siguienteCuento() }
            }
        } else if estado.esFinal {
            escuchando = false
            narrador.detener()
        } else if escuchando {
            leer()
        } else {
            narrador.detener()
        }
    }
}
