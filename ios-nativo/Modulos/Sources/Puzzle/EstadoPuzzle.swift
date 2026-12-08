import Foundation
import CoreGraphics

/// Resultado de soltar una pieza.
public enum ResultadoSoltar: Equatable, Sendable {
    case encajo
    case libre
}

/// Dónde va la bandeja de piezas sueltas: debajo del tablero (pantalla alta) o a su derecha (pantalla ancha).
public enum Disposicion: String, Codable, Sendable {
    case debajo
    case alLado
}

/// Estado de un puzzle en curso. Lógica pura y serializable.
/// Las posiciones son la esquina superior izquierda de cada pieza, en unidades de lado de pieza
/// (el tablero va de (0, 0) a (columnas, filas)), así que no dependen del tamaño de pantalla.
public struct EstadoPuzzle: Codable, Equatable, Sendable {
    public let dificultad: Dificultad
    public let semilla: UInt64
    public private(set) var posiciones: [CGPoint]
    public private(set) var encajadas: [Bool]
    /// Se guarda con el avance: al reanudar, la bandeja sigue ordenada igual.
    public private(set) var bordesPrimero: Bool
    public private(set) var disposicion: Disposicion

    public init(dificultad: Dificultad, semilla: UInt64, bordesPrimero: Bool = false, disposicion: Disposicion = .debajo) {
        self.dificultad = dificultad
        self.semilla = semilla
        self.bordesPrimero = bordesPrimero
        self.disposicion = disposicion
        posiciones = Array(repeating: .zero, count: dificultad.piezas)
        encajadas = Array(repeating: false, count: dificultad.piezas)
        repartir(bordesPrimero: bordesPrimero)
    }

    public var columnas: Int { dificultad.columnas }
    public var filas: Int { dificultad.filas }
    public var total: Int { dificultad.piezas }
    public var colocadas: Int { encajadas.filter { $0 }.count }
    public var completo: Bool { !encajadas.isEmpty && encajadas.allSatisfy { $0 } }

    /// Imán de esta dificultad (fracción del lado de la pieza).
    public var tolerancia: CGFloat { dificultad.tolerancia }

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
        distanciaAlDestino(indice) <= tolerancia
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

    // MARK: Pista

    /// Esquina del tablero: toca dos lados a la vez.
    public func esEsquina(_ indice: Int) -> Bool {
        let f = fila(de: indice), c = columna(de: indice)
        return (f == 0 || f == filas - 1) && (c == 0 || c == columnas - 1)
    }

    /// Pieza que conviene mostrar como pista: siempre una suelta; primero esquinas, luego bordes y al final
    /// el interior. Dentro de cada grupo, la de menor número (determinista: la misma pista hasta que se coloque).
    public func siguientePista() -> Int? {
        let sueltas = (0 ..< total).filter { !encajadas[$0] }
        func rango(_ i: Int) -> Int { esEsquina(i) ? 0 : (esBorde(i) ? 1 : 2) }
        return sueltas.min { (rango($0), $0) < (rango($1), $1) }
    }

    // MARK: Bandeja

    /// Huecos por fila de la bandeja: uno por columna del tablero, a paso de 1,0 lado (sin solape).
    public static func huecosPorFila(_ dificultad: Dificultad) -> Int {
        dificultad.columnas
    }

    public static func filasBandeja(_ dificultad: Dificultad) -> Int {
        let huecos = huecosPorFila(dificultad)
        return (dificultad.piezas + huecos - 1) / huecos
    }

    /// Hueco entre el tablero y la bandeja, en lados de pieza.
    public static let separacionBandeja: CGFloat = 0.6

    /// Tamaño del mundo (tablero más bandeja) en unidades de pieza, sin contar el margen de lengüetas.
    /// El mundo crece en alto (bandeja debajo) o en ancho (bandeja al lado) para que quepan todas sin solapar.
    public static func tamanoMundo(_ dificultad: Dificultad, disposicion: Disposicion = .debajo) -> CGSize {
        let columnas = CGFloat(dificultad.columnas), filas = CGFloat(dificultad.filas)
        let bandejaAncho = CGFloat(huecosPorFila(dificultad)), bandejaAlto = CGFloat(filasBandeja(dificultad))
        switch disposicion {
        case .debajo:
            return CGSize(width: max(columnas, bandejaAncho), height: filas + separacionBandeja + bandejaAlto)
        case .alLado:
            return CGSize(width: columnas + separacionBandeja + bandejaAncho, height: max(filas, bandejaAlto))
        }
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

    /// Reparte las piezas sueltas en una rejilla de paso 1,0 (sin solape). Las ya encajadas no se tocan.
    public mutating func repartir(bordesPrimero: Bool) {
        self.bordesPrimero = bordesPrimero
        let huecos = Self.huecosPorFila(dificultad)
        let origen: CGPoint = disposicion == .debajo
            ? CGPoint(x: 0, y: CGFloat(filas) + Self.separacionBandeja)
            : CGPoint(x: CGFloat(columnas) + Self.separacionBandeja, y: 0)
        for (orden, indice) in ordenBandeja(bordesPrimero: bordesPrimero).enumerated() {
            posiciones[indice] = CGPoint(x: origen.x + CGFloat(orden % huecos), y: origen.y + CGFloat(orden / huecos))
        }
    }

    /// Cambia la bandeja de lado (al girar el dispositivo) y vuelve a repartir las piezas sueltas.
    public mutating func cambiarDisposicion(_ nueva: Disposicion) {
        guard nueva != disposicion else { return }
        disposicion = nueva
        repartir(bordesPrimero: bordesPrimero)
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

    /// Empieza de cero con las mismas piezas (conserva "bordes primero" y la disposición).
    public mutating func reiniciar() {
        encajadas = Array(repeating: false, count: total)
        repartir(bordesPrimero: bordesPrimero)
    }
}
