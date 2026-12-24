import Combine
import SwiftUI
import Contenido
import Diseno

/// Pantalla del lector (1.3). Arriba solo hay dos botones: volver y la luna. La narración grabada empieza
/// sola. La luna es el modo dormir: baja el brillo, lee el cuento sin música debajo, sigue con una nana
/// y apaga la pantalla de la app; el audio continúa con el teléfono bloqueado.
/// Al terminar de día: siguiente cuento a un toque, pintar o repetir (nada empieza solo).
public struct LectorView: View {
    /// Cuento en pantalla: cambia al tocar "Siguiente cuento".
    @State private var cuento: Cuento
    let conApertura: Bool
    /// Abre la lámina del cuento para pintar (lo resuelve la app). Sin él no hay botón "Pintar".
    let alPintar: ((Cuento) -> Void)?

    @Environment(\.dismiss) private var cerrar
    @Environment(\.horizontalSizeClass) private var claseAncho
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @StateObject private var narrador = NarradorVoz()
    @State private var estado: EstadoLibro
    @State private var solicitud: Direccion?
    @State private var escuchando: Bool
    @State private var rafaga = 0
    @State private var dormir: Bool
    /// Nana tras el cuento (modo dormir): cuánto le queda.
    @State private var temporizadorNana: TemporizadorDormir?
    @State private var nanaSonando = false
    /// Pantalla "apagada": negro y brillo al mínimo; el teléfono puede bloquearse solo.
    @State private var apagada = false
    @State private var brilloOriginal: CGFloat?
    @State private var turno = 0
    @FocusState private var foco: Bool

    private let idioma = Idioma.actual
    private let reloj = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    /// Segundos con "Buenas noches" a la vista antes de apagar la pantalla.
    public static let segundosAntesDeApagar: TimeInterval = 12

    public init(cuento: Cuento, paginaInicial: Int = 0, dormirInicial: Bool = false,
                conApertura: Bool = true, alPintar: ((Cuento) -> Void)? = nil) {
        self._cuento = State(initialValue: cuento)
        self.conApertura = conApertura
        self.alPintar = alPintar
        let inicial = EstadoLibro(total: cuento.paginas.count, indice: paginaInicial)
        self._estado = State(initialValue: inicial)
        self._dormir = State(initialValue: dormirInicial)
        // La narración empieza sola, salvo con VoiceOver (hablarían dos voces a la vez).
        self._escuchando = State(initialValue: !inicial.esFinal && !UIAccessibility.isVoiceOverRunning)
    }

    private var compacto: Bool { claseAncho == .compact }

    public var body: some View {
        ZStack {
            fondo.ignoresSafeArea()
            if estado.esFinal && dormir {
                PantallaBuenasNoches(texto: L("reader.goodnight"), pista: L("reader.tapBack"),
                                     compacto: compacto, alTocar: { cerrar() })
                    .transition(.opacity)
            } else {
                VStack(spacing: 0) {
                    barraSuperior
                    if estado.esFinal {
                        pantallaFinal
                    } else {
                        LibroView(
                            cuento: cuento, idioma: idioma, dormir: dormir,
                            resaltado: narrador.rango, conApertura: conApertura,
                            estado: $estado, solicitud: $solicitud, alCambiar: { alCambiarPagina(estado) }
                        )
                        .id(cuento.id) // el siguiente cuento entra con su propia apertura
                        .padding(.horizontal, 8)
                        controles
                    }
                }
            }
            if apagada {
                Color.black.ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { encenderPantalla() }
                    .accessibilityLabel(L("reader.wake"))
                    .accessibilityAddTraits(.isButton)
                    .transition(.opacity)
            }
        }
        .overlay { RafagaEstrellas(disparo: rafaga) }
        .statusBarHidden(apagada)
        .persistentSystemOverlays(apagada ? .hidden : .automatic)
        .focusable()
        .focused($foco)
        .focusEffectDisabled()
        .onKeyPress(phases: .down) { tecla in
            guard let d = Direccion(tecla: tecla.key) else { return .ignored }
            pedir(d)
            return .handled
        }
        .onReceive(reloj) { ahora in
            guard let t = temporizadorNana else { return }
            if t.haTerminado(ahora: ahora) { terminarNana(); return }
            let v = t.volumen(ahora: ahora) // último minuto: la nana baja poco a poco
            if v < 1 { MusicaFondo.atenuar(v, duracion: 0.9) }
        }
        .onChange(of: estado.indice) { _, nuevo in
            let almacen = AlmacenProgreso()
            if nuevo >= cuento.paginas.count {
                almacen.terminar(cuento: cuento.id)
            } else {
                almacen.guardar(cuento: cuento.id, pagina: nuevo)
            }
        }
        // Al salir de la app (o al bloquearse) el brillo vuelve al del usuario; al volver, se atenúa otra vez.
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
            if let b = brilloOriginal { UIScreen.main.brightness = b }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            guard dormir, let b = brilloOriginal else { return }
            UIScreen.main.brightness = apagada ? 0 : min(b, 0.25)
        }
        .onAppear {
            foco = true
            UIApplication.shared.isIdleTimerDisabled = true // la pantalla no se apaga a mitad del cuento
            PausaDormir.pausarSiSuena()
            MusicaFondo.cuentoDeNoche(HoraNoche.es())
            MusicaFondo.ambito(.lector)
            if estado.indice < cuento.paginas.count {
                AlmacenProgreso().guardar(cuento: cuento.id, pagina: estado.indice)
            }
            narrador.alTerminar = { alTerminarPagina() }
            if dormir { aplicarDormir(true) }
            if estado.esFinal {
                finDelCuento()
            } else {
                empezarALeer(tras: conApertura && !reducirMovimiento ? 2.6 : 0.6)
            }
        }
        .onDisappear {
            turno += 1
            narrador.detener()
            aplicarDormir(false)
            MusicaFondo.finDeCuento(false)
            MusicaFondo.ambito(.inicio)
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

    // MARK: Barra superior: solo volver y la luna

    private var barraSuperior: some View {
        HStack {
            Button {
                cerrar()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 19, weight: .heavy))
                    .foregroundStyle(Paleta.violetInk)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(Color.white))
            }
            .buttonStyle(PulsarEscala())
            .accessibilityLabel(L("reader.back"))
            Spacer(minLength: 0)
            Button {
                alternarDormir()
            } label: {
                Image(systemName: "moon.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(dormir ? Paleta.sunInk : Paleta.sun)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(dormir ? Paleta.sun : Paleta.night2))
            }
            .buttonStyle(PulsarEscala(sonido: nil))
            .accessibilityLabel(dormir ? L("reader.sleepOn") : L("reader.sleep"))
            .accessibilityHint(L("reader.sleepHint"))
            .accessibilityAddTraits(dormir ? .isSelected : [])
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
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

    // MARK: Fin del cuento (de día): siguiente a un toque, pintar o repetir

    private var siguiente: Cuento? {
        let abiertos = EstadoAcceso.compartido.cuentosAbiertos
        guard abiertos.count > 1 else { return nil }
        return ColaNoche.siguiente(despues: cuento.id, en: abiertos)
    }

    private var pantallaFinal: some View {
        GeometryReader { geo in
            let ancho = geo.size.width > geo.size.height
            let lado = ancho ? min(geo.size.height * 0.62, 300) : min(geo.size.width * 0.5, geo.size.height * 0.36, 300)
            let disposicion = ancho ? AnyLayout(HStackLayout(spacing: 36)) : AnyLayout(VStackLayout(spacing: 22))
            disposicion {
                if let sig = siguiente {
                    Button {
                        abrir(sig)
                    } label: {
                        VStack(spacing: 12) {
                            portada(sig, ancho: lado)
                            Text(verbatim: sig.titulo[idioma])
                                .font(.baloo(compacto ? 22 : 28, .negrita, relativoA: .title2))
                                .foregroundStyle(Paleta.moonText)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .minimumScaleFactor(0.7)
                                .frame(maxWidth: lado * 1.5)
                        }
                    }
                    .buttonStyle(PulsarEscala())
                    .accessibilityLabel(L("reader.nextStory") + ": " + sig.titulo[idioma])
                }
                VStack(spacing: 14) {
                    if alPintar != nil {
                        botonFinal(L("reader.paint"), "paintbrush.pointed.fill", principal: siguiente == nil) {
                            alPintar?(cuento)
                        }
                    }
                    botonFinal(L("reader.againShort"), "arrow.counterclockwise", principal: false) {
                        repetir()
                    }
                }
                .frame(maxWidth: 300)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 16)
    }

    private func portada(_ c: Cuento, ancho: CGFloat) -> some View {
        ZStack {
            if let ui = Ilustraciones.imagen(c.portada) {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                Color(hexTexto: c.color)
            }
        }
        .frame(width: ancho, height: ancho * 1.3)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            Image(systemName: "play.fill")
                .font(.system(size: ancho * 0.16, weight: .bold))
                .foregroundStyle(Paleta.sunInk)
                .frame(width: ancho * 0.4, height: ancho * 0.4)
                .background(Circle().fill(Paleta.sun))
                .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
        }
        .shadow(color: .black.opacity(0.35), radius: 14, y: 10)
    }

    private func botonFinal(_ titulo: String, _ simbolo: String, principal: Bool, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            HStack(spacing: 10) {
                Image(systemName: simbolo).font(.system(size: 18, weight: .bold))
                Text(verbatim: titulo).font(.baloo(21, .semi, relativoA: .headline))
            }
            .foregroundStyle(principal ? Paleta.sunInk : Paleta.moonText)
            .frame(maxWidth: .infinity, minHeight: 58)
            .background(Capsule().fill(principal ? Paleta.sun : Paleta.night2))
        }
        .buttonStyle(PulsarEscala())
    }

    // MARK: Leer

    private func pedir(_ direccion: Direccion) {
        if estado.puede(direccion) { solicitud = direccion }
    }

    /// Empieza a leer tras la apertura del libro (si nadie pausó o cambió de cuento mientras tanto).
    private func empezarALeer(tras segundos: TimeInterval) {
        turno += 1
        let mio = turno
        let id = cuento.id
        DispatchQueue.main.asyncAfter(deadline: .now() + segundos) {
            guard mio == turno, escuchando, cuento.id == id, !narrador.hablando else { return }
            leer(estado.indice)
        }
    }

    private func leer(_ indice: Int) {
        guard indice < cuento.paginas.count else { return }
        let texto = cuento.paginas[indice].texto[idioma]
        let grabacion = Narraciones.pagina(cuento: cuento.id, idioma: idioma, indice: indice)
        if !narrador.hablar(texto, lento: dormir, grabacion: grabacion) { escuchando = false }
        if dormir { ReproduccionRemota.compartida.titular(cuento.titulo[idioma], sonando: true) }
    }

    private func alternarEscuchar() {
        if escuchando {
            escuchando = false
            turno += 1
            narrador.pausar()
        } else {
            escuchando = true
            if !narrador.reanudar() { leer(estado.indice) }
        }
        if dormir { ReproduccionRemota.compartida.titular(cuento.titulo[idioma], sonando: escuchando) }
    }

    /// La voz terminó la página: pasa sola. Con la pantalla bloqueada o apagada no hay animación que
    /// esperar, así que el estado avanza directo (el audio no depende de que la vista se dibuje).
    private func alTerminarPagina() {
        // Bloqueado o con la pantalla apagada: la página siguiente empieza de inmediato, sin hueco de
        // silencio (un hueco sin audio en segundo plano puede hacer que el sistema suspenda la app).
        if UIApplication.shared.applicationState != .active || apagada {
            guard escuchando else { return }
            avanzarSinAnimacion()
            return
        }
        let mio = turno
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            guard mio == turno, escuchando else { return }
            if UIApplication.shared.applicationState == .active, !apagada {
                solicitud = .adelante
            } else {
                avanzarSinAnimacion()
            }
        }
    }

    private func avanzarSinAnimacion() {
        var nuevo = estado
        nuevo.avanzar()
        estado = nuevo
        alCambiarPagina(nuevo)
    }

    private func alCambiarPagina(_ nuevo: EstadoLibro) {
        if nuevo.esFinal {
            finDelCuento()
        } else if escuchando {
            leer(nuevo.indice)
        } else {
            narrador.detener()
        }
    }

    private func finDelCuento() {
        escuchando = false
        turno += 1
        narrador.detener()
        if dormir {
            empezarNana()
        } else {
            Sonidos.reproducir(.celebrate)
            rafaga += 1
            MusicaFondo.finDeCuento(true)
        }
    }

    private func repetir() {
        MusicaFondo.finDeCuento(false)
        estado.reiniciar()
        AlmacenProgreso().guardar(cuento: cuento.id, pagina: 0)
        escuchando = !UIAccessibility.isVoiceOverRunning
        empezarALeer(tras: 0.6)
    }

    private func abrir(_ otro: Cuento) {
        MusicaFondo.finDeCuento(false)
        narrador.detener()
        cuento = otro
        estado = EstadoLibro(total: otro.paginas.count, indice: 0)
        escuchando = !UIAccessibility.isVoiceOverRunning
        empezarALeer(tras: conApertura && !reducirMovimiento ? 2.6 : 0.6)
    }

    // MARK: Dormir (la luna)

    private func alternarDormir() {
        Sonidos.reproducir(.whoosh)
        dormir.toggle()
        aplicarDormir(dormir)
        if dormir, estado.esFinal { empezarNana() }
    }

    /// Entra o sale del modo dormir: brillo, velocidad de la voz, música callada bajo la voz, audio con la
    /// pantalla bloqueada y controles en la pantalla bloqueada.
    private func aplicarDormir(_ activo: Bool) {
        atenuarBrillo(activo)
        narrador.lento(activo)
        MusicaFondo.modoDormir(activo)
        MusicaFondo.mantenerEnFondo(activo)
        if activo {
            MusicaFondo.finDeCuento(false)
            MusicaFondo.callar(true) // sin música bajo la voz: la nana entra al terminar el cuento
            UIApplication.shared.isIdleTimerDisabled = true
            ReproduccionRemota.compartida.activar(titulo: cuento.titulo[idioma], alternar: { alternarDesdeBloqueo() })
            ReproduccionRemota.compartida.titular(cuento.titulo[idioma], sonando: escuchando)
        } else {
            temporizadorNana = nil
            nanaSonando = false
            apagada = false
            MusicaFondo.nana(false)
            MusicaFondo.callar(false)
            MusicaFondo.atenuar(1)
            UIApplication.shared.isIdleTimerDisabled = true
            ReproduccionRemota.compartida.desactivar()
        }
    }

    /// Botón de pausa de la pantalla bloqueada: pausa la voz o, si ya suena la nana, la nana.
    private func alternarDesdeBloqueo() {
        if temporizadorNana != nil {
            nanaSonando.toggle()
            MusicaFondo.callar(!nanaSonando)
            ReproduccionRemota.compartida.titular(L("reader.nana"), sonando: nanaSonando)
        } else {
            alternarEscuchar()
        }
    }

    /// Fin del cuento en modo dormir: se enciende la luna de esta noche, entra la nana y, tras unos
    /// segundos con "Buenas noches", la pantalla se apaga y el teléfono puede bloquearse solo.
    private func empezarNana() {
        TreintaLunas().registrar()
        temporizadorNana = TemporizadorDormir(minutos: AjustesDormir.minutosNana())
        nanaSonando = true
        MusicaFondo.atenuar(1, duracion: 0.1)
        MusicaFondo.nana(true)
        ReproduccionRemota.compartida.titular(L("reader.nana"), sonando: true)
        programarApagado()
    }

    private func programarApagado() {
        turno += 1
        let mio = turno
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.segundosAntesDeApagar) {
            guard mio == turno, dormir, estado.esFinal else { return }
            withAnimation(.easeInOut(duration: 1.5)) { apagada = true }
            UIScreen.main.brightness = 0
            UIApplication.shared.isIdleTimerDisabled = false // el teléfono se bloquea solo; la nana sigue
        }
    }

    private func encenderPantalla() {
        withAnimation(.easeInOut(duration: 0.4)) { apagada = false }
        UIApplication.shared.isIdleTimerDisabled = true
        atenuarBrillo(true)
        if temporizadorNana != nil { programarApagado() }
    }

    private func terminarNana() {
        temporizadorNana = nil
        nanaSonando = false
        MusicaFondo.nana(false)
        MusicaFondo.callar(true)
        MusicaFondo.mantenerEnFondo(false)
        ReproduccionRemota.compartida.desactivar()
    }

    /// Modo dormir: el brillo baja; al salir vuelve al de antes.
    private func atenuarBrillo(_ activo: Bool) {
        let pantalla = UIScreen.main
        if activo {
            if brilloOriginal == nil { brilloOriginal = pantalla.brightness }
            pantalla.brightness = min(brilloOriginal ?? 0.25, 0.25)
        } else if let b = brilloOriginal {
            pantalla.brightness = b
            brilloOriginal = nil
        }
    }
}
