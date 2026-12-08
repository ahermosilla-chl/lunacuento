import Foundation
import CoreGraphics

/// Resultado de soltar una pieza.
public enum ResultadoSoltar: Equatable, Sendable {
    case encajo
    case libre
}

/// Estado de un puzzle en curso. Lógica pura y serializable.
/// Las posiciones son la esquina superior izquierda de cada pieza, en unidades de lado de pieza
/// (el tablero va de (0, 0) a (columnas, filas)), así que no dependen del tamaño de pantalla.
public struct EstadoPuzzle: Codable, Equatable, Sendable {
    public let dificultad: Dificultad
    public let semilla: UInt64
    public private(set) var posiciones: [CGPoint]
    public private(set) var encajadas: [Bool]

    /// Imán: la pieza encaja si queda a menos de este tramo de su sitio (fracción del lado de la pieza).
    public static let tolerancia: CGFloat = 0.2

    public init(dificultad: Dificultad, semilla: UInt64, bordesPrimero: Bool = false) {
        self.dificultad = dificultad
        self.semilla = semilla
        posiciones = Array(repeating: .zero, count: dificultad.piezas)
        encajadas = Array(repeating: false, count: dificultad.piezas)
        repartir(bordesPrimero: bordesPrimero)
    }

    public var columnas: Int { dificultad.columnas }
    public var filas: Int { dificultad.filas }
    public var total: Int { dificultad.piezas }
    public var colocadas: Int { encajadas.filter { $0 }.count }
    public var completo: Bool { !encajadas.isEmpty && encajadas.allSatisfy { $0 } }

    /// Sitio de una pieza en el tablero.
    public func destino(de indice: Int) -> CGPoint {
        CGPoint(x: CGFloat(indice % columnas), y: CGFloat(indice / columnas))
    }

    public func fila(de indice: Int) -> Int { indice / columnas }
    public func columna(de indice: Int) -> Int { indice % columnas }

    /// Pieza de borde: toca un lado del tablero.
    public func esBorde(_ indice: Int) -> Bool {
        let f = fila(de: indice), c = columna(de: indice)
        return f == 0 || c == 0 || f == filas - 1 || c == columnas - 1
    }

    public func distanciaAlDestino(_ indice: Int) -> CGFloat {
        let d = destino(de: indice), p = posiciones[indice]
        return hypot(p.x - d.x, p.y - d.y)
    }

    public func estaCerca(_ indice: Int) -> Bool {
        distanciaAlDestino(indice) <= Self.tolerancia
    }

    /// Mueve una pieza suelta. Las encajadas no se mueven.
    public mutating func mover(_ indice: Int, a punto: CGPoint) {
        guard indices.contains(indice), !encajadas[indice] else { return }
        posiciones[indice] = punto
    }

    /// Suelta una pieza: si está cerca de su sitio, se pega y queda bloqueada.
    @discardableResult
    public mutating func soltar(_ indice: Int) -> ResultadoSoltar {
        guard indices.contains(indice), !encajadas[indice] else { return .libre }
        guard estaCerca(indice) else { return .libre }
        encajar(indice)
        return .encajo
    }

    /// Coloca la pieza en su sitio (también para la acción de accesibilidad "Colocar en su lugar").
    public mutating func encajar(_ indice: Int) {
        guard indices.contains(indice) else { return }
        posiciones[indice] = destino(de: indice)
        encajadas[indice] = true
    }

    private var indices: Range<Int> { 0 ..< total }

    // MARK: Bandeja

    /// Altura de la bandeja (en piezas) y huecos por fila.
    public static func huecosPorFila(_ dificultad: Dificultad) -> Int {
        Int((Double(dificultad.columnas) * 1.5).rounded(.up))
    }

    public static func filasBandeja(_ dificultad: Dificultad) -> Int {
        let huecos = huecosPorFila(dificultad)
        return (dificultad.piezas + huecos - 1) / huecos
    }

    /// Tamaño del mundo (tablero más bandeja) en unidades de pieza, sin contar el margen de lengüetas.
    public static func tamanoMundo(_ dificultad: Dificultad) -> CGSize {
        CGSize(width: CGFloat(dificultad.columnas),
               height: CGFloat(dificultad.filas) + 0.6 + CGFloat(filasBandeja(dificultad)))
    }

    /// Orden en que las piezas sueltas ocupan los huecos de la bandeja. Con `bordesPrimero`,
    /// las piezas de borde van antes que las de dentro.
    public func ordenBandeja(bordesPrimero: Bool) -> [Int] {
        var azar = GeneradorSemilla(semilla: semilla &+ (bordesPrimero ? 1 : 0))
        var sueltas = (0 ..< total).filter { !encajadas[$0] }
        sueltas.shuffle(using: &azar)
        if bordesPrimero {
            sueltas = sueltas.filter { esBorde($0) } + sueltas.filter { !esBorde($0) }
        }
        return sueltas
    }

    /// Reparte las piezas sueltas en la bandeja, bajo el tablero. Las ya encajadas no se tocan.
    public mutating func repartir(bordesPrimero: Bool) {
        var azar = GeneradorSemilla(semilla: semilla &+ 99)
        let huecos = Self.huecosPorFila(dificultad)
        let pasoX = huecos > 1 ? CGFloat(columnas - 1) / CGFloat(huecos - 1) : 0
        let y0 = CGFloat(filas) + 0.6
        for (orden, indice) in ordenBandeja(bordesPrimero: bordesPrimero).enumerated() {
            let fila = orden / huecos, hueco = orden % huecos
            let vaiven = CGFloat(Int(azar.next() % 21) - 10) / 100 // ±0,10
            let x = min(max(CGFloat(hueco) * pasoX + vaiven, 0), CGFloat(columnas - 1))
            posiciones[indice] = CGPoint(x: x, y: y0 + CGFloat(fila) + (hueco % 2 == 0 ? 0 : 0.05))
        }
    }
}

extension EstadoPuzzle {
    /// Semilla estable por imagen y dificultad (FNV-1a: `hashValue` cambia en cada arranque).
    public static func semilla(imagen: String, dificultad: Dificultad) -> UInt64 {
        var h: UInt64 = 0xCBF2_9CE4_8422_2325
        for byte in "\(imagen)#\(dificultad.rawValue)".utf8 {
            h = (h ^ UInt64(byte)) &* 0x0000_0100_0000_01B3
        }
        return h
    }

    /// Empieza de cero con las mismas piezas.
    public mutating func reiniciar(bordesPrimero: Bool = false) {
        encajadas = Array(repeating: false, count: total)
        repartir(bordesPrimero: bordesPrimero)
    }
}
