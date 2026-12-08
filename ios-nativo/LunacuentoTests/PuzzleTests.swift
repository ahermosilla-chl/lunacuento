import XCTest
import CoreGraphics
@testable import Puzzle
@testable import Contenido

final class PuzzleTests: XCTestCase {
    // MARK: Piezas por dificultad

    func testConteoDePiezasPorDificultad() {
        XCTAssertEqual(Dificultad.allCases.map(\.piezas), [4, 9, 16, 24])
        for d in Dificultad.allCases {
            XCTAssertEqual(d.columnas * d.filas, d.piezas, "rejilla de \(d)")
            XCTAssertEqual(EstadoPuzzle(dificultad: d, semilla: 1).total, d.piezas)
            XCTAssertEqual(GeometriaPuzzle(dificultad: d, semilla: 1).piezas, d.piezas)
        }
    }

    func testDificultadRecomendadaPorEdad() {
        XCTAssertEqual(Dificultad.recomendada(paraEdad: 2), .piezas4)
        XCTAssertEqual(Dificultad.recomendada(paraEdad: 3), .piezas4)
        XCTAssertEqual(Dificultad.recomendada(paraEdad: 4), .piezas9)
        XCTAssertEqual(Dificultad.recomendada(paraEdad: 5), .piezas16)
        XCTAssertEqual(Dificultad.recomendada(paraEdad: 6), .piezas24)
        XCTAssertEqual(Dificultad.recomendada(paraEdad: 7), .piezas24)
    }

    // MARK: Geometría

    func testLosBordesExterioresSonPlanos() {
        for d in Dificultad.allCases {
            let g = GeometriaPuzzle(dificultad: d, semilla: 7)
            for f in 0 ..< d.filas {
                for c in 0 ..< d.columnas {
                    let l = g.lados(fila: f, columna: c)
                    if f == 0 { XCTAssertEqual(l.arriba, .plano) } else { XCTAssertNotEqual(l.arriba, .plano) }
                    if f == d.filas - 1 { XCTAssertEqual(l.abajo, .plano) } else { XCTAssertNotEqual(l.abajo, .plano) }
                    if c == 0 { XCTAssertEqual(l.izquierda, .plano) } else { XCTAssertNotEqual(l.izquierda, .plano) }
                    if c == d.columnas - 1 { XCTAssertEqual(l.derecha, .plano) } else { XCTAssertNotEqual(l.derecha, .plano) }
                }
            }
        }
    }

    func testLenguetaDeUnaPiezaEsHuecoEnLaVecina() {
        for d in Dificultad.allCases {
            let g = GeometriaPuzzle(dificultad: d, semilla: 11)
            for f in 0 ..< d.filas {
                for c in 0 ..< d.columnas {
                    if c + 1 < d.columnas {
                        let a = g.lados(fila: f, columna: c).derecha, b = g.lados(fila: f, columna: c + 1).izquierda
                        XCTAssertTrue((a == .lengueta && b == .hueco) || (a == .hueco && b == .lengueta), "\(d) \(f),\(c) →")
                    }
                    if f + 1 < d.filas {
                        let a = g.lados(fila: f, columna: c).abajo, b = g.lados(fila: f + 1, columna: c).arriba
                        XCTAssertTrue((a == .lengueta && b == .hueco) || (a == .hueco && b == .lengueta), "\(d) \(f),\(c) ↓")
                    }
                }
            }
        }
    }

    func testLosBordesCompartidosEncajanExactamente() {
        for d in Dificultad.allCases {
            let g = GeometriaPuzzle(dificultad: d, semilla: 3)
            for f in 0 ..< d.filas {
                for c in 0 ..< d.columnas {
                    if c + 1 < d.columnas {
                        let a = g.segmentos(fila: f, columna: c, lado: .derecha)
                        let b = g.segmentos(fila: f, columna: c + 1, lado: .izquierda).reversed().map(\.invertido)
                        XCTAssertEqual(a.count, b.count)
                        for (x, y) in zip(a, b) { XCTAssertTrue(x.parecido(a: y), "\(d) borde vertical \(f),\(c)") }
                    }
                    if f + 1 < d.filas {
                        let a = g.segmentos(fila: f, columna: c, lado: .abajo)
                        let b = g.segmentos(fila: f + 1, columna: c, lado: .arriba).reversed().map(\.invertido)
                        XCTAssertEqual(a.count, b.count)
                        for (x, y) in zip(a, b) { XCTAssertTrue(x.parecido(a: y), "\(d) borde horizontal \(f),\(c)") }
                    }
                }
            }
        }
    }

    func testLaGeometriaEsDeterministaPorSemilla() {
        let a = GeometriaPuzzle(columnas: 4, filas: 4, semilla: 42)
        let b = GeometriaPuzzle(columnas: 4, filas: 4, semilla: 42)
        XCTAssertEqual(a, b)
        let distintas = (1 ... 8).contains { GeometriaPuzzle(columnas: 4, filas: 4, semilla: UInt64($0)) != a }
        XCTAssertTrue(distintas, "otra semilla debe dar otro dibujo")
    }

    func testLenguetasAlternadasEnElPuzzleSencillo() {
        let g = GeometriaPuzzle(columnas: 4, filas: 4, semilla: 5, simple: true)
        for f in 0 ..< 4 {
            for c in 0 ..< 2 {
                XCTAssertNotEqual(g.lados(fila: f, columna: c).derecha, g.lados(fila: f, columna: c + 1).derecha,
                                  "en una fila, lengüeta y hueco se alternan")
            }
        }
    }

    func testElContornoCabeEnElCuadroDeLaPieza() {
        let lado: CGFloat = 100
        let cuadro = lado * (1 + 2 * GeometriaPuzzle.margen)
        for d in Dificultad.allCases {
            let g = GeometriaPuzzle(dificultad: d, semilla: 9)
            for f in 0 ..< d.filas {
                for c in 0 ..< d.columnas {
                    let caja = g.caminoLocal(fila: f, columna: c, lado: lado).boundingRect
                    XCTAssertGreaterThanOrEqual(caja.minX, -0.001)
                    XCTAssertGreaterThanOrEqual(caja.minY, -0.001)
                    XCTAssertLessThanOrEqual(caja.maxX, cuadro + 0.001)
                    XCTAssertLessThanOrEqual(caja.maxY, cuadro + 0.001)
                }
            }
        }
    }

    // MARK: Imán y bloqueo

    func testToleranciaDelImanPorDificultad() {
        XCTAssertEqual(Dificultad.piezas4.tolerancia, 0.35, accuracy: 0.0001)
        XCTAssertEqual(Dificultad.piezas9.tolerancia, 0.28, accuracy: 0.0001)
        XCTAssertEqual(Dificultad.piezas16.tolerancia, 0.2, accuracy: 0.0001)
        XCTAssertEqual(Dificultad.piezas24.tolerancia, 0.2, accuracy: 0.0001)
    }

    func testImanEncajaDentroDeLaToleranciaYNoFuera() {
        for d in Dificultad.allCases {
            var e = EstadoPuzzle(dificultad: d, semilla: 1)
            let destino = e.destino(de: 0)
            e.mover(0, a: CGPoint(x: destino.x + d.tolerancia - 0.01, y: destino.y))
            XCTAssertTrue(e.estaCerca(0), "\(d) dentro")
            XCTAssertEqual(e.soltar(0), .encajo, "\(d) dentro")
            XCTAssertEqual(e.posiciones[0], destino, "al encajar queda exactamente en su sitio")

            e.mover(1, a: CGPoint(x: e.destino(de: 1).x, y: e.destino(de: 1).y + d.tolerancia + 0.01))
            XCTAssertFalse(e.estaCerca(1), "\(d) fuera")
            XCTAssertEqual(e.soltar(1), .libre, "\(d) fuera")
            XCTAssertFalse(e.encajadas[1])
        }
    }

    func testLaToleranciaSeMideEnDistanciaNoPorEje() {
        var e = EstadoPuzzle(dificultad: .piezas4, semilla: 1)
        let d = e.destino(de: 3)
        e.mover(3, a: CGPoint(x: d.x + 0.25, y: d.y + 0.25)) // 0,354 en diagonal > 0,35
        XCTAssertEqual(e.soltar(3), .libre)
        e.mover(3, a: CGPoint(x: d.x - 0.24, y: d.y - 0.24)) // 0,339
        XCTAssertEqual(e.soltar(3), .encajo)
    }

    func testUnaPiezaEncajadaQuedaBloqueada() {
        var e = EstadoPuzzle(dificultad: .piezas9, semilla: 2)
        e.encajar(0)
        let fija = e.posiciones[0]
        e.mover(0, a: CGPoint(x: 5, y: 5))
        XCTAssertEqual(e.posiciones[0], fija, "no se mueve")
        XCTAssertEqual(e.soltar(0), .libre, "no se vuelve a encajar")
        XCTAssertTrue(e.encajadas[0])
    }

    func testDeteccionDePuzzleCompleto() {
        var e = EstadoPuzzle(dificultad: .piezas4, semilla: 3)
        XCTAssertFalse(e.completo)
        XCTAssertEqual(e.colocadas, 0)
        for i in 0 ..< 3 { e.encajar(i) }
        XCTAssertEqual(e.colocadas, 3)
        XCTAssertFalse(e.completo)
        e.mover(3, a: e.destino(de: 3))
        XCTAssertEqual(e.soltar(3), .encajo)
        XCTAssertTrue(e.completo)
        XCTAssertEqual(e.colocadas, 4)
    }

    // MARK: Bandeja

    func testLaBandejaQuedaDebajoDelTableroYDentroDelMundo() {
        for d in Dificultad.allCases {
            let e = EstadoPuzzle(dificultad: d, semilla: 5)
            let mundo = EstadoPuzzle.tamanoMundo(d)
            for p in e.posiciones {
                XCTAssertGreaterThan(p.y, CGFloat(d.filas), "\(d): fuera del tablero")
                XCTAssertGreaterThanOrEqual(p.x, 0)
                XCTAssertLessThanOrEqual(p.x + 1, mundo.width + 0.0001)
                XCTAssertLessThanOrEqual(p.y + 1, mundo.height + 0.0001, "el mundo crece en alto")
            }
        }
    }

    /// Fracción del área de una pieza que cubre a otra (cuadrados de lado 1).
    private func solape(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        max(0, 1 - abs(a.x - b.x)) * max(0, 1 - abs(a.y - b.y))
    }

    func testNingunaParejaDeSueltasSeSolapaMasDelLimite() {
        for d in Dificultad.allCases {
            for disposicion in [Disposicion.debajo, .alLado] {
                for bordes in [false, true] {
                    let e = EstadoPuzzle(dificultad: d, semilla: 21, bordesPrimero: bordes, disposicion: disposicion)
                    let limite: CGFloat = (d == .piezas16 || d == .piezas24) ? 0.10 : 0
                    for i in 0 ..< e.total {
                        for j in (i + 1) ..< e.total {
                            XCTAssertLessThanOrEqual(solape(e.posiciones[i], e.posiciones[j]), limite + 1e-9,
                                                     "\(d) \(disposicion) piezas \(i) y \(j)")
                        }
                    }
                }
            }
        }
    }

    func testBandejaAlLadoQuedaALaDerechaDentroDelMundo() {
        for d in Dificultad.allCases {
            let e = EstadoPuzzle(dificultad: d, semilla: 5, disposicion: .alLado)
            let mundo = EstadoPuzzle.tamanoMundo(d, disposicion: .alLado)
            XCTAssertGreaterThan(mundo.width, EstadoPuzzle.tamanoMundo(d).width, "crece en ancho")
            XCTAssertLessThanOrEqual(mundo.height, EstadoPuzzle.tamanoMundo(d).height)
            for p in e.posiciones {
                XCTAssertGreaterThan(p.x, CGFloat(d.columnas), "\(d): a la derecha del tablero")
                XCTAssertGreaterThanOrEqual(p.y, 0)
                XCTAssertLessThanOrEqual(p.x + 1, mundo.width + 0.0001)
                XCTAssertLessThanOrEqual(p.y + 1, mundo.height + 0.0001)
            }
        }
    }

    func testCambiarDeDisposicionRepartePeroConservaLasEncajadas() {
        var e = EstadoPuzzle(dificultad: .piezas9, semilla: 3)
        e.encajar(4)
        e.cambiarDisposicion(.alLado)
        XCTAssertEqual(e.disposicion, .alLado)
        XCTAssertEqual(e.posiciones[4], e.destino(de: 4))
        XCTAssertTrue((0 ..< 9).filter { $0 != 4 }.allSatisfy { e.posiciones[$0].x > 3 })
        e.cambiarDisposicion(.debajo)
        XCTAssertTrue((0 ..< 9).filter { $0 != 4 }.allSatisfy { e.posiciones[$0].y > 3 })
    }

    func testBordesPrimeroSeGuardaConElEstado() throws {
        var e = EstadoPuzzle(dificultad: .piezas16, semilla: 2)
        XCTAssertFalse(e.bordesPrimero)
        e.repartir(bordesPrimero: true)
        e.cambiarDisposicion(.alLado)
        XCTAssertTrue(e.bordesPrimero, "cambiar de lado no lo pierde")
        let vuelta = try JSONDecoder().decode(EstadoPuzzle.self, from: JSONEncoder().encode(e))
        XCTAssertTrue(vuelta.bordesPrimero)
        XCTAssertEqual(vuelta.disposicion, .alLado)
        XCTAssertEqual(vuelta, e)
        var otra = vuelta
        otra.reiniciar()
        XCTAssertTrue(otra.bordesPrimero, "reiniciar conserva la preferencia")

        let nombre = "PuzzleTests.\(UUID().uuidString)"
        let ud = UserDefaults(suiteName: nombre)!
        let almacen = AlmacenPuzzle(defaults: ud)
        almacen.guardar(e, imagen: "a")
        XCTAssertEqual(almacen.cargar(imagen: "a", dificultad: .piezas16)?.bordesPrimero, true)
        ud.removePersistentDomain(forName: nombre)
    }

    func testBordesPrimeroSeparaLasPiezasDeBorde() {
        for d in [Dificultad.piezas9, .piezas16, .piezas24] {
            let e = EstadoPuzzle(dificultad: d, semilla: 8)
            let orden = e.ordenBandeja(bordesPrimero: true)
            XCTAssertEqual(Set(orden).count, d.piezas)
            let bordes = (0 ..< d.piezas).filter { e.esBorde($0) }.count
            XCTAssertTrue(orden.prefix(bordes).allSatisfy { e.esBorde($0) }, "\(d): primero los bordes")
            XCTAssertTrue(orden.dropFirst(bordes).allSatisfy { !e.esBorde($0) }, "\(d): luego las de dentro")
        }
        XCTAssertEqual((0 ..< 9).filter { EstadoPuzzle(dificultad: .piezas9, semilla: 1).esBorde($0) }.count, 8)
    }

    func testRepartirNoMueveLasEncajadas() {
        var e = EstadoPuzzle(dificultad: .piezas9, semilla: 4)
        e.encajar(2)
        e.repartir(bordesPrimero: true)
        XCTAssertEqual(e.posiciones[2], e.destino(de: 2))
        XCTAssertTrue(e.encajadas[2])
    }

    func testReiniciarDejaTodoSuelto() {
        var e = EstadoPuzzle(dificultad: .piezas4, semilla: 6)
        for i in 0 ..< 4 { e.encajar(i) }
        e.reiniciar()
        XCTAssertEqual(e.colocadas, 0)
        XCTAssertFalse(e.completo)
    }

    func testElMismoPuzzleSeReparteIgualConLaMismaSemilla() {
        XCTAssertEqual(EstadoPuzzle(dificultad: .piezas16, semilla: 9), EstadoPuzzle(dificultad: .piezas16, semilla: 9))
        XCTAssertNotEqual(EstadoPuzzle(dificultad: .piezas16, semilla: 9).posiciones, EstadoPuzzle(dificultad: .piezas16, semilla: 10).posiciones)
    }

    func testSemillaEstablePorImagenYDificultad() {
        let a = EstadoPuzzle.semilla(imagen: "x-portada", dificultad: .piezas9)
        XCTAssertEqual(a, EstadoPuzzle.semilla(imagen: "x-portada", dificultad: .piezas9))
        XCTAssertNotEqual(a, EstadoPuzzle.semilla(imagen: "x-portada", dificultad: .piezas16))
        XCTAssertNotEqual(a, EstadoPuzzle.semilla(imagen: "y-portada", dificultad: .piezas9))
    }

    // MARK: Pista

    func testEsquinasYBordesDeLaPista() {
        let e = EstadoPuzzle(dificultad: .piezas16, semilla: 1)
        XCTAssertEqual((0 ..< 16).filter { e.esEsquina($0) }, [0, 3, 12, 15])
        XCTAssertEqual((0 ..< 16).filter { e.esBorde($0) && !e.esEsquina($0) }, [1, 2, 4, 7, 8, 11, 13, 14])
        XCTAssertEqual((0 ..< 4).filter { EstadoPuzzle(dificultad: .piezas4, semilla: 1).esEsquina($0) }.count, 4)
    }

    func testLaPistaVaDeEsquinaABordeAInterior() {
        for d in [Dificultad.piezas9, .piezas16, .piezas24] {
            var e = EstadoPuzzle(dificultad: d, semilla: 3)
            var rangos: [Int] = []
            while let p = e.siguientePista() {
                rangos.append(e.esEsquina(p) ? 0 : (e.esBorde(p) ? 1 : 2))
                e.encajar(p)
            }
            XCTAssertEqual(rangos.count, d.piezas, "\(d): una pista por pieza")
            XCTAssertEqual(rangos, rangos.sorted(), "\(d): esquinas, luego bordes, luego interior")
            XCTAssertEqual(rangos.filter { $0 == 0 }.count, 4)
        }
    }

    func testLaPistaSoloEligePiezasSueltas() {
        var e = EstadoPuzzle(dificultad: .piezas9, semilla: 2)
        e.encajar(0)
        e.encajar(2)
        let p = e.siguientePista()
        XCTAssertNotNil(p)
        XCTAssertFalse(e.encajadas[p!])
        XCTAssertEqual(p, 6, "queda una esquina suelta (la de menor número)")
        for i in 0 ..< 9 { e.encajar(i) }
        XCTAssertNil(e.siguientePista(), "completo: sin pista")
    }

    func testLaPistaEsDeterminista() {
        let a = EstadoPuzzle(dificultad: .piezas16, semilla: 5)
        let b = EstadoPuzzle(dificultad: .piezas16, semilla: 99)
        XCTAssertEqual(a.siguientePista(), a.siguientePista(), "misma pista hasta colocar la pieza")
        XCTAssertEqual(a.siguientePista(), b.siguientePista(), "no depende de cómo se repartió la bandeja")
        XCTAssertEqual(a.siguientePista(), 0)
    }

    // MARK: Progreso

    private func almacenAislado() -> (AlmacenPuzzle, UserDefaults) {
        let nombre = "PuzzleTests.\(UUID().uuidString)"
        let ud = UserDefaults(suiteName: nombre)!
        ud.removePersistentDomain(forName: nombre)
        return (AlmacenPuzzle(defaults: ud), ud)
    }

    func testSerializacionDelEstado() throws {
        var e = EstadoPuzzle(dificultad: .piezas16, semilla: 77)
        e.encajar(3)
        e.mover(5, a: CGPoint(x: 1.25, y: 6.5))
        let datos = try JSONEncoder().encode(e)
        let vuelta = try JSONDecoder().decode(EstadoPuzzle.self, from: datos)
        XCTAssertEqual(vuelta, e)
        XCTAssertEqual(vuelta.colocadas, 1)
    }

    func testGuardarYReanudarPorImagenYDificultad() {
        let (almacen, _) = almacenAislado()
        var e = EstadoPuzzle(dificultad: .piezas9, semilla: 1)
        e.encajar(0); e.encajar(8)
        almacen.guardar(e, imagen: "a")
        XCTAssertEqual(almacen.cargar(imagen: "a", dificultad: .piezas9), e)
        XCTAssertTrue(almacen.hayAvance(imagen: "a", dificultad: .piezas9))
        XCTAssertNil(almacen.cargar(imagen: "a", dificultad: .piezas16), "otra dificultad, otro avance")
        XCTAssertNil(almacen.cargar(imagen: "b", dificultad: .piezas9), "otra imagen, otro avance")
    }

    func testCompletarOlvidaElAvanceYLoAnota() {
        let (almacen, _) = almacenAislado()
        var e = EstadoPuzzle(dificultad: .piezas4, semilla: 1)
        e.encajar(0)
        almacen.guardar(e, imagen: "a")
        almacen.marcarCompleto(imagen: "a", dificultad: .piezas4)
        XCTAssertNil(almacen.cargar(imagen: "a", dificultad: .piezas4))
        XCTAssertTrue(almacen.estaCompleto(imagen: "a", dificultad: .piezas4))
        XCTAssertFalse(almacen.estaCompleto(imagen: "a", dificultad: .piezas9))
    }

    func testNoSeGuardaUnPuzzleTerminado() {
        let (almacen, _) = almacenAislado()
        var e = EstadoPuzzle(dificultad: .piezas4, semilla: 1)
        for i in 0 ..< 4 { e.encajar(i) }
        almacen.guardar(e, imagen: "a")
        XCTAssertNil(almacen.cargar(imagen: "a", dificultad: .piezas4))
    }

    func testDatosDanadosSeIgnoran() {
        let (almacen, ud) = almacenAislado()
        ud.set(Data("no es json".utf8), forKey: AlmacenPuzzle.clave(imagen: "a", dificultad: .piezas9))
        XCTAssertNil(almacen.cargar(imagen: "a", dificultad: .piezas9))
    }

    // MARK: Imágenes (app de pago al descargar: todas se juegan)

    func testTodasLasImagenesSonJugables() {
        let imagenes = CatalogoPuzzle.imagenes()
        let paginasConImagen = Biblioteca.catalogo.cuentos.flatMap(\.paginas).filter { Ilustraciones.url($0.imagen) != nil }.count
        let portadasConImagen = Biblioteca.catalogo.cuentos.filter { Ilustraciones.url($0.portada) != nil }.count
        XCTAssertEqual(imagenes.count, portadasConImagen + paginasConImagen, "portada + páginas con ilustración")
        // Los 10 cuentos vuelven a ofrecer su portada y sus 6 páginas.
        XCTAssertEqual(imagenes.count, Biblioteca.catalogo.cuentos.count * 7)
        for c in Biblioteca.catalogo.cuentos { XCTAssertTrue(imagenes.contains { $0.id == "\(c.id)-portada" }, c.id) }
        for imagen in imagenes { XCTAssertNotNil(Ilustraciones.url(imagen.recurso), imagen.id) }
        XCTAssertEqual(Set(imagenes.map(\.id)).count, imagenes.count, "sin duplicados")
    }

    func testTodasLasImagenesExistenEnElPaquete() {
        for imagen in CatalogoPuzzle.imagenes() {
            XCTAssertNotNil(Ilustraciones.url(imagen.recurso), imagen.recurso)
        }
        XCTAssertEqual(Set(CatalogoPuzzle.imagenes().map(\.id)).count, CatalogoPuzzle.imagenes().count, "ids únicos")
    }
}
