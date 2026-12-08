import Foundation

/// Relleno por píxeles (balde) para láminas de línea. Port en Swift puro de `src/lib/raster-fill.ts`:
/// 1) línea = luminosidad < 140; 2) los muros se engruesan 2 px (dos pasadas en cruz) para tapar huecos ≤ 4 px;
/// 3) las zonas cerradas se etiquetan una vez (4 vecinos, con pila); 4) las etiquetas se extienden hasta 8 px
/// bajo las líneas para que no quede halo blanco. El color se guarda por etiqueta, no como bitmap.
public struct RegionesRaster: Sendable {
    public static let umbralLinea: Double = 140
    public static let pasadasMuro = 2
    public static let pasadasExtension = 8

    public let ancho: Int
    public let alto: Int
    /// Etiqueta de zona por píxel (0 = sin zona).
    public let etiquetas: [Int32]
    /// 1 donde la lámina original tiene línea: tocar ahí no pinta.
    public let linea: [UInt8]
    public let cuenta: Int

    /// Desde una imagen en grises de 8 bits (una muestra por píxel).
    public static func analizar(gris: [UInt8], ancho: Int, alto: Int) -> RegionesRaster {
        precondition(gris.count == ancho * alto)
        let linea = gris.map { Double($0) < umbralLinea ? UInt8(1) : 0 }
        return analizar(linea: linea, ancho: ancho, alto: alto)
    }

    /// Desde RGBA de 8 bits (como `ImageData` en la web).
    public static func analizar(rgba: [UInt8], ancho: Int, alto: Int) -> RegionesRaster {
        precondition(rgba.count == ancho * alto * 4)
        var linea = [UInt8](repeating: 0, count: ancho * alto)
        for i in 0 ..< linea.count {
            let o = i * 4
            let lum = Double(rgba[o]) * 0.299 + Double(rgba[o + 1]) * 0.587 + Double(rgba[o + 2]) * 0.114
            linea[i] = rgba[o + 3] > 40 && lum < umbralLinea ? 1 : 0
        }
        return analizar(linea: linea, ancho: ancho, alto: alto)
    }

    static func analizar(linea: [UInt8], ancho w: Int, alto h: Int) -> RegionesRaster {
        let n = w * h
        // 1) Engrosar muros.
        var muro = linea
        for _ in 0 ..< pasadasMuro {
            var sig = muro
            muro.withUnsafeBufferPointer { m in
                sig.withUnsafeMutableBufferPointer { s in
                    for y in 0 ..< h {
                        for x in 0 ..< w {
                            let i = y * w + x
                            guard m[i] != 0 else { continue }
                            if x > 0 { s[i - 1] = 1 }
                            if x < w - 1 { s[i + 1] = 1 }
                            if y > 0 { s[i - w] = 1 }
                            if y < h - 1 { s[i + w] = 1 }
                        }
                    }
                }
            }
            muro = sig
        }

        // 2) Etiquetar zonas 4-conexas con pila.
        var etiquetas = [Int32](repeating: 0, count: n)
        var cuenta: Int32 = 0
        muro.withUnsafeBufferPointer { m in
            etiquetas.withUnsafeMutableBufferPointer { e in
                var pila = [Int](repeating: 0, count: n)
                pila.withUnsafeMutableBufferPointer { p in
                    for s in 0 ..< n where m[s] == 0 && e[s] == 0 {
                        cuenta += 1
                        var sp = 0
                        p[sp] = s; sp += 1
                        e[s] = cuenta
                        while sp > 0 {
                            sp -= 1
                            let i = p[sp]
                            let x = i % w
                            if x > 0, m[i - 1] == 0, e[i - 1] == 0 { e[i - 1] = cuenta; p[sp] = i - 1; sp += 1 }
                            if x < w - 1, m[i + 1] == 0, e[i + 1] == 0 { e[i + 1] = cuenta; p[sp] = i + 1; sp += 1 }
                            if i >= w, m[i - w] == 0, e[i - w] == 0 { e[i - w] = cuenta; p[sp] = i - w; sp += 1 }
                            if i < n - w, m[i + w] == 0, e[i + w] == 0 { e[i + w] = cuenta; p[sp] = i + w; sp += 1 }
                        }
                    }
                }
            }
        }

        // 3) Extender las zonas bajo las líneas (hasta 8 px).
        var frente: [Int] = []
        frente.reserveCapacity(n)
        for i in 0 ..< n where etiquetas[i] != 0 { frente.append(i) }
        var pasada = 0
        while pasada < pasadasExtension, !frente.isEmpty {
            var sig: [Int] = []
            for i in frente {
                let x = i % w
                let l = etiquetas[i]
                func probar(_ j: Int) {
                    if etiquetas[j] == 0, muro[j] != 0 { etiquetas[j] = l; sig.append(j) }
                }
                if x > 0 { probar(i - 1) }
                if x < w - 1 { probar(i + 1) }
                if i >= w { probar(i - w) }
                if i < n - w { probar(i + w) }
            }
            frente = sig
            pasada += 1
        }
        return RegionesRaster(ancho: w, alto: h, etiquetas: etiquetas, linea: linea, cuenta: Int(cuenta))
    }

    /// Zona bajo (x, y) en píxeles de la imagen; 0 si es línea o queda fuera.
    public func region(x: Double, y: Double) -> Int32 {
        let px = Int(x.rounded(.down)), py = Int(y.rounded(.down))
        guard px >= 0, py >= 0, px < ancho, py < alto else { return 0 }
        let i = py * ancho + px
        return linea[i] != 0 ? 0 : etiquetas[i]
    }

    /// Capa de color RGBA (premultiplicada, opaca): blanco con cada zona de su color 0xRRGGBB.
    /// La línea se dibuja encima con "multiplicar".
    public func capaColor(_ rellenos: [Int32: UInt32]) -> [UInt8] {
        var datos = [UInt8](repeating: 255, count: ancho * alto * 4)
        guard !rellenos.isEmpty else { return datos }
        datos.withUnsafeMutableBufferPointer { d in
            for (i, l) in etiquetas.enumerated() where l != 0 {
                guard let c = rellenos[l] else { continue }
                let o = i * 4
                d[o] = UInt8((c >> 16) & 0xFF)
                d[o + 1] = UInt8((c >> 8) & 0xFF)
                d[o + 2] = UInt8(c & 0xFF)
            }
        }
        return datos
    }

    /// Nuevo mapa de rellenos al tocar (x, y) con `color`; nil si se tocó una línea o la zona ya tiene ese color.
    public func rellenar(x: Double, y: Double, color: UInt32, en rellenos: [Int32: UInt32]) -> [Int32: UInt32]? {
        let l = region(x: x, y: y)
        guard l != 0, rellenos[l] != color else { return nil }
        var nuevo = rellenos
        nuevo[l] = color
        return nuevo
    }
}

/// Historial de deshacer/rehacer por instantáneas (trazos + rellenos en un solo historial).
public struct Historial<Estado> {
    public private(set) var actual: Estado
    private var atras: [Estado] = []
    private var adelante: [Estado] = []
    private let tope: Int

    public init(_ inicial: Estado, tope: Int = 60) {
        actual = inicial
        self.tope = tope
    }

    public var puedeDeshacer: Bool { !atras.isEmpty }
    public var puedeRehacer: Bool { !adelante.isEmpty }

    public mutating func registrar(_ nuevo: Estado) {
        atras.append(actual)
        if atras.count > tope { atras.removeFirst() }
        actual = nuevo
        adelante.removeAll()
    }

    @discardableResult public mutating func deshacer() -> Bool {
        guard let previo = atras.popLast() else { return false }
        adelante.append(actual)
        actual = previo
        return true
    }

    @discardableResult public mutating func rehacer() -> Bool {
        guard let siguiente = adelante.popLast() else { return false }
        atras.append(actual)
        actual = siguiente
        return true
    }

    /// Aplica un cambio a todas las instantáneas (p. ej. escalar los trazos al girar).
    public mutating func transformar(_ f: (Estado) -> Estado) {
        actual = f(actual)
        atras = atras.map(f)
        adelante = adelante.map(f)
    }
}
