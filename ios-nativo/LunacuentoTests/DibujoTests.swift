import XCTest
@testable import Dibujo
@testable import Diseno

final class DibujoTests: XCTestCase {
    // MARK: Utilidades

    /// Lámina sintética en grises: blanco con un cuadrado de borde negro (1 px) y un hueco opcional en el lado superior.
    private func cuadrado(lado n: Int = 60, desde a: Int = 10, hasta b: Int = 49, hueco: Int = 0) -> [UInt8] {
        var g = [UInt8](repeating: 255, count: n * n)
        let medio = (a + b) / 2
        for k in a ... b {
            let enHueco = hueco > 0 && k >= medio && k < medio + hueco
            if !enHueco { g[a * n + k] = 0 } // arriba
            g[b * n + k] = 0 // abajo
            g[k * n + a] = 0 // izquierda
            g[k * n + b] = 0 // derecha
        }
        return g
    }

    // MARK: Relleno por píxeles

    func testRegionCerradaSeRellenaCompleta() {
        let r = RegionesRaster.analizar(gris: cuadrado(), ancho: 60, alto: 60)
        let dentro = r.region(x: 30, y: 30)
        let fuera = r.region(x: 2, y: 2)
        XCTAssertNotEqual(dentro, 0)
        XCTAssertNotEqual(fuera, 0)
        XCTAssertNotEqual(dentro, fuera)
        guard let rellenos = r.rellenar(x: 30, y: 30, color: 0x6D5BFF, en: [:]) else { return XCTFail("no rellenó") }
        let capa = r.capaColor(rellenos)
        // Todo el interior (y el color llega hasta la línea) queda violeta; el exterior sigue blanco.
        for y in 12 ... 47 {
            for x in 12 ... 47 {
                let o = (y * 60 + x) * 4
                XCTAssertEqual([capa[o], capa[o + 1], capa[o + 2]], [0x6D, 0x5B, 0xFF], "píxel \(x),\(y)")
            }
        }
        let o = (2 * 60 + 2) * 4
        XCTAssertEqual([capa[o], capa[o + 1], capa[o + 2]], [255, 255, 255])
    }

    func testNoSeFiltraPorHuecosDeHastaCuatroPixeles() {
        for hueco in 1 ... 4 {
            let r = RegionesRaster.analizar(gris: cuadrado(hueco: hueco), ancho: 60, alto: 60)
            XCTAssertNotEqual(r.region(x: 30, y: 30), r.region(x: 2, y: 2), "se filtró con hueco de \(hueco) px")
        }
    }

    func testHuecoGrandeSiDejaPasar() {
        let r = RegionesRaster.analizar(gris: cuadrado(hueco: 12), ancho: 60, alto: 60)
        XCTAssertEqual(r.region(x: 30, y: 30), r.region(x: 2, y: 2))
    }

    func testTocarLaLineaNoPinta() {
        let r = RegionesRaster.analizar(gris: cuadrado(), ancho: 60, alto: 60)
        XCTAssertEqual(r.region(x: 10.5, y: 30), 0)
        XCTAssertNil(r.rellenar(x: 10, y: 30, color: 0xFF6B9E, en: [:]))
        XCTAssertEqual(r.region(x: -1, y: 5), 0, "fuera de la imagen")
    }

    func testLaEtiquetaSeExtiendeBajoLaLinea() {
        let r = RegionesRaster.analizar(gris: cuadrado(), ancho: 60, alto: 60)
        // El píxel de línea tiene una zona (para que el color llegue al trazo), aunque tocarlo no pinte.
        XCTAssertNotEqual(r.etiquetas[30 * 60 + 10], 0)
    }

    func testRGBAEquivaleAGris() {
        let gris = cuadrado()
        var rgba = [UInt8]()
        for v in gris { rgba += [v, v, v, 255] }
        let a = RegionesRaster.analizar(gris: gris, ancho: 60, alto: 60)
        let b = RegionesRaster.analizar(rgba: rgba, ancho: 60, alto: 60)
        XCTAssertEqual(a.etiquetas, b.etiquetas)
        XCTAssertEqual(a.cuenta, b.cuenta)
    }

    func testMismoColorNoRegistraCambio() {
        let r = RegionesRaster.analizar(gris: cuadrado(), ancho: 60, alto: 60)
        let uno = r.rellenar(x: 30, y: 30, color: 0x00C2AB, en: [:])!
        XCTAssertNil(r.rellenar(x: 31, y: 31, color: 0x00C2AB, en: uno))
    }

    func testDeshacerYRehacerElRelleno() {
        let r = RegionesRaster.analizar(gris: cuadrado(), ancho: 60, alto: 60)
        var h = Historial<[Int32: UInt32]>([:])
        XCTAssertFalse(h.puedeDeshacer)
        h.registrar(r.rellenar(x: 30, y: 30, color: 0xFFC94D, en: h.actual)!)
        h.registrar(r.rellenar(x: 2, y: 2, color: 0x4FA9F0, en: h.actual)!)
        XCTAssertEqual(h.actual.count, 2)
        XCTAssertTrue(h.deshacer())
        XCTAssertEqual(h.actual, [r.region(x: 30, y: 30): 0xFFC94D])
        XCTAssertTrue(h.deshacer())
        XCTAssertEqual(h.actual, [:])
        XCTAssertFalse(h.deshacer())
        XCTAssertTrue(h.rehacer())
        XCTAssertEqual(h.actual.count, 1)
        h.registrar([:])
        XCTAssertFalse(h.puedeRehacer, "un cambio nuevo borra lo rehacer")
    }

    func testLaminaRealSeAnaliza() throws {
        let lamina = try XCTUnwrap(CatalogoLaminas.todas.first)
        let ui = try XCTUnwrap(CatalogoLaminas.imagen(lamina))
        let g = try XCTUnwrap(CatalogoLaminas.gris(ui))
        let r = RegionesRaster.analizar(gris: g.datos, ancho: g.ancho, alto: g.alto)
        XCTAssertGreaterThan(r.cuenta, 3)
    }

    // MARK: Láminas y acceso

    func testCatalogoDe25Laminas() {
        let todas = CatalogoLaminas.todas
        XCTAssertEqual(todas.count, 25)
        XCTAssertEqual(Set(todas.map(\.id)).count, 25)
        for l in todas { XCTAssertNotNil(CatalogoLaminas.imagen(l), "falta \(l.recurso)") }
    }

    func testPaletaConTokens() {
        let hex = Set(ColorDibujo.paleta.map(\.hex))
        for t: UInt32 in [0x6D5BFF, 0xFFC94D, 0xFF6B9E, 0x00C2AB, 0x4FA9F0] { XCTAssertTrue(hex.contains(t)) }
    }

    // MARK: Galería

    func testGaleriaGuardaListaYBorra() throws {
        let base = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: base) }
        let galeria = GaleriaDibujos(apoyo: base.appendingPathComponent("apoyo"), documentos: base.appendingPathComponent("docs"))
        XCTAssertTrue(galeria.listar().isEmpty)
        let a = try galeria.guardar(png: Data([1]), miniatura: Data([2]), fecha: Date(timeIntervalSince1970: 100))
        let b = try galeria.guardar(png: Data([3]), miniatura: Data([4]), fecha: Date(timeIntervalSince1970: 200))
        XCTAssertEqual(galeria.listar().map(\.id), [b.id, a.id], "el más nuevo primero")
        XCTAssertTrue(FileManager.default.fileExists(atPath: a.copiaInicio.path), "copia en Documents/Dibujos")
        XCTAssertEqual(a.copiaInicio.deletingLastPathComponent().lastPathComponent, "docs")
        try galeria.borrar(a)
        XCTAssertEqual(galeria.listar().map(\.id), [b.id])
        XCTAssertFalse(FileManager.default.fileExists(atPath: a.copiaInicio.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: a.miniatura.path))
    }

    // MARK: Portón

    func testPortonSumaConPalabras() {
        var g = SystemRandomNumberGenerator()
        for _ in 0 ..< 50 {
            let d = DesafioPorton.nuevo(usando: &g)
            XCTAssertEqual(d.opciones.count, 4)
            XCTAssertEqual(Set(d.opciones).count, 4)
            XCTAssertTrue(d.opciones.contains(d.respuesta))
            XCTAssertTrue(d.esCorrecta(d.a + d.b))
            XCTAssertFalse(d.pregunta(ingles: false).contains(where: \.isNumber), "la pregunta va con palabras")
        }
        XCTAssertEqual(DesafioPorton(a: 7, b: 5, opciones: [12]).pregunta(ingles: false), "¿Cuánto es siete más cinco?")
    }
}

/// Sonido de lápiz: solo los pinceles suenan; el lienzo lleva el observador de trazos.
extension DibujoTests {
    @MainActor
    func testSoloLosPincelesSuenanComoLapiz() {
        XCTAssertEqual(Herramienta.allCases.filter(\.suenaComoLapiz), [.crayon, .marcador, .lapiz, .acuarela])
        let modelo = ModeloDibujo(lamina: nil)
        let seguidor = modelo.lienzo.gestureRecognizers?.compactMap { $0 as? SeguidorTrazo }.first
        XCTAssertNotNil(seguidor)
        XCTAssertEqual(seguidor?.cancelsTouchesInView, false, "no le quita toques a PencilKit")
    }
}

/// Las láminas de los 10 cuentos están en Pintar y sus zonas cierran (relleno por píxeles).
extension DibujoTests {
    func testCadaCuentoTieneSuLaminaConZonasCerradas() throws {
        let todas = CatalogoLaminas.todas
        for id in ["luna", "tilo", "dragon", "jardin", "hermanito", "chupete", "doctor", "lluvia", "columpio", "sonrisa"] {
            let lamina = try XCTUnwrap(todas.first { $0.id == id }, id)
            let imagen = try XCTUnwrap(CatalogoLaminas.imagen(lamina), id)
            let g = try XCTUnwrap(CatalogoLaminas.gris(imagen), id)
            let r = RegionesRaster.analizar(gris: g.datos, ancho: g.ancho, alto: g.alto)
            // Zonas útiles (>0,1 % del dibujo): muchas y ninguna se come casi todo (no hay fugas grandes).
            var areas = [Int32: Int]()
            for e in r.etiquetas where e != 0 { areas[e, default: 0] += 1 }
            let total = g.ancho * g.alto
            let utiles = areas.values.filter { $0 * 1000 > total }.count
            XCTAssertGreaterThanOrEqual(utiles, 12, "\(id): pocas zonas")
            XCTAssertLessThan(Double(areas.values.max() ?? 0) / Double(total), 0.75, "\(id): una zona demasiado grande")
        }
    }

    // MARK: Zoom del lienzo (solo visual)

    func testZoomSeLimitaEntreUnoYCuatro() {
        let tam = CGSize(width: 300, height: 200)
        var z = ZoomLienzo()
        z.pellizcar(factor: 10, foco: CGPoint(x: 150, y: 100), tamano: tam)
        XCTAssertEqual(z.escala, 4)
        z.pellizcar(factor: 0.01, foco: CGPoint(x: 150, y: 100), tamano: tam)
        XCTAssertEqual(z.escala, 1)
        XCTAssertEqual(z.desplazamiento, .zero, "en 1× no hay desplazamiento")
        XCTAssertFalse(z.acercado)
    }

    func testPellizcoMantieneElFocoBajoLosDedos() {
        let tam = CGSize(width: 300, height: 200)
        var z = ZoomLienzo()
        let foco = CGPoint(x: 60, y: 40)
        let antes = z.puntoLienzo(desde: foco, tamano: tam)
        z.pellizcar(factor: 2, foco: foco, tamano: tam)
        let despues = z.puntoLienzo(desde: foco, tamano: tam)
        XCTAssertEqual(antes.x, despues.x, accuracy: 0.001)
        XCTAssertEqual(antes.y, despues.y, accuracy: 0.001)
        XCTAssertTrue(z.acercado)
    }

    func testDesplazamientoNoSaleDelPapelYReiniciar() {
        let tam = CGSize(width: 300, height: 200)
        var z = ZoomLienzo()
        z.desplazar(CGSize(width: 50, height: 50), tamano: tam)
        XCTAssertEqual(z.desplazamiento, .zero, "en 1× no se mueve")
        z.pellizcar(factor: 2, foco: CGPoint(x: 150, y: 100), tamano: tam)
        z.desplazar(CGSize(width: 1000, height: -1000), tamano: tam)
        XCTAssertEqual(z.desplazamiento, CGSize(width: 150, height: -100), "tope = (escala − 1) × tamaño / 2")
        // Las esquinas del marco siguen mostrando papel: la esquina visible cae dentro del lienzo.
        let esquina = z.puntoLienzo(desde: .zero, tamano: tam)
        XCTAssertGreaterThanOrEqual(esquina.x, 0)
        XCTAssertGreaterThanOrEqual(esquina.y, 0)
        z.reiniciar()
        XCTAssertEqual(z, ZoomLienzo())
    }

    func testToqueConZoomCaeEnElPuntoDelLienzo() {
        let tam = CGSize(width: 300, height: 200)
        var z = ZoomLienzo()
        z.pellizcar(factor: 2, foco: CGPoint(x: 150, y: 100), tamano: tam)
        // Centrado en 2×: el centro sigue siendo el centro; el borde del marco está a un cuarto del lienzo.
        XCTAssertEqual(z.puntoLienzo(desde: CGPoint(x: 150, y: 100), tamano: tam), CGPoint(x: 150, y: 100))
        XCTAssertEqual(z.puntoLienzo(desde: CGPoint(x: 0, y: 0), tamano: tam), CGPoint(x: 75, y: 50))
    }
}
