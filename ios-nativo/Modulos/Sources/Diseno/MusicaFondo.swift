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
    public static let nivelBase: Float = 0.22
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

/// Motor de la música: un AVAudioEngine propio con un nodo que recibe un compás tras otro.
final class MotorMusica {
    static let compartido = MotorMusica()

    var seccion: SeccionMusical = .calida
    var dormir = false
    var narrando = false

    private let motor = AVAudioEngine()
    private let nodo = AVAudioPlayerNode()
    private let formato = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: SintesisMusica.tasa, channels: 1, interleaved: false)!
    private let cola = DispatchQueue(label: "lunacuento.musica", qos: .utility)
    private let semillaBase = UInt64.random(in: 1 ... UInt64.max)

    private var quiere = false
    private var generacion = 0
    private var indice = 0
    private var pendientes = 0
    private var colaRender: [Float] = [] // solo se toca en `cola`
    private var temporizador: Timer?
    private var nivelActual: Float = 0

    /// Reintentos tras un fallo de arranque: al primer toque, al volver a estar activa y 1 s después.
    static let maxReintentos = 3
    private var fallo = false
    private var reintentos = 0
    private var reintentoProgramado = false
    /// Cuántos compases se han entregado al nodo (contador de DEBUG y pruebas).
    private(set) var buffersProgramados = 0
    private let registro = Logger(subsystem: "com.lunacuento.app", category: "musica")

    var estado: MusicaFondo.Estado {
        MusicaFondo.Estado(corriendo: motor.isRunning, buffersProgramados: buffersProgramados,
                           nivel: nivelActual, reintentos: reintentos, fallo: fallo)
    }

    private init() {
        motor.attach(nodo)
        motor.connect(nodo, to: motor.mainMixerNode, format: formato)
        nodo.volume = 0
        let centro = NotificationCenter.default
        centro.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.pausarSuave()
        }
        centro.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self, self.quiere else { return }
            self.reintentos = 0 // volver a la app da otra tanda de reintentos
            self.reanudar()
        }
        centro.addObserver(forName: .AVAudioEngineConfigurationChange, object: motor, queue: .main) { [weak self] _ in
            guard let self, self.quiere else { return }
            self.reanudar()
        }
    }

    func iniciar() {
        quiere = true
        reanudar()
    }

    func detener() {
        quiere = false
        fundir(a: 0, duracion: 0.5) { [weak self] in
            guard let self, !self.quiere else { return }
            self.generacion += 1
            self.nodo.stop()
            self.motor.pause()
        }
    }

    /// (Re)arranca el motor y vuelve a llenar la cola de compases. Orden: sesión `.ambient` activa →
    /// motor corriendo → `nodo.play()` → compases → fundido al nivel (nunca se queda en 0).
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
        generacion += 1
        pendientes = 0
        nodo.stop()
        nodo.play()
        rellenar()
        fundir(a: max(0.01, MusicaFondo.nivel(dormir: dormir, narrando: narrando)), duracion: 0.5)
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
        fundir(a: 0, duracion: 0.5) { [weak self] in
            guard let self else { return }
            self.generacion += 1
            self.nodo.pause()
        }
    }

    func aplicarNivel(duracion: Double) {
        guard quiere else { return }
        fundir(a: MusicaFondo.nivel(dormir: dormir, narrando: narrando), duracion: duracion)
    }

    private func fundir(a meta: Float, duracion: Double, alTerminar: (() -> Void)? = nil) {
        temporizador?.invalidate()
        let pasos = max(1, Int(duracion / 0.03))
        let inicio = nivelActual
        var k = 0
        temporizador = Timer.scheduledTimer(withTimeInterval: duracion / Double(pasos), repeats: true) { [weak self] t in
            guard let self else { t.invalidate(); return }
            k += 1
            self.nivelActual = inicio + (meta - inicio) * Float(k) / Float(pasos)
            self.nodo.volume = self.nivelActual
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
                        if self.quiere { self.rellenar() }
                    }
                }
            }
        }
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
