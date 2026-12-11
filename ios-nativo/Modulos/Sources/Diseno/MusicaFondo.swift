import AVFoundation
import os
import SwiftUI
import UIKit

/// Color de la música según la sección de la app.
public enum SeccionMusical: String, CaseIterable, Sendable {
    /// Inicio y Cuentos: cálida.
    case calida
    /// Puzzle: más juguetona.
    case juguetona
    /// Dibujo: más tranquila.
    case tranquila
}

/// Una nota de la melodía. `tiempo` y `duracion` van en pulsos (4 pulsos por compás).
public struct NotaMusical: Equatable, Sendable {
    public var tiempo: Double
    public var frecuencia: Double
    public var duracion: Double
    public var ganancia: Double
}

/// Generador PURO de la música de fondo (caja de música / nana): misma semilla, misma secuencia.
/// Escala pentatónica mayor; cada compás sale de una semilla que cambia cada 4 compases.
public enum GeneradorMusica {
    public static let pulsosPorCompas = 4
    /// Grados de la pentatónica mayor, en semitonos desde la tónica.
    public static let pentatonica = [0, 2, 4, 7, 9]
    /// Cada cuántos compases cambia la semilla de la frase.
    public static let compasesPorFrase = 4

    public struct Ajuste: Equatable, Sendable {
        /// Tónica (Hz) en la octava grave.
        public let raiz: Double
        /// Pulsos por minuto.
        public let tempo: Double
        /// Probabilidad de nota en cada corchea (0…1).
        public let densidad: Double
    }

    public static func ajuste(_ seccion: SeccionMusical, dormir: Bool = false) -> Ajuste {
        let base: Ajuste
        switch seccion {
        case .calida: base = Ajuste(raiz: 196.00, tempo: 62, densidad: 0.5) // sol
        case .juguetona: base = Ajuste(raiz: 220.00, tempo: 84, densidad: 0.72) // la
        case .tranquila: base = Ajuste(raiz: 174.61, tempo: 52, densidad: 0.36) // fa
        }
        guard dormir else { return base }
        return Ajuste(raiz: base.raiz, tempo: base.tempo * 0.7, densidad: base.densidad * 0.55)
    }

    /// Las 10 notas melódicas (dos octavas de la pentatónica) por encima de la tónica.
    public static func escala(_ seccion: SeccionMusical) -> [Double] {
        let raiz = ajuste(seccion).raiz
        var notas: [Double] = []
        for octava in 1 ... 2 {
            for grado in pentatonica { notas.append(raiz * pow(2, Double(grado) / 12 + Double(octava))) }
        }
        return notas
    }

    /// Semilla de la frase a la que pertenece el compás `indice`.
    public static func semillaFrase(base: UInt64, indice: Int) -> UInt64 {
        var g = Generador(semilla: base &+ UInt64(max(0, indice) / compasesPorFrase) &* 0x9E37_79B9_7F4A_7C15)
        return g.siguiente()
    }

    /// Notas de un compás. Siempre hay una nota en el primer pulso; el resto depende de la densidad.
    public static func compas(semilla: UInt64, seccion: SeccionMusical, indice: Int, dormir: Bool = false) -> [NotaMusical] {
        let aj = ajuste(seccion, dormir: dormir)
        let notasEscala = escala(seccion)
        var g = Generador(semilla: semilla ^ (UInt64(max(0, indice) % compasesPorFrase) &+ 1) &* 0xA24B_AED4_963E_E407)
        var paso = g.entero(en: 0 ..< notasEscala.count)
        var notas: [NotaMusical] = []
        for corchea in 0 ..< pulsosPorCompas * 2 {
            let fuerte = corchea % 4 == 0
            let sale = corchea == 0 || g.unidad() < (fuerte ? min(1, aj.densidad + 0.25) : aj.densidad * 0.8)
            guard sale else { continue }
            paso = min(max(paso + g.entero(en: -2 ..< 3), 0), notasEscala.count - 1)
            notas.append(NotaMusical(
                tiempo: Double(corchea) * 0.5,
                frecuencia: notasEscala[paso],
                duracion: 1.5 + g.unidad() * 1.5,
                ganancia: 0.55 + g.unidad() * 0.45
            ))
        }
        return notas
    }

    /// Semitonos de la tónica del acorde de cada compás (sol, mi, re, mi: todos dentro de la pentatónica).
    static let acordes = [0, -3, -5, -3]

    /// Frecuencias del colchón (pad): tónica, quinta y octava del acorde del compás.
    public static func acorde(_ seccion: SeccionMusical, indice: Int) -> [Double] {
        let raiz = ajuste(seccion).raiz
        let grado = acordes[max(0, indice) % acordes.count]
        let f = raiz * pow(2, Double(grado) / 12)
        return [f, f * 1.5, f * 2]
    }

    /// Generador pseudoaleatorio determinista (SplitMix64).
    struct Generador {
        private var estado: UInt64
        init(semilla: UInt64) { estado = semilla }

        mutating func siguiente() -> UInt64 {
            estado &+= 0x9E37_79B9_7F4A_7C15
            var z = estado
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }

        /// 0 ≤ x < 1
        mutating func unidad() -> Double { Double(siguiente() >> 11) / Double(1 << 53) }

        mutating func entero(en rango: Range<Int>) -> Int {
            rango.lowerBound + Int(siguiente() % UInt64(rango.count))
        }
    }
}

/// Síntesis pura de un compás: melodía con campana suave y eco + colchón. Devuelve también la cola que se
/// suma al compás siguiente (así las notas largas y el eco no se cortan en la barra de compás).
public enum SintesisMusica {
    public static let tasa: Double = 44_100
    /// Segundos extra que dura la cola (eco y notas largas).
    public static let segundosCola: Double = 2.5

    public static func duracionCompas(tempo: Double) -> Double {
        Double(GeneradorMusica.pulsosPorCompas) * 60 / tempo
    }

    public static func renderizar(notas: [NotaMusical], acorde: [Double], tempo: Double,
                                  colaEntrante: [Float]) -> (muestras: [Float], cola: [Float]) {
        let pulso = 60 / tempo
        let n = Int(duracionCompas(tempo: tempo) * tasa)
        let total = n + Int(segundosCola * tasa)
        var melodia = [Float](repeating: 0, count: total)
        var pad = [Float](repeating: 0, count: total)

        // Colchón: joroba suave sobre todo el compás (entra y sale despacio: se solapa con los vecinos).
        let largoPad = min(total, n + Int(0.8 * tasa))
        for f in acorde {
            var fase = 0.0
            for i in 0 ..< largoPad {
                let x = Double(i) / Double(largoPad)
                let env = pow(sin(.pi * x), 2)
                fase += f / tasa
                pad[i] += Float(sin(2 * .pi * fase) * env * 0.045)
            }
        }

        // Melodía: seno con un parcial de campana y caída exponencial.
        for nota in notas {
            let inicio = Int(nota.tiempo * pulso * tasa)
            let dur = nota.duracion * pulso
            let largo = min(Int(dur * 1.6 * tasa), total - inicio)
            guard largo > 0, inicio >= 0 else { continue }
            let ataque = Int(0.02 * tasa)
            let caida = pow(0.0005, 1 / Double(max(1, Int(dur * 1.2 * tasa))))
            var env = 1.0
            var fase1 = 0.0, fase2 = 0.0
            for i in 0 ..< largo {
                let subida = i < ataque ? Double(i) / Double(ataque) : 1
                fase1 += nota.frecuencia / tasa
                fase2 += nota.frecuencia * 2.76 / tasa
                let v = sin(2 * .pi * fase1) + 0.18 * sin(2 * .pi * fase2) * env
                melodia[inicio + i] += Float(v * env * subida * nota.ganancia * 0.2)
                env *= caida
            }
        }

        // Eco: dos repeticiones (a 3/4 de pulso) cada vez más bajas.
        let retraso = Int(pulso * 0.75 * tasa)
        var conEco = melodia
        for (k, nivel) in [(1, Float(0.38)), (2, Float(0.17))] {
            let d = retraso * k
            guard d < total else { continue }
            for i in d ..< total { conEco[i] += melodia[i - d] * nivel }
        }

        var mezcla = [Float](repeating: 0, count: total)
        for i in 0 ..< total { mezcla[i] = conEco[i] + pad[i] }
        for i in 0 ..< min(colaEntrante.count, total) { mezcla[i] += colaEntrante[i] }

        var muestras = Array(mezcla[0 ..< n])
        for i in 0 ..< n { muestras[i] = tanh(muestras[i] * 1.6) / 1.6 } // limitador suave
        return (muestras, Array(mezcla[n ..< total]))
    }
}

/// Música de fondo generativa. Interruptor propio (`lc_music`, activada por defecto), separado del sonido.
/// Categoría `.ambient`: respeta el interruptor de silencio y se mezcla con otro audio.
public enum MusicaFondo {
    public static let claveAjuste = "lc_music"

    /// Solo para pruebas.
    static var defaults: UserDefaults = .standard
    static var sinMotor = false

    public static var activada: Bool {
        get { defaults.object(forKey: claveAjuste) as? Bool ?? true }
        set { defaults.set(newValue, forKey: claveAjuste) }
    }

    /// Volumen base (0…1) y factores de modo dormir y de ducking mientras habla el narrador.
    public static let nivelBase: Float = 0.3
    public static let factorDormir: Float = 0.5
    public static let factorDucking: Float = 0.12

    /// Nivel final del volumen según el modo. Puro (se prueba sin audio).
    public static func nivel(dormir: Bool, narrando: Bool) -> Float {
        nivelBase * (dormir ? factorDormir : 1) * (narrando ? factorDucking : 1)
    }

    /// Empieza (o sigue) si el interruptor está activo.
    public static func iniciar() {
        guard activada, !sinMotor else { return }
        MotorMusica.compartido.iniciar()
    }

    public static func detener() {
        guard !sinMotor else { return }
        MotorMusica.compartido.detener()
    }

    /// Si el arranque falló, vuelve a intentarlo (lo llama cada toque del usuario, vía `Sonidos`).
    public static func reintentarSiFallo() {
        guard activada, !sinMotor else { return }
        MotorMusica.compartido.reintentarSiFallo(motivo: "toque")
    }

    /// Estado del motor, para el contador de DEBUG y las pruebas.
    public struct Estado: Equatable, Sendable {
        public var corriendo: Bool
        public var buffersProgramados: Int
        public var nivel: Float
        public var reintentos: Int
        public var fallo: Bool
        /// Veces que la música se reprogramó desde cero y si está pausada.
        public var reinicios: Int = 0
        public var pausada: Bool = false
    }

    public static var estado: Estado { MotorMusica.compartido.estado }

    /// Para llamar tras cambiar el interruptor.
    public static func sincronizar() {
        if activada { iniciar() } else { detener() }
    }

    /// Cambia el color de la música (se nota en el siguiente compás, con la cola del anterior).
    public static func seccion(_ s: SeccionMusical) {
        guard !sinMotor else { return }
        MotorMusica.compartido.seccion = s
    }

    /// En el lector suenan los bucles de cuentos; fuera, los juguetones (con fundido entre ambos).
    public static func lector(_ activo: Bool) {
        guard !sinMotor else { return }
        MotorMusica.compartido.lector = activo
    }

    static let clavePista = "lc_music_track"

    /// Pista elegida por el niño para el lector y la noche de cuentos (nil = automática). Se guarda y se
    /// aplica al momento con fundido, sin cortar el bucle ni la lista.
    public static var pistaElegida: PistaMusica? {
        get { defaults.string(forKey: clavePista).flatMap(PistaMusica.init(rawValue:)) }
        set {
            defaults.set(newValue?.rawValue, forKey: clavePista)
            guard !sinMotor else { return }
            MotorMusica.compartido.cambiarFuente()
        }
    }

    /// Vista previa: la pista suena ~8 s (con fundido) y luego vuelve la que corresponde. En el lector no
    /// hace falta: elegirla ya la hace sonar.
    public static func previsualizar(_ pista: PistaMusica, segundos: Double = 8) {
        guard !sinMotor, activada else { return }
        let motor = MotorMusica.compartido
        motor.vistaPrevia = pista
        DispatchQueue.main.asyncAfter(deadline: .now() + segundos) {
            if motor.vistaPrevia == pista { motor.vistaPrevia = nil }
        }
    }

    /// URL de una pista en el paquete.
    public static func url(_ pista: PistaMusica) -> URL? { ArchivosSonido.urlArchivo(pista.archivo) }

    /// Noche de cuentos: la música sigue con la pantalla bloqueada (no se pausa en segundo plano).
    public static func mantenerEnFondo(_ activo: Bool) {
        guard !sinMotor else { return }
        MotorMusica.compartido.mantenerEnFondo = activo
    }

    /// Atenuación extra (0…1): el final del temporizador y la celebración del trofeo.
    public static func atenuar(_ factor: Float, duracion: Double = 0.4) {
        guard !sinMotor else { return }
        MotorMusica.compartido.atenuacion = max(0, min(1, factor))
        MotorMusica.compartido.aplicarNivel(duracion: duracion)
    }

    /// Modo dormir del Lector: más lenta y más baja.
    public static func modoDormir(_ activo: Bool) {
        guard !sinMotor else { return }
        MotorMusica.compartido.dormir = activo
        MotorMusica.compartido.aplicarNivel(duracion: 0.8)
    }

    /// Mientras habla el narrador la música baja a casi nada; al terminar se restaura.
    public static func ducking(_ activo: Bool) {
        guard !sinMotor else { return }
        MotorMusica.compartido.narrando = activo
        MotorMusica.compartido.aplicarNivel(duracion: 0.4)
    }
}

/// Las 6 pistas grabadas que el niño puede elegir (en bucle continuo, `Resources/Sonidos/musica_<id>.m4a`).
public enum PistaMusica: String, CaseIterable, Identifiable, Sendable {
    case juguetona, cuentos, arrullo, bosque, nubes, aventura

    public var id: String { rawValue }
    public var archivo: String { "musica_\(rawValue)" }

    public var nombre: (es: String, en: String) {
        switch self {
        case .juguetona: return ("Juguetona", "Playful")
        case .cuentos: return ("Cuentos", "Stories")
        case .arrullo: return ("Arrullo", "Lullaby")
        case .bosque: return ("Bosque", "Forest")
        case .nubes: return ("Nubes", "Clouds")
        case .aventura: return ("Aventura", "Adventure")
        }
    }

    public var simbolo: String {
        switch self {
        case .juguetona: return "sparkles"
        case .cuentos: return "book.fill"
        case .arrullo: return "moon.zzz.fill"
        case .bosque: return "leaf.fill"
        case .nubes: return "cloud.fill"
        case .aventura: return "map.fill"
        }
    }
}

/// Qué suena: una pista grabada o la música sintetizada suave (solo si falta el archivo de la pista).
enum FuenteMusica: Hashable {
    case sintetica
    case pista(PistaMusica)

    static var todas: [FuenteMusica] { [.sintetica] + PistaMusica.allCases.map { .pista($0) } }

    /// Archivo del bucle en `Resources/Sonidos`.
    var archivo: String? {
        if case let .pista(p) = self { return p.archivo }
        return nil
    }

    /// Pura. Fuera del lector: Juguetona. En el lector: la pista elegida por el niño; si no eligió,
    /// Cuentos (y Arrullo en modo dormir). Si falta el archivo, la sintetizada suave.
    static func elegir(dormir: Bool, lector: Bool, elegida: PistaMusica? = nil, hay: (FuenteMusica) -> Bool) -> FuenteMusica {
        let deseada: PistaMusica
        if !lector && !dormir {
            deseada = .juguetona
        } else if let e = elegida {
            deseada = e
        } else {
            deseada = dormir ? .arrullo : .cuentos
        }
        return hay(.pista(deseada)) ? .pista(deseada) : .sintetica
    }
}

/// Motor de la música: un AVAudioEngine propio. Un nodo recibe compases sintetizados y otros dos repiten
/// los bucles grabados sin corte (`.loops`). Al cambiar de fuente se funden.
final class MotorMusica {
    static let compartido = MotorMusica()

    var seccion: SeccionMusical = .calida
    var dormir = false { didSet { if dormir != oldValue { cambiarFuente() } } }
    var lector = false { didSet { if lector != oldValue { cambiarFuente() } } }
    var narrando = false
    var atenuacion: Float = 1
    /// Pista que suena unos segundos como vista previa (al tocarla en el selector fuera del lector).
    var vistaPrevia: PistaMusica? { didSet { cambiarFuente() } }

    private let motor = AVAudioEngine()
    private let nodo = AVAudioPlayerNode()
    private var nodosBucle: [FuenteMusica: AVAudioPlayerNode] = [:]
    private var archivosBucle: [FuenteMusica: AVAudioFile] = [:]
    private var buffersBucle: [FuenteMusica: AVAudioPCMBuffer] = [:]
    private var buclesSonando: Set<FuenteMusica> = []
    private let formato = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: SintesisMusica.tasa, channels: 1, interleaved: false)!
    private let cola = DispatchQueue(label: "lunacuento.musica", qos: .utility)
    private let semillaBase = UInt64.random(in: 1 ... UInt64.max)

    private var quiere = false
    private var pausado = false
    /// Verdadero durante la noche de cuentos: la música sigue en segundo plano.
    var mantenerEnFondo = false
    /// Veces que se (re)programaron los nodos desde cero (prueba: pasar página no reinicia la música).
    private(set) var reinicios = 0
    private var generacion = 0
    private var indice = 0
    private var pendientes = 0
    private var colaRender: [Float] = [] // solo se toca en `cola`
    private var temporizador: Timer?
    /// Volumen actual de cada fuente (el de la activa sube al nivel; las demás bajan a 0).
    private var niveles: [FuenteMusica: Float] = [:]
    private(set) var fuente: FuenteMusica = .sintetica

    /// Reintentos tras un fallo de arranque: al primer toque, al volver a estar activa y 1 s después.
    static let maxReintentos = 3
    private var fallo = false
    private var reintentos = 0
    private var reintentoProgramado = false
    /// Cuántos buffers (compases o bucles) se han entregado a los nodos (contador de DEBUG y pruebas).
    private(set) var buffersProgramados = 0
    private let registro = Logger(subsystem: "com.lunacuento.app", category: "musica")

    var estado: MusicaFondo.Estado {
        MusicaFondo.Estado(corriendo: motor.isRunning, buffersProgramados: buffersProgramados,
                           nivel: niveles[fuente] ?? 0, reintentos: reintentos, fallo: fallo,
                           reinicios: reinicios, pausada: pausado)
    }

    private init() {
        motor.attach(nodo)
        motor.connect(nodo, to: motor.mainMixerNode, format: formato)
        nodo.volume = 0
        for f in FuenteMusica.todas {
            guard let nombre = f.archivo,
                  let url = Bundle.module.url(forResource: nombre, withExtension: "m4a", subdirectory: ArchivosSonido.carpeta),
                  let archivo = try? AVAudioFile(forReading: url) else { continue }
            let n = AVAudioPlayerNode()
            motor.attach(n)
            motor.connect(n, to: motor.mainMixerNode, format: archivo.processingFormat)
            n.volume = 0
            nodosBucle[f] = n
            archivosBucle[f] = archivo
        }
        fuente = elegirFuente()
        let centro = NotificationCenter.default
        // En segundo plano solo se pausa si no hay noche de cuentos (ahí sigue con la pantalla bloqueada).
        centro.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self, !self.mantenerEnFondo else { return }
            self.pausarSuave()
        }
        centro.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self, self.quiere else { return }
            self.reintentos = 0 // volver a la app da otra tanda de reintentos
            if self.pausado || !self.motor.isRunning { self.reanudar() } // si siguió sonando, no se toca
        }
        centro.addObserver(forName: .AVAudioEngineConfigurationChange, object: motor, queue: .main) { [weak self] _ in
            guard let self, self.quiere, !self.motor.isRunning else { return }
            self.reanudar()
        }
        // Llamada, Siri…: al terminar la interrupción, la música vuelve.
        centro.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] aviso in
            guard let self, self.quiere,
                  let n = aviso.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  AVAudioSession.InterruptionType(rawValue: n) == .ended else { return }
            self.reanudar()
        }
    }

    private func elegirFuente() -> FuenteMusica {
        if let p = vistaPrevia, archivosBucle[.pista(p)] != nil { return .pista(p) }
        return FuenteMusica.elegir(dormir: dormir, lector: lector, elegida: MusicaFondo.pistaElegida) { archivosBucle[$0] != nil }
    }

    /// Empieza la música. Si ya suena (motor corriendo, sin pausa ni fallo) no hace nada: llamarla otra vez
    /// (al terminar el arranque, al volver a una pestaña…) no debe reprogramar ni cortar lo que suena.
    func iniciar() {
        if quiere, motor.isRunning, !pausado, !fallo { return }
        quiere = true
        reanudar()
    }

    #if DEBUG
    /// Solo pruebas: deja el motor como recién creado (sin fuentes sonando, volúmenes y contadores a 0,
    /// sin bucles en caché, sin lector, dormir ni vista previa) para que cada prueba parta de cero.
    func reiniciarParaPruebas() {
        quiere = false
        temporizador?.invalidate()
        temporizador = nil
        generacion += 1
        nodo.stop()
        for n in nodosBucle.values { n.stop() }
        buclesSonando.removeAll()
        buffersBucle.removeAll()
        for f in FuenteMusica.todas { volumen(f, 0) }
        niveles.removeAll()
        pendientes = 0
        indice = 0
        buffersProgramados = 0
        reinicios = 0
        reintentos = 0
        fallo = false
        pausado = false
        mantenerEnFondo = false
        narrando = false
        atenuacion = 1
        seccion = .calida
        dormir = false
        lector = false
        vistaPrevia = nil
        motor.stop()
        fuente = elegirFuente()
    }
    #endif

    func detener() {
        quiere = false
        fundirTodo(a: nil, duracion: 0.5) { [weak self] in
            guard let self, !self.quiere else { return }
            self.generacion += 1
            self.nodo.stop()
            for n in self.nodosBucle.values { n.stop() }
            self.buclesSonando.removeAll()
            self.motor.pause()
        }
    }

    /// (Re)arranca el motor. Orden: sesión `.ambient` activa → motor corriendo → `play()` de la fuente →
    /// fundido al nivel (nunca se queda en 0).
    private func reanudar() {
        do {
            try PreparacionSesion.preparar(AVAudioSession.sharedInstance())
            if !motor.isRunning {
                motor.prepare()
                try motor.start()
            }
            guard motor.isRunning else { throw ErrorMusica.motorDetenido }
        } catch {
            registro.error("No arrancó la música (reintento \(self.reintentos, privacy: .public)): \(error.localizedDescription, privacy: .public)")
            fallo = true
            programarReintento()
            return
        }
        if fallo { registro.info("La música arrancó tras \(self.reintentos, privacy: .public) reintento(s)") }
        fallo = false
        reintentos = 0
        pausado = false
        reinicios += 1
        // Tras pausa o cambio de ruta los nodos se paran: todo vuelve a programarse.
        generacion += 1
        pendientes = 0
        nodo.stop()
        for n in nodosBucle.values { n.stop() }
        buclesSonando.removeAll()
        fuente = elegirFuente()
        arrancar(fuente)
        aplicarNivel(duracion: 0.5)
    }

    /// Cambio de sección (lector ↔ resto), de modo dormir o de pista elegida: funde a la nueva fuente.
    func cambiarFuente() {
        let nueva = elegirFuente()
        guard nueva != fuente else { return }
        fuente = nueva
        guard quiere, motor.isRunning else { return }
        arrancar(nueva)
        aplicarNivel(duracion: 1.2)
    }

    private func arrancar(_ f: FuenteMusica) {
        if f == .sintetica {
            generacion += 1
            pendientes = 0
            nodo.stop()
            nodo.play()
            rellenar()
        } else {
            sonarBucle(f)
        }
    }

    /// Repite el bucle grabado sin corte. El archivo se decodifica una vez (en segundo plano).
    private func sonarBucle(_ f: FuenteMusica) {
        guard let n = nodosBucle[f], !buclesSonando.contains(f) else { return }
        buclesSonando.insert(f)
        if let b = buffersBucle[f] {
            programarBucle(b, en: n)
            return
        }
        guard let archivo = archivosBucle[f] else { return }
        cola.async { [weak self] in
            guard let b = AVAudioPCMBuffer(pcmFormat: archivo.processingFormat, frameCapacity: AVAudioFrameCount(archivo.length)) else { return }
            archivo.framePosition = 0
            do { try archivo.read(into: b) } catch { return }
            DispatchQueue.main.async {
                guard let self else { return }
                self.buffersBucle[f] = b
                guard self.buclesSonando.contains(f) else { return }
                self.programarBucle(b, en: n)
            }
        }
    }

    private func programarBucle(_ b: AVAudioPCMBuffer, en n: AVAudioPlayerNode) {
        guard motor.isRunning else { return }
        n.stop()
        n.scheduleBuffer(b, at: nil, options: .loops, completionHandler: nil)
        n.play()
        buffersProgramados += 1
    }

    private enum ErrorMusica: Error { case motorDetenido }

    /// Reintento automático 1 s después de un fallo.
    private func programarReintento() {
        guard !reintentoProgramado, reintentos < Self.maxReintentos else { return }
        reintentoProgramado = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            guard let self else { return }
            self.reintentoProgramado = false
            self.reintentarSiFallo(motivo: "1 s")
        }
    }

    /// Reintenta solo si el último arranque falló (o el motor se cayó) y quedan reintentos.
    func reintentarSiFallo(motivo: String) {
        guard quiere, fallo || !motor.isRunning, reintentos < Self.maxReintentos else { return }
        reintentos += 1
        registro.info("Reintento \(self.reintentos, privacy: .public) de la música (\(motivo, privacy: .public))")
        reanudar()
    }

    private func pausarSuave() {
        guard quiere else { return }
        fundirTodo(a: nil, duracion: 0.5) { [weak self] in
            guard let self else { return }
            self.generacion += 1
            self.pausado = true
            self.nodo.pause()
            for n in self.nodosBucle.values { n.pause() }
        }
    }

    /// Sube la fuente activa a su nivel (ducking y dormir incluidos) y baja las demás a 0.
    func aplicarNivel(duracion: Double) {
        guard quiere else { return }
        let activa = fuente
        fundirTodo(a: activa, duracion: duracion) { [weak self] in
            guard let self, self.quiere, self.fuente == activa else { return }
            // Las fuentes ya calladas dejan de sonar (la sintetizada deja de generar compases).
            for (f, n) in self.nodosBucle where f != activa {
                n.stop()
                self.buclesSonando.remove(f)
                self.buffersBucle[f] = nil // ~23 MB por pista: solo se guarda la que suena
            }
            if activa != .sintetica { self.generacion += 1; self.nodo.stop() }
        }
    }

    private func volumen(_ f: FuenteMusica, _ v: Float) {
        niveles[f] = v
        if f == .sintetica { nodo.volume = v } else { nodosBucle[f]?.volume = v }
    }

    /// Funde todas las fuentes: `activa` al nivel de la música (nunca menos de 0,01), el resto a 0.
    private func fundirTodo(a activa: FuenteMusica?, duracion: Double, alTerminar: (() -> Void)? = nil) {
        temporizador?.invalidate()
        let meta = max(0.01 * atenuacion, MusicaFondo.nivel(dormir: dormir, narrando: narrando) * atenuacion)
        let inicio = niveles
        let pasos = max(1, Int(duracion / 0.03))
        var k = 0
        temporizador = Timer.scheduledTimer(withTimeInterval: duracion / Double(pasos), repeats: true) { [weak self] t in
            guard let self else { t.invalidate(); return }
            k += 1
            let x = Float(k) / Float(pasos)
            for f in FuenteMusica.todas {
                let desde = inicio[f] ?? 0
                let hasta: Float = f == activa ? meta : 0
                self.volumen(f, desde + (hasta - desde) * x)
            }
            if k >= pasos {
                t.invalidate()
                alTerminar?()
            }
        }
    }

    // MARK: Compases

    private func rellenar() {
        while pendientes < 2 { programar() }
    }

    private func programar() {
        pendientes += 1
        let i = indice
        indice += 1
        let gen = generacion
        let s = seccion, d = dormir, base = semillaBase
        cola.async { [weak self] in
            guard let self else { return }
            let aj = GeneradorMusica.ajuste(s, dormir: d)
            let semilla = GeneradorMusica.semillaFrase(base: base, indice: i)
            let notas = GeneradorMusica.compas(semilla: semilla, seccion: s, indice: i, dormir: d)
            let acorde = GeneradorMusica.acorde(s, indice: i)
            let (muestras, resto) = SintesisMusica.renderizar(notas: notas, acorde: acorde, tempo: aj.tempo, colaEntrante: self.colaRender)
            self.colaRender = resto
            guard let buffer = AVAudioPCMBuffer(pcmFormat: self.formato, frameCapacity: AVAudioFrameCount(muestras.count)),
                  let canal = buffer.floatChannelData?[0] else { return }
            buffer.frameLength = AVAudioFrameCount(muestras.count)
            for (k, v) in muestras.enumerated() { canal[k] = v }
            DispatchQueue.main.async {
                guard gen == self.generacion else { return }
                self.buffersProgramados += 1
                self.nodo.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { _ in
                    DispatchQueue.main.async {
                        guard gen == self.generacion else { return }
                        self.pendientes = max(0, self.pendientes - 1)
                        if self.quiere, self.fuente == .sintetica { self.rellenar() }
                    }
                }
            }
        }
    }
}

/// Selector de música: "Automática" y las 6 pistas, con su nombre ES/EN. Tocar una la elige (se guarda) y
/// la hace sonar: en el lector queda puesta; fuera, suena unos segundos como vista previa.
public struct MenuPistas: View {
    @AppStorage(MusicaFondo.clavePista) private var guardada = ""
    private let sobreNoche: Bool
    private let enLector: Bool

    public init(sobreNoche: Bool = true, enLector: Bool) {
        self.sobreNoche = sobreNoche
        self.enLector = enLector
    }

    static var ingles: Bool { Bundle.main.preferredLocalizations.first?.hasPrefix("en") ?? false }
    static func nombre(_ p: PistaMusica) -> String { ingles ? p.nombre.en : p.nombre.es }

    public var body: some View {
        Menu {
            Button {
                MusicaFondo.pistaElegida = nil
                guardada = ""
            } label: {
                Label(Self.ingles ? "Automatic" : "Automática", systemImage: guardada.isEmpty ? "checkmark" : "wand.and.stars")
            }
            ForEach(PistaMusica.allCases) { p in
                Button {
                    MusicaFondo.pistaElegida = p
                    guardada = p.rawValue
                    if !enLector { MusicaFondo.previsualizar(p) }
                } label: {
                    Label(Self.nombre(p), systemImage: guardada == p.rawValue ? "checkmark" : p.simbolo)
                }
            }
        } label: {
            Image(systemName: "music.note.list")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(sobreNoche ? Paleta.moonText : Paleta.violetInk)
                .frame(width: 48, height: 48)
                .background(Circle().fill(sobreNoche ? Paleta.night2 : Paleta.violetSoft))
        }
        .accessibilityLabel(Self.ingles ? "Choose music" : "Elegir música")
    }
}

/// Botón de nota musical: activa o apaga la música (se guarda en `lc_music`). Va junto al de sonido.
public struct BotonMusica: View {
    @AppStorage(MusicaFondo.claveAjuste) private var activa = true
    private let etiquetaActiva: String
    private let etiquetaApagada: String
    private let sobreNoche: Bool

    public init(etiquetaActiva: String, etiquetaApagada: String, sobreNoche: Bool = true) {
        self.etiquetaActiva = etiquetaActiva
        self.etiquetaApagada = etiquetaApagada
        self.sobreNoche = sobreNoche
    }

    public var body: some View {
        Button {
            activa.toggle()
            MusicaFondo.sincronizar()
            if activa { Sonidos.tocar(.click) } else { Haptica.toque() }
        } label: {
            Image(systemName: activa ? "music.note" : "music.note.slash")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(sobreNoche ? Paleta.moonText : Paleta.violetInk)
                .frame(width: 48, height: 48)
                .background(Circle().fill(sobreNoche ? Paleta.night2 : Paleta.violetSoft))
        }
        .buttonStyle(PulsarEscala(sonido: nil))
        .accessibilityLabel(activa ? etiquetaActiva : etiquetaApagada)
    }
}
