import Foundation

/// Sonidos para dormir. Todos se sintetizan en el dispositivo: sin archivos de terceros ni créditos.
public enum SonidoDormir: String, CaseIterable, Identifiable, Sendable {
    case lluvia, grillos, mar, ruidoBlanco, cajaMusica

    public var id: String { rawValue }

    /// Largo del bucle en segundos (20–30 s). El mar y la caja de música calzan sus ciclos exactos en él.
    public var duracionBucle: Double {
        switch self {
        case .lluvia: return 24
        case .grillos: return 24
        case .mar: return 30 // 3 olas de 10 s
        case .ruidoBlanco: return 20
        case .cajaMusica: return 24 // 16 compases de 3/4 a 120 negras por minuto
        }
    }
}

/// Generador pseudoaleatorio determinista (SplitMix64): la misma semilla da el mismo sonido.
struct AzarDormir {
    private var estado: UInt64
    init(_ semilla: UInt64) { estado = semilla &+ 0x9E37_79B9_7F4A_7C15 }

    mutating func siguiente() -> UInt64 {
        estado = estado &+ 0x9E37_79B9_7F4A_7C15
        var z = estado
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// Uniforme en 0…1.
    mutating func uniforme() -> Double { Double(siguiente() >> 11) / Double(1 << 53) }
    /// Uniforme en -1…1.
    mutating func blanco() -> Double { uniforme() * 2 - 1 }
}

/// Síntesis pura (mono, Float32). Cada sonido sale como un bucle sin costura audible y con pico ≤ −6 dBFS.
public enum SintesisDormir {
    public static let tasa: Double = 44_100
    /// Pico de salida: −6 dBFS (deja margen bajo el tope de −3 dBFS que exigen las pruebas).
    public static let pico: Float = 0.5
    /// Fundido cruzado de la costura del bucle (segundos), para los sonidos de ruido.
    static let cruce: Double = 1.5

    /// Muestras del bucle. `duracion` y `tasa` se pueden acortar en las pruebas (más rápidas en Debug).
    public static func bucle(_ sonido: SonidoDormir, duracion: Double? = nil, tasa: Double = tasa,
                             semilla: UInt64 = 1) -> [Float] {
        let largo = duracion ?? sonido.duracionBucle
        let n = max(1, Int(largo * tasa))
        var azar = AzarDormir(semilla &+ UInt64(sonido.rawValue.hashValueEstable))
        let datos: [Float]
        switch sonido {
        case .lluvia: datos = cerrarBucle(lluvia(n + cruceMuestras(tasa, n), tasa: tasa, azar: &azar), largo: n)
        case .grillos: datos = cerrarBucle(grillos(n + cruceMuestras(tasa, n), tasa: tasa, azar: &azar), largo: n)
        case .ruidoBlanco: datos = cerrarBucle(ruidoSuave(n + cruceMuestras(tasa, n), tasa: tasa, azar: &azar), largo: n)
        case .mar: datos = cerrarBucle(mar(n + cruceMuestras(tasa, n), periodo: n, tasa: tasa, azar: &azar), largo: n)
        case .cajaMusica: datos = cajaMusica(n, tasa: tasa)
        }
        return normalizar(datos)
    }

    static func cruceMuestras(_ tasa: Double, _ n: Int) -> Int { min(Int(cruce * tasa), n / 2) }

    // MARK: Bucle y nivel

    /// Une la cola sobrante con el inicio (fundido de igual potencia): el último sample del bucle sigue
    /// sin salto en el primero, porque el inicio es la continuación real de la señal.
    static func cerrarBucle(_ a: [Float], largo n: Int) -> [Float] {
        let c = a.count - n
        guard c > 0 else { return Array(a.prefix(n)) }
        var salida = Array(a.prefix(n))
        for i in 0 ..< c {
            let x = (Double(i) + 0.5) / Double(c)
            let entra = Float(sin(x * .pi / 2)), sale = Float(cos(x * .pi / 2))
            salida[i] = a[i] * entra + a[n + i] * sale
        }
        return salida
    }

    /// Sin componente continua y con el pico en `pico`.
    static func normalizar(_ datos: [Float]) -> [Float] {
        guard !datos.isEmpty else { return datos }
        let media = datos.reduce(0, +) / Float(datos.count)
        let centrados = datos.map { $0 - media }
        let maximo = centrados.reduce(0) { max($0, abs($1)) }
        guard maximo > 0, maximo.isFinite else { return centrados.map { _ in 0 } }
        let g = pico / maximo
        return centrados.map { $0 * g }
    }

    // MARK: Generadores

    /// Paso bajo de un polo (coeficiente para la frecuencia de corte dada).
    static func coefPasoBajo(_ corte: Double, tasa: Double) -> Double { 1 - exp(-2 * .pi * corte / tasa) }

    /// Ruido blanco suave: blanco filtrado a ~2,5 kHz con un poco de grave. Menos áspero que el blanco puro.
    static func ruidoSuave(_ n: Int, tasa: Double, azar: inout AzarDormir) -> [Float] {
        let k1 = coefPasoBajo(2500, tasa: tasa), k2 = coefPasoBajo(6000, tasa: tasa)
        var y1 = 0.0, y2 = 0.0
        var salida = [Float](repeating: 0, count: n)
        for i in 0 ..< n {
            let b = azar.blanco()
            y1 += k1 * (b - y1)
            y2 += k2 * (y1 - y2)
            salida[i] = Float(y2 * 0.8 + y1 * 0.2)
        }
        return salida
    }

    /// Ruido rosa (filtro de Paul Kellet, versión económica).
    static func rosa(_ n: Int, azar: inout AzarDormir) -> [Double] {
        var b0 = 0.0, b1 = 0.0, b2 = 0.0
        var salida = [Double](repeating: 0, count: n)
        for i in 0 ..< n {
            let w = azar.blanco()
            b0 = 0.99765 * b0 + w * 0.0990460
            b1 = 0.96300 * b1 + w * 0.2965164
            b2 = 0.57000 * b2 + w * 1.0526913
            salida[i] = (b0 + b1 + b2 + w * 0.1848) * 0.2
        }
        return salida
    }

    /// Lluvia: rosa filtrado (tela de lluvia) y gotas cortas que caen al azar (~25 por segundo).
    static func lluvia(_ n: Int, tasa: Double, azar: inout AzarDormir) -> [Float] {
        let base = rosa(n, azar: &azar)
        let k = coefPasoBajo(3200, tasa: tasa)
        var y = 0.0
        var salida = [Float](repeating: 0, count: n)
        for i in 0 ..< n {
            y += k * (base[i] - y)
            salida[i] = Float(y)
        }
        // Gotas: un "tic" de ruido con caída rápida (5–15 ms), a volumen variable.
        let porSegundo = 25.0
        var t = 0.0
        while true {
            t += -log(max(1e-9, azar.uniforme())) / porSegundo
            let inicio = Int(t * tasa)
            guard inicio < n else { break }
            let largo = Int((0.005 + azar.uniforme() * 0.01) * tasa)
            let g = 0.04 + azar.uniforme() * 0.12
            let kg = coefPasoBajo(1500 + azar.uniforme() * 3500, tasa: tasa)
            var yg = 0.0
            for j in 0 ..< largo where inicio + j < n {
                yg += kg * (azar.blanco() - yg)
                let env = exp(-6 * Double(j) / Double(max(1, largo)))
                salida[inicio + j] += Float(yg * g * env * 4)
            }
        }
        return salida
    }

    /// Grillos: dos grillos (4,2 y 4,7 kHz) que cantan en trinos de 3–4 pulsos, sobre un fondo nocturno
    /// muy bajo. El tono es suave (seno con ataque y caída), nunca un pitido seco.
    static func grillos(_ n: Int, tasa: Double, azar: inout AzarDormir) -> [Float] {
        let fondo = rosa(n, azar: &azar)
        let k = coefPasoBajo(900, tasa: tasa)
        var y = 0.0
        var salida = [Float](repeating: 0, count: n)
        for i in 0 ..< n {
            y += k * (fondo[i] - y)
            salida[i] = Float(y * 0.25)
        }
        for (frecuencia, ganancia, ritmo) in [(4200.0, 0.22, 0.75), (4700.0, 0.14, 0.95)] {
            var t = azar.uniforme() * ritmo
            while true {
                let inicio = Int(t * tasa)
                guard inicio < n else { break }
                let pulsos = 3 + Int(azar.uniforme() * 2)
                let gTrino = ganancia * (0.7 + azar.uniforme() * 0.3)
                for p in 0 ..< pulsos {
                    let i0 = inicio + Int(Double(p) * 0.032 * tasa)
                    let largo = Int(0.018 * tasa)
                    for j in 0 ..< largo where i0 + j < n {
                        let x = Double(j) / Double(largo)
                        let env = sin(.pi * x) * sin(.pi * x)
                        let fase = 2 * .pi * frecuencia * Double(i0 + j) / tasa
                        salida[i0 + j] += Float(sin(fase) * env * gTrino)
                    }
                }
                t += ritmo * (0.8 + azar.uniforme() * 0.4)
            }
        }
        return salida
    }

    /// Mar: ruido marrón con olas lentas. Cada ola sube, rompe (se abre el filtro) y se retira.
    /// `periodo` = muestras del bucle: el número de olas es entero, así la costura cae en la misma fase.
    static func mar(_ n: Int, periodo: Int, tasa: Double, azar: inout AzarDormir) -> [Float] {
        let olas = max(1, Int((Double(periodo) / tasa / 10).rounded()))
        let largoOla = Double(periodo) / Double(olas)
        var marron = 0.0
        var y = 0.0
        var salida = [Float](repeating: 0, count: n)
        for i in 0 ..< n {
            marron = (marron + azar.blanco() * 0.02) * 0.998
            let fase = Double(i).truncatingRemainder(dividingBy: largoOla) / largoOla
            let ola = pow(0.5 - 0.5 * cos(2 * .pi * fase), 1.6) // 0…1, suave
            let corte = 300 + 2200 * ola
            y += coefPasoBajo(corte, tasa: tasa) * (marron + azar.blanco() * 0.004 * ola - y)
            salida[i] = Float(y * (0.25 + 0.75 * ola))
        }
        return salida
    }

    /// Caja de música: una nana propia en pentatónica de Do (no es una melodía con derechos), 3/4,
    /// timbre de campanita (fundamental + parciales inarmónicos que se apagan antes). Las colas que pasan
    /// del final se suman al inicio: el bucle es exacto, sin fundido.
    static func cajaMusica(_ n: Int, tasa: Double) -> [Float] {
        // Grados de la pentatónica (0 = Do5). Cada fila es un compás de 3 negras; -1 = silencio.
        let melodia: [[Int]] = [
            [4, 2, 0], [2, -1, 4], [5, 4, 2], [4, -1, -1],
            [2, 4, 5], [7, 5, 4], [2, 0, 2], [4, -1, -1],
            [4, 2, 0], [2, -1, 4], [5, 7, 5], [4, -1, 2],
            [0, 2, 4], [2, 0, -2], [0, -1, -1], [-1, -1, -1],
        ]
        let escala = [0.0, 2, 4, 7, 9] // pentatónica mayor (semitonos)
        func frecuencia(_ grado: Int) -> Double {
            let octava = Int(floor(Double(grado) / 5))
            let paso = escala[((grado % 5) + 5) % 5]
            return 523.25 * pow(2, (paso + Double(octava) * 12) / 12)
        }
        // Bajo de acompañamiento en el primer tiempo de cada compás (Do, Sol, La, Mi en ciclo).
        let bajos = [-5, -3, -2, -3]
        var salida = [Float](repeating: 0, count: n)
        let negras = melodia.count * 3
        let negra = Double(n) / Double(negras)
        func nota(_ grado: Int, en indiceNegra: Int, ganancia: Double, caida: Double) {
            let f = frecuencia(grado)
            let i0 = Int(Double(indiceNegra) * negra)
            let largo = Int(caida * 4 * tasa)
            let parciales: [(Double, Double, Double)] = [(1, 1, 1), (2.76, 0.35, 2.2), (5.40, 0.12, 3.5)]
            for j in 0 ..< largo {
                let t = Double(j) / tasa
                let ataque = min(1, t / 0.003)
                var v = 0.0
                for (m, g, r) in parciales {
                    v += sin(2 * .pi * f * m * t) * g * exp(-t * r / caida)
                }
                salida[(i0 + j) % n] += Float(v * ataque * ganancia)
            }
        }
        for (c, compas) in melodia.enumerated() {
            for (b, grado) in compas.enumerated() where grado != -1 {
                nota(grado, en: c * 3 + b, ganancia: 0.3, caida: 1.1)
            }
            nota(bajos[c % bajos.count], en: c * 3, ganancia: 0.16, caida: 1.6)
        }
        return salida
    }
}

private extension String {
    /// Hash estable entre ejecuciones (el `hashValue` de Swift cambia en cada arranque).
    var hashValueEstable: Int {
        var h: UInt64 = 1_469_598_103_934_665_603
        for b in utf8 { h = (h ^ UInt64(b)) &* 1_099_511_628_211 }
        return Int(truncatingIfNeeded: h & 0x7FFF_FFFF)
    }
}
