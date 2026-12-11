import StoreKit
import StoreKitTest
import XCTest
@testable import Compras
import Contenido

/// Compra y restauración contra el archivo local `Lunacuento.storekit` (sin red ni App Store Connect).
extension AccesoTests {
    @MainActor
    func testComprarConStoreKitLocalAbreTodo() async throws {
        let sesion = try SKTestSession(configurationFileNamed: "Lunacuento")
        sesion.resetToDefaultState()
        sesion.disableDialogs = true
        sesion.clearTransactions()
        let defaults = UserDefaults.standard
        let antes = (defaults.object(forKey: EstadoAcceso.claveCompleto), defaults.object(forKey: Tienda.claveApp10))
        defer {
            sesion.clearTransactions()
            defaults.set(antes.0, forKey: EstadoAcceso.claveCompleto)
            defaults.set(antes.1, forKey: Tienda.claveApp10)
            EstadoAcceso.compartido.fijar(.gratis)
        }
        defaults.removeObject(forKey: Tienda.claveApp10)

        let productos = try await Product.products(for: [Tienda.productoId])
        let producto = try XCTUnwrap(productos.first)
        XCTAssertEqual(producto.type, .nonConsumable)
        XCTAssertTrue(producto.isFamilyShareable)

        // Sin compra: gratis (en la sesión de prueba originalAppVersion vale "1.0", no es comprador de la 1.0).
        await Tienda.compartida.actualizar()
        XCTAssertEqual(EstadoAcceso.compartido.acceso, .gratis)

        let resultado = try await producto.purchase()
        guard case let .success(verificacion) = resultado, case let .verified(t) = verificacion else {
            return XCTFail("la compra no se verificó: \(resultado)")
        }
        await t.finish()
        await Tienda.compartida.actualizar()
        XCTAssertEqual(EstadoAcceso.compartido.acceso, .completo)
        XCTAssertTrue(defaults.bool(forKey: EstadoAcceso.claveCompleto))

    }
}
