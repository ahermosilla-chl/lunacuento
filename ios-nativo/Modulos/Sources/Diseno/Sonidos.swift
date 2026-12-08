import AVFoundation
import QuartzCore
import SwiftUI
import UIKit

/// Los sonidos de Lunacuento. Se sintetizan en el dispositivo; un `.m4a` opcional con el mismo nombre en
/// `Resources/Sonidos` lo reemplaza (ver `ArchivosSonido`).
public enum Sonido: String, CaseIterable, Sendable {
    /// Botones, chips, íconos.
    case click
    /// Tocar un libro.
    case pop
    /// Pasar página (papel).
    case page
    /// La tapa del libro se abre (campanitas).
    case open
    /// Rellenar una zona al pintar.
    case paint
    /// Soltar una pincelada.
    case brush
    /// Terminar un cuento.
    case celebrate
    /// Arpegio brillante con destello: encajar una pieza, abrir algo especial.
    case magia
    /// Transiciones.
    case whoosh
    /// Toque en estrellas.
    case chispa
    /// Tomar una pieza (empezar a arrastrarla).
    case piezaTomar = "pieza_tomar"
    /// Soltar una pieza fuera de su lugar.
    case piezaSoltar = "pieza_soltar"
    /// Una pieza encaja.
    case piezaEncaja = "pieza_encaja"
    /// Pantalla de arranque con el logo (~4 s).
    case introMagia = "intro_magia"
    /// El Inicio entra en cascada (~1,5 s).
    case entradaInicio = "entrada_inicio"
    /// Trofeo del Puzzle: mientras se arma, fanfarria y vivas al completarse.
    case trofeoArma = "trofeo_arma"
    case trofeoFanfarria = "trofeo_fanfarria"
    case trofeoVivas = "trofeo_vivas"
}

/// Síntesis pura de las muestras (mono, Float32): sin audio de sistema, así se puede probar.
/// Port de `src/lib/sound.ts` (ver `docs/sonidos.md`).
public enum SintesisSonidos {
    public static let tasa: Double = 44_100
    /// Volumen maestro suave (como en la web: 0,22; algo más en el iPhone por sus altavoces pequeños).
    public static let volumenMaestro: Float = 0.35

    private enum Onda { case seno, triangulo }

    private struct Mezcla {
        var datos: [Float]

        init(duracion: Double) {
            datos = Array(repeating: 0, count: max(1, Int(duracion * SintesisSonidos.tasa)))
        }

        /// Una voz con ataque y caída exponenciales (como las rampas de Web Audio).
        mutating func voz(_ t0: Double, dur: Double, ganancia: Double, ataque: Double, onda: Onda,
                          frecuencia: (Double) -> Double) {
            let inicio = Int(t0 * SintesisSonidos.tasa)
            let n = Int(dur * SintesisSonidos.tasa)
            let nA = max(1, Int(ataque * SintesisSonidos.tasa))
            guard n > nA, inicio < datos.count else { return }
            let piso = 0.0001
            let subida = pow(ganancia / piso, 1 / Double(nA))
            let bajada = pow(piso / ganancia, 1 / Double(n - nA))
            var env = piso
            var fase = 0.0
            for i in 0 ..< n where inicio + i < datos.count {
                env *= i < nA ? subida : bajada
                fase += frecuencia(Double(i) / SintesisSonidos.tasa) / SintesisSonidos.tasa
                let v: Double
                switch onda {
                case .seno: v = sin(2 * .pi * fase)
                case .triangulo: v = 4 * abs(fase - floor(fase + 0.5)) - 1
                }
                datos[inicio + i] += Float(v * env)
            }
        }

        /// Nota suave; con `campana`, suma un parcial inarmónico (×2,76).
        mutating func tono(_ t0: Double, _ f: Double, _ dur: Double, _ ganancia: Double, onda: Onda = .seno,
                           hasta: Double? = nil, campana: Bool = false) {
            voz(t0, dur: dur, ganancia: ganancia, ataque: 0.012, onda: onda) { t in
                guard let meta = hasta else { return f }
                return f * pow(meta / f, min(t / (dur * 0.8), 1))
            }
            if campana {
                voz(t0, dur: dur * 0.55, ganancia: ganancia * 0.35, ataque: 0.01, onda: .seno) { _ in f * 2.76 }
            }
        }

        /// Ruido filtrado (papel, pincelada, destello). Determinista: mismo sonido cada vez.
        mutating func ruido(_ t0: Double, _ dur: Double, _ ganancia: Double, _ f0: Double, _ f1: Double, q: Double = 1.2) {
            let tasa = SintesisSonidos.tasa
            let inicio = Int(t0 * tasa)
            let n = Int(dur * tasa)
            guard n > 0, inicio < datos.count else { return }
            let bajada = pow(0.0001 / ganancia, 1 / Double(n))
            var env = ganancia
            var azar = UInt64(truncatingIfNeeded: inicio) &* 0x9E37_79B9_7F4A_7C15 &+ 12345
            var x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0
            var b0 = 0.0, b2 = 0.0, a1 = 0.0, a2 = 0.0
            for i in 0 ..< n where inicio + i < datos.count {
                if i % 32 == 0 {
                    let f = min(f0 * pow(f1 / f0, Double(i) / Double(n)), tasa * 0.45)
                    let w0 = 2 * Double.pi * f / tasa
                    let alfa = sin(w0) / (2 * q)
                    let a0 = 1 + alfa
                    b0 = alfa / a0; b2 = -alfa / a0
                    a1 = -2 * cos(w0) / a0; a2 = (1 - alfa) / a0
                }
                azar = azar &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
                let blanco = Double(Int64(bitPattern: azar) >> 11) / Double(1 << 52) // -1…1
                let x = blanco * (1 - Double(i) / Double(n))
                let y = b0 * x + b2 * x2 - a1 * y1 - a2 * y2
                x2 = x1; x1 = x; y2 = y1; y1 = y
                datos[inicio + i] += Float(y * env)
                env *= bajada
            }
        }
    }

    private static let C5 = 523.25, E5 = 659.25, G5 = 783.99, C6 = 1046.5, E6 = 1318.5, G6 = 1568.0, C7 = 2093.0, E7 = 2637.0

    /// Muestras de un sonido, con volumen maestro y limitador suave: nunca pasan de ±1.
    public static func muestras(_ sonido: Sonido) -> [Float] {
        // Respaldo sintetizado de los sonidos que normalmente vienen grabados.
        switch sonido {
        case .piezaTomar: return muestras(.pop)
        case .piezaSoltar: return muestras(.click)
        case .piezaEncaja: return muestras(.magia)
        case .introMagia: return muestras(.open)
        case .entradaInicio: return muestras(.whoosh)
        case .trofeoArma: return muestras(.open)
        case .trofeoFanfarria: return muestras(.celebrate)
        case .trofeoVivas: return muestras(.chispa)
        default: break
        }
        var m: Mezcla
        switch sonido {
        case .click:
            m = Mezcla(duracion: 0.15)
            m.tono(0, 540, 0.07, 0.07, onda: .triangulo)
        case .pop:
            m = Mezcla(duracion: 0.25)
            m.tono(0, 340, 0.12, 0.16, hasta: 640)
            m.tono(0.05, 900, 0.1, 0.05)
        case .page:
            m = Mezcla(duracion: 0.35)
            m.ruido(0, 0.24, 0.16, 1500, 3800, q: 0.9)
            m.tono(0, 150, 0.09, 0.05, hasta: 90)
        case .open:
            m = Mezcla(duracion: 2.3)
            for (i, f) in [C6, E6, G6, C7, E6 * 2].enumerated() { m.tono(0.18 + Double(i) * 0.16, f, 1.1, 0.09, campana: true) }
            m.ruido(0.1, 1.2, 0.05, 2500, 7000, q: 0.6)
            m.tono(0, 196, 0.5, 0.05, onda: .triangulo)
        case .paint:
            m = Mezcla(duracion: 0.3)
            m.tono(0, 280, 0.16, 0.12, hasta: 880)
            m.tono(0.05, 1100, 0.08, 0.04)
        case .brush:
            m = Mezcla(duracion: 0.25)
            m.ruido(0, 0.14, 0.09, 900, 1700, q: 1.5)
        case .celebrate:
            m = Mezcla(duracion: 2.0)
            for (i, f) in [C5, E5, G5, C6].enumerated() { m.tono(Double(i) * 0.16, f, 0.5, 0.1, onda: .triangulo, campana: true) }
            for (i, f) in [E6, G6, C7].enumerated() { m.tono(0.7 + Double(i) * 0.12, f, 0.9, 0.07, campana: true) }
            m.ruido(0.65, 0.9, 0.04, 3000, 8000, q: 0.7)
        case .magia:
            m = Mezcla(duracion: 1.3)
            for (i, f) in [C6, E6, G6, C7, E7].enumerated() { m.tono(Double(i) * 0.07, f, 0.7, 0.085, campana: true) }
            m.ruido(0.05, 0.6, 0.05, 3000, 9000, q: 0.7)
        case .whoosh:
            m = Mezcla(duracion: 0.5)
            m.ruido(0, 0.35, 0.14, 400, 3000, q: 0.6)
            m.ruido(0.05, 0.3, 0.06, 2500, 800, q: 0.8)
        case .chispa:
            m = Mezcla(duracion: 0.7)
            for (i, f) in [G6, C7, E7].enumerated() { m.tono(Double(i) * 0.06, f, 0.35, 0.07, campana: true) }
            m.ruido(0, 0.2, 0.04, 5000, 9000, q: 0.8)
        case .piezaTomar, .piezaSoltar, .piezaEncaja, .introMagia, .entradaInicio,
             .trofeoArma, .trofeoFanfarria, .trofeoVivas:
            return [] // ya resueltos arriba
        }
        return limitar(m.datos)
    }

    /// Limitador suave y salida con fundido corto: nunca pasa de ±1.
    private static func limitar(_ datos: [Float]) -> [Float] {
        var salida = datos
        let cola = min(salida.count, 220)
        for i in 0 ..< salida.count {
            var v = tanh(salida[i] * volumenMaestro * 2) // limitador suave (el "compresor")
            if i >= salida.count - cola { v *= Float(salida.count - i) / Float(cola) }
            salida[i] = v
        }
        return salida
    }

    /// Semitonos de cada paso del clic: pentatónica mayor en dos octavas (sube al encadenar toques).
    public static let semitonosClic = [0, 2, 4, 7, 9, 12, 14, 16]

    public static func frecuenciaClic(paso: Int) -> Double {
        let p = max(0, min(paso, semitonosClic.count - 1))
        return 540 * pow(2, Double(semitonosClic[p]) / 12)
    }

    /// El clic de siempre, con el tono del paso elegido (paso 0 = el clic base de 540 Hz).
    public static func muestrasClic(paso: Int) -> [Float] {
        var m = Mezcla(duracion: 0.15)
        m.tono(0, frecuenciaClic(paso: paso), 0.07, 0.07, onda: .triangulo)
        return limitar(m.datos)
    }
}

/// Curva del tono de los clics: sube un paso si se toca de nuevo en menos de 0,6 s, vuelve a la base tras
/// 1 s sin tocar y nunca repite exactamente el mismo paso dos veces seguidas. Pura (el tiempo se pasa).
public struct CurvaClic: Equatable {
    public static let subeSiMenosDe = 0.6
    public static let reiniciaTras = 1.0
    public static let ultimoPaso = SintesisSonidos.semitonosClic.count - 1

    private var paso = 0
    private var ultimoTiempo: Double?
    private var ultimoDevuelto: Int?

    public init() {}

    public mutating func siguiente(ahora: Double) -> Int {
        var candidato = paso
        if let t = ultimoTiempo {
            let dt = ahora - t
            if dt > Self.reiniciaTras {
                candidato = 0
            } else if dt < Self.subeSiMenosDe {
                candidato = paso >= Self.ultimoPaso ? Self.ultimoPaso - 2 : paso + 1
            }
        }
        if candidato == ultimoDevuelto { candidato = candidato == 0 ? 1 : candidato - 1 }
        paso = candidato
        ultimoTiempo = ahora
        ultimoDevuelto = candidato
        return candidato
    }
}

/// Sonidos grabados opcionales: si existe `Resources/Sonidos/<nombre>.m4a` en el módulo Diseno se usa ese
/// archivo; si no (o no se puede leer), la síntesis de siempre.
public enum ArchivosSonido {
    public static let carpeta = "Sonidos"
    public static let extension_ = "m4a"

    /// URL del archivo grabado de un sonido, si está en el paquete.
    public static func url(_ sonido: Sonido, bundle: Bundle? = nil) -> URL? {
        (bundle ?? .module).url(forResource: sonido.rawValue, withExtension: extension_, subdirectory: carpeta)
    }

    /// URL de cualquier archivo de la carpeta de sonidos (bucles, efectos sin enum).
    public static func urlArchivo(_ nombre: String) -> URL? {
        Bundle.module.url(forResource: nombre, withExtension: extension_, subdirectory: carpeta)
    }

    /// Muestras del sonido: las del archivo grabado (mono, 44,1 kHz) o, si falta, las sintetizadas.
    public static func muestras(_ sonido: Sonido, bundle: Bundle? = nil) -> [Float] {
        if let url = url(sonido, bundle: bundle), let grabadas = leer(url), !grabadas.isEmpty { return grabadas }
        return SintesisSonidos.muestras(sonido)
    }

    /// Lee y convierte un archivo de audio a mono Float32 a la tasa de la síntesis.
    static func leer(_ url: URL) -> [Float]? {
        guard let archivo = try? AVAudioFile(forReading: url),
              let destino = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: SintesisSonidos.tasa, channels: 1, interleaved: false),
              let conversor = AVAudioConverter(from: archivo.processingFormat, to: destino),
              let entrada = AVAudioPCMBuffer(pcmFormat: archivo.processingFormat, frameCapacity: AVAudioFrameCount(archivo.length)),
              (try? archivo.read(into: entrada)) != nil else { return nil }
        let capacidad = AVAudioFrameCount(Double(entrada.frameLength) * destino.sampleRate / archivo.processingFormat.sampleRate) + 1024
        guard let salida = AVAudioPCMBuffer(pcmFormat: destino, frameCapacity: capacidad) else { return nil }
        var entregado = false
        var error: NSError?
        conversor.convert(to: salida, error: &error) { _, estado in
            if entregado { estado.pointee = .endOfStream; return nil }
            entregado = true
            estado.pointee = .haveData
            return entrada
        }
        guard error == nil, let canal = salida.floatChannelData?[0] else { return nil }
        return Array(UnsafeBufferPointer(start: canal, count: Int(salida.frameLength))).map { max(-1, min(1, $0)) }
    }
}

/// Háptica ligera para los toques.
public enum Haptica {
    private static let ligero = UIImpactFeedbackGenerator(style: .light)

    public static func toque() {
        ligero.impactOccurred(intensity: 0.6)
        ligero.prepare()
    }
}

/// Reproduce los sonidos. Respeta el interruptor de silencio y no corta la música (`.ambient`).
/// Se usa desde el hilo principal. El ajuste se guarda en `lc_sound`; apagado, no se crea ningún sonido.
public enum Sonidos {
    public static let claveAjuste = "lc_sound"

    /// Solo para pruebas.
    static var defaults: UserDefaults = .standard
    static var sinMotor = false
    public private(set) static var reproducciones = 0
    private static var curvaClic = CurvaClic()
    /// Con `click.m4a` se usa el archivo tal cual (sin la curva de tonos del clic sintetizado).
    private static let hayClicGrabado = ArchivosSonido.url(.click) != nil

    public static var activado: Bool {
        get { defaults.object(forKey: claveAjuste) as? Bool ?? true }
        set { defaults.set(newValue, forKey: claveAjuste) }
    }

    /// Suena si el sonido está activo (también con "Reducir movimiento").
    public static func reproducir(_ sonido: Sonido) {
        if !sinMotor { MusicaFondo.reintentarSiFallo() } // el primer toque reanima la música si no arrancó
        guard activado else { return }
        reproducciones += 1
        guard !sinMotor else { return }
        if sonido == .click, !hayClicGrabado {
            MotorSonidos.compartido.reproducirClic(paso: curvaClic.siguiente(ahora: CACurrentMediaTime()))
        } else {
            MotorSonidos.compartido.reproducir(sonido)
        }
    }

    /// Ya no cambia nada: la sesión queda en `.playback` todo el tiempo (desactivarla o volver a `.ambient`
    /// al terminar la narración cortaba la música de fondo al pasar página).
    public static func restaurarSesionAmbiente() {}

    /// Sonido más háptica ligera (los toques de botones).
    public static func tocar(_ sonido: Sonido, haptica: Bool = true) {
        reproducir(sonido)
        if haptica, !sinMotor { Haptica.toque() }
    }
}

/// Lo mínimo de la sesión de audio que usa el motor (así se puede probar sin hardware).
protocol SesionAudio {
    var categoriaActual: AVAudioSession.Category { get }
    func usarAmbient() throws
    func usarPlayback() throws
    func activar() throws
    func desactivarAvisandoAOtros() throws
}

extension AVAudioSession: SesionAudio {
    var categoriaActual: AVAudioSession.Category { category }
    func usarAmbient() throws { try setCategory(.ambient, mode: .default, options: []) }
    func usarPlayback() throws { try setCategory(.playback, mode: .default, options: []) }
    func activar() throws { try setActive(true, options: []) }
    func desactivarAvisandoAOtros() throws { try setActive(false, options: .notifyOthersOnDeactivation) }
}

/// Para otros módulos (el narrador): prepara la sesión compartida sin cambiarla si ya está lista.
public enum PreparacionSesionPublica {
    public static func preparar() throws { try PreparacionSesion.preparar(AVAudioSession.sharedInstance()) }
}

enum PreparacionSesion {
    /// Pone la sesión lista: `.playback` (sigue con la pantalla bloqueada: noche de cuentos) y activa.
    /// Si ya está en `.playback` no toca la categoría (cambiarla con el motor andando corta la música).
    static func preparar(_ sesion: SesionAudio) throws {
        if sesion.categoriaActual != .playback { try sesion.usarPlayback() }
        try sesion.activar()
    }

    /// Tras la narración: de `.playback` vuelve a `.ambient`. Devuelve true si hizo el cambio.
    @discardableResult
    static func restaurarAmbiente(_ sesion: SesionAudio) -> Bool {
        guard sesion.categoriaActual == .playback else { return false }
        try? sesion.desactivarAvisandoAOtros()
        try? sesion.usarAmbient()
        return true
    }
}

final class MotorSonidos {
    static let compartido = MotorSonidos()

    private let motor = AVAudioEngine()
    private var nodos: [AVAudioPlayerNode] = []
    private var siguiente = 0
    private var buffers: [Sonido: AVAudioPCMBuffer] = [:]
    private var clics: [Int: AVAudioPCMBuffer] = [:]
    private var listo = false
    private let formato = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: SintesisSonidos.tasa, channels: 1, interleaved: false)!

    private init() {
        for _ in 0 ..< 4 {
            let nodo = AVAudioPlayerNode()
            motor.attach(nodo)
            motor.connect(nodo, to: motor.mainMixerNode, format: formato)
            nodos.append(nodo)
        }
        let centro = NotificationCenter.default
        centro.addObserver(forName: .AVAudioEngineConfigurationChange, object: motor, queue: .main) { [weak self] _ in self?.listo = false }
        centro.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] _ in self?.listo = false }
    }

    private func preparar() -> Bool {
        if listo, motor.isRunning { return true }
        do {
            try PreparacionSesion.preparar(AVAudioSession.sharedInstance())
            try motor.start()
            listo = true
        } catch {
            listo = false
        }
        return listo
    }

    func restaurarAmbiente() {
        if PreparacionSesion.restaurarAmbiente(AVAudioSession.sharedInstance()) { listo = false }
    }

    private func buffer(_ sonido: Sonido) -> AVAudioPCMBuffer? {
        if let guardado = buffers[sonido] { return guardado }
        let muestras = ArchivosSonido.muestras(sonido) // grabado si existe; si no, sintetizado
        guard let b = AVAudioPCMBuffer(pcmFormat: formato, frameCapacity: AVAudioFrameCount(muestras.count)),
              let canal = b.floatChannelData?[0] else { return nil }
        b.frameLength = AVAudioFrameCount(muestras.count)
        for (i, v) in muestras.enumerated() { canal[i] = v }
        buffers[sonido] = b
        return b
    }

    private func crear(_ muestras: [Float]) -> AVAudioPCMBuffer? {
        guard let b = AVAudioPCMBuffer(pcmFormat: formato, frameCapacity: AVAudioFrameCount(muestras.count)),
              let canal = b.floatChannelData?[0] else { return nil }
        b.frameLength = AVAudioFrameCount(muestras.count)
        for (i, v) in muestras.enumerated() { canal[i] = v }
        return b
    }

    func reproducirClic(paso: Int) {
        guard preparar() else { return }
        let b: AVAudioPCMBuffer
        if let guardado = clics[paso] { b = guardado } else if let nuevo = crear(SintesisSonidos.muestrasClic(paso: paso)) {
            clics[paso] = nuevo
            b = nuevo
        } else { return }
        tocar(b)
    }

    func reproducir(_ sonido: Sonido) {
        guard preparar(), let b = buffer(sonido) else { return }
        tocar(b)
    }

    private func tocar(_ b: AVAudioPCMBuffer) {
        let nodo = nodos[siguiente]
        siguiente = (siguiente + 1) % nodos.count
        nodo.scheduleBuffer(b, at: nil, options: [], completionHandler: nil)
        if !nodo.isPlaying { nodo.play() }
    }
}

public extension View {
    /// Suena (y vibra suave) al tocar este elemento.
    func sonido(_ sonido: Sonido, haptica: Bool = true) -> some View {
        simultaneousGesture(TapGesture().onEnded { Sonidos.tocar(sonido, haptica: haptica) })
    }
}
