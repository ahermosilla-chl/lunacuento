import Contenido
import Foundation
import OSLog
import StoreKit

/// StoreKit 2 directo, sin SDK de terceros: un producto no consumible, "Lunacuento completo".
/// Escucha `Transaction.updates` desde el arranque, lee `Transaction.currentEntitlements`, verifica cada
/// transacción (`VerificationResult`) y la cierra con `finish()`.
@MainActor
public final class Tienda: ObservableObject {
    public static let compartida = Tienda()
    public static let productoId = "lunacuento_completo"
    /// Guarda la última respuesta de `AppTransaction` (comprador de la 1.0).
    public static let claveApp10 = "lc_acceso_app10"
    /// Solo DEBUG: simula a quien compró la 1.0 (en sandbox `originalAppVersion` vale "1.0").
    public static let claveSimular10 = "lc_debug_compro10"

    @Published public private(set) var producto: Product?
    @Published public private(set) var cargando = false
    @Published public private(set) var ocupado = false
    @Published public var mensaje: String?

    private var escucha: Task<Void, Never>?
    private let defaults = UserDefaults.standard
    private let registro = Logger(subsystem: "com.lunacuento.app", category: "Compras")

    /// Al arrancar la app: escucha transacciones y revisa el acceso.
    public func iniciar() {
        guard escucha == nil else { return }
        escucha = Task.detached { [weak self] in
            for await resultado in Transaction.updates {
                if case let .verified(t) = resultado { await t.finish() }
                await self?.actualizar()
            }
        }
        Task {
            await actualizar()
            await cargarProducto()
        }
    }

    public func cargarProducto() async {
        guard producto == nil, !cargando else { return }
        cargando = true
        defer { cargando = false }
        do {
            producto = try await Product.products(for: [Self.productoId]).first
        } catch {
            registro.error("No se pudo cargar el producto: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Revisa la compra y la regla de la 1.0, y publica el acceso.
    public func actualizar() async {
        var compra = false
        for await resultado in Transaction.currentEntitlements {
            if case let .verified(t) = resultado, t.productID == Self.productoId, t.revocationDate == nil { compra = true }
        }
        var app10: Bool?
        do {
            if case let .verified(t) = try await AppTransaction.shared {
                app10 = CompradorAnterior.compro10(originalAppVersion: t.originalAppVersion)
            }
        } catch {
            registro.info("AppTransaction no disponible: se usa lo guardado (\(error.localizedDescription, privacy: .public))")
        }
        var simular10 = false
        #if DEBUG
        simular10 = defaults.bool(forKey: Self.claveSimular10)
        if defaults.string(forKey: "acceso") != nil { return } // capturas: acceso forzado por argumento
        #endif
        let r = DecisionAcceso.resolver(compra: compra, app10: app10, app10Guardado: defaults.object(forKey: Self.claveApp10) as? Bool,
                                        simular10: simular10)
        if let g = r.app10Guardar { defaults.set(g, forKey: Self.claveApp10) }
        defaults.set(r.acceso == .completo, forKey: EstadoAcceso.claveCompleto)
        EstadoAcceso.compartido.fijar(r.acceso)
    }

    /// Compra con la acción de SwiftUI (`@Environment(\.purchase)`), que conoce la escena.
    public func comprar(_ comprarProducto: (Product) async throws -> Product.PurchaseResult) async {
        guard let producto, !ocupado else { return }
        ocupado = true
        defer { ocupado = false }
        do {
            switch try await comprarProducto(producto) {
            case let .success(verificacion):
                if case let .verified(t) = verificacion {
                    await t.finish()
                } else {
                    mensaje = L("compra.error")
                }
                await actualizar()
            case .pending:
                mensaje = L("compra.pendiente")
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            registro.error("Compra fallida: \(error.localizedDescription, privacy: .public)")
            mensaje = L("compra.error")
        }
    }

    /// "Restaurar compras": sincroniza con la App Store y vuelve a revisar.
    public func restaurar() async {
        guard !ocupado else { return }
        ocupado = true
        defer { ocupado = false }
        do {
            try await AppStore.sync()
            await actualizar()
            mensaje = EstadoAcceso.compartido.completo ? L("compra.restaurada") : L("compra.nadaQueRestaurar")
        } catch {
            registro.error("Restaurar falló: \(error.localizedDescription, privacy: .public)")
            mensaje = L("compra.error")
        }
    }
}
