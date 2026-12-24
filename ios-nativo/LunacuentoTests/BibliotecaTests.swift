import XCTest
@testable import Contenido
@testable import Dibujo
@testable import Puzzle

/// Mi biblioteca (favoritos y leídos) y la cobertura de cada cuento en Puzzle y Dibujo.
extension ContenidoTests {
    private func almacenNuevo() -> Contenido.AlmacenProgreso {
        let suite = "lc.biblioteca.\(UUID().uuidString)"
        let ud = UserDefaults(suiteName: suite)!
        ud.removePersistentDomain(forName: suite)
        return Contenido.AlmacenProgreso(defaults: ud)
    }

    func testTerminarMarcaComoLeidoSinRepetir() {
        let a = almacenNuevo()
        a.guardar(cuento: "a", pagina: 3)
        a.terminar(cuento: "a")
        a.terminar(cuento: "b")
        a.terminar(cuento: "a")
        XCTAssertEqual(a.leidos(), ["a", "b"], "el más reciente primero, sin duplicados")
        XCTAssertNil(a.pagina(de: "a"))
    }

    func testFavoritosSeAlternanYSeOrdenan() {
        let a = almacenNuevo()
        XCTAssertTrue(a.alternarFavorito("x"))
        XCTAssertTrue(a.alternarFavorito("y"))
        XCTAssertEqual(a.favoritos(), ["y", "x"])
        XCTAssertFalse(a.alternarFavorito("x"))
        XCTAssertFalse(a.esFavorito("x"))
        XCTAssertEqual(a.favoritos(), ["y"])
    }

    func testBorrarTodoDejaLaBibliotecaVacia() {
        let a = almacenNuevo()
        a.guardar(cuento: "a", pagina: 2)
        a.alternarFavorito("a")
        a.terminar(cuento: "b")
        a.borrarTodo()
        XCTAssertNil(a.ultimo())
        XCTAssertTrue(a.favoritos().isEmpty)
        XCTAssertTrue(a.leidos().isEmpty)
    }

    /// PR 6: cada cuento tiene al menos un puzzle (portada) y su lámina para colorear.
    func testCadaCuentoTienePuzzleYLamina() {
        let puzzles = CatalogoPuzzle.imagenes()
        let laminas = Set(CatalogoLaminas.todas.map(\.recurso))
        for c in Biblioteca.catalogo.cuentos {
            XCTAssertTrue(puzzles.contains { $0.cuentoId == c.id && $0.pagina == nil }, "\(c.id): sin puzzle de portada")
            XCTAssertGreaterThanOrEqual(puzzles.filter { $0.cuentoId == c.id }.count, 1 + c.paginas.count, "\(c.id): faltan páginas")
            XCTAssertTrue(laminas.contains(c.colorear), "\(c.id): la lámina \(c.colorear) no está en laminas.json")
            if let l = CatalogoLaminas.todas.first(where: { $0.recurso == c.colorear }) {
                XCTAssertNotNil(CatalogoLaminas.imagen(l), "\(c.id): falta la imagen \(c.colorear)")
            }
        }
    }
}

extension ContenidoTests {
    func testBorrarProgresoDeLaAppNoTocaNombreNiSonidoYBorraLasLunas() {
        let suite = "lc.borrar.\(UUID().uuidString)"
        let ud = UserDefaults(suiteName: suite)!
        ud.removePersistentDomain(forName: suite)
        let a = Contenido.AlmacenProgreso(defaults: ud)
        a.guardar(cuento: "a", pagina: 1)
        a.alternarFavorito("a")
        for k in ["lc_puzzle_hechos", "lc_puzzle.x.9", "lc_juegos_estrellas_mates_1", "lc_memorice_nivel", "lc_letras_hechas_1"] {
            ud.set(1, forKey: k)
        }
        ud.set("Emilia", forKey: "nombre")
        ud.set(["2026-12-20"], forKey: TreintaLunas.clave)
        ud.set(false, forKey: "lc_sound")
        a.borrarProgresoDeLaApp()
        XCTAssertNil(a.ultimo())
        XCTAssertTrue(a.favoritos().isEmpty)
        for k in ["lc_puzzle_hechos", "lc_puzzle.x.9", "lc_juegos_estrellas_mates_1", "lc_memorice_nivel", "lc_letras_hechas_1"] {
            XCTAssertNil(ud.object(forKey: k), k)
        }
        XCTAssertEqual(ud.string(forKey: "nombre"), "Emilia")
        XCTAssertNil(ud.object(forKey: TreintaLunas.clave))
        XCTAssertEqual(ud.object(forKey: "lc_sound") as? Bool, false)
    }
}
