import Combine
import Foundation

/// Acceso a la app (1.2): gratis para empezar; la compra única "Lunacuento completo" lo abre todo.
public enum NivelAcceso: String, Sendable {
    case completo, gratis
}

/// Qué queda abierto sin comprar. Siempre son los primeros elementos de cada lista, en el orden en que
/// la app los muestra. Lógica pura (con pruebas).
public enum BloqueAcceso: CaseIterable, Sendable {
    case cuentos          // los 2 primeros del estante
    case sonidosDormir    // Lluvia
    case nivelesMemorice  // fácil
    case letras           // A–E
    case puzzlesPorNivel  // el primer puzzle de cada nivel
    case laminas          // 3 láminas de Dibujo
    case nivelesMates     // nivel 1
    case nivelesComprension // nivel 1

    /// Cuántos elementos quedan abiertos en gratis.
    public var gratis: Int {
        switch self {
        case .cuentos: return 2
        case .sonidosDormir: return 1
        case .nivelesMemorice: return 1
        case .letras: return 5
        case .puzzlesPorNivel: return 1
        case .laminas: return 3
        case .nivelesMates: return 1
        case .nivelesComprension: return 1
        }
    }
}

public enum MapaAcceso {
    /// ¿Está abierto el elemento en la posición `indice` (desde 0) del bloque?
    public static func abierto(_ bloque: BloqueAcceso, indice: Int, acceso: NivelAcceso) -> Bool {
        acceso == .completo || (indice >= 0 && indice < bloque.gratis)
    }

    /// Cuento por id, según su posición en el catálogo (el orden del estante).
    public static func cuentoAbierto(_ id: String, en cuentos: [Cuento], acceso: NivelAcceso) -> Bool {
        guard let i = cuentos.firstIndex(where: { $0.id == id }) else { return acceso == .completo }
        return abierto(.cuentos, indice: i, acceso: acceso)
    }
}

/// Estado de acceso observable. Lo actualiza el módulo Compras (StoreKit); el resto de la app solo lo lee.
/// Arranca con la última respuesta guardada, para no bloquear nunca a quien ya tenía acceso.
public final class EstadoAcceso: ObservableObject {
    public static let compartido = EstadoAcceso()

    /// Última decisión guardada (la escribe Compras).
    public static let claveCompleto = "lc_acceso_completo"

    @Published public private(set) var acceso: NivelAcceso
    /// Primer arranque (sin decisión guardada): todavía no se sabe si hay acceso. Mientras tanto no se
    /// muestran candados, para que quien compró la 1.0 no los vea un instante. Termina con la primera
    /// respuesta de Compras (`fijar`) o a los `espera` segundos (queda en gratis).
    @Published public private(set) var pendiente: Bool

    /// La app registra aquí cómo pedir la compra: portón para adultos y luego la pantalla de compra.
    public static var pedirCompra: (() -> Void)?

    public init(defaults: UserDefaults = .standard, espera: TimeInterval = 2) {
        var completo = defaults.bool(forKey: Self.claveCompleto)
        var guardado = defaults.object(forKey: Self.claveCompleto) != nil
        #if DEBUG
        // Solo capturas y pruebas: "-acceso gratis" o "-acceso completo".
        if let forzado = defaults.string(forKey: "acceso") { completo = forzado == "completo"; guardado = true }
        #endif
        acceso = completo ? .completo : .gratis
        pendiente = !guardado
        if pendiente {
            DispatchQueue.main.asyncAfter(deadline: .now() + espera) { [weak self] in self?.pendiente = false }
        }
    }

    public var completo: Bool { acceso == .completo }

    public func fijar(_ nuevo: NivelAcceso) {
        let aplicar = {
            if self.acceso != nuevo { self.acceso = nuevo }
            if self.pendiente { self.pendiente = false }
        }
        if Thread.isMainThread { aplicar() } else { DispatchQueue.main.async(execute: aplicar) }
    }

    /// Mientras `pendiente`, todo se ve abierto (sin candados).
    public func abierto(_ bloque: BloqueAcceso, _ indice: Int) -> Bool {
        pendiente || MapaAcceso.abierto(bloque, indice: indice, acceso: acceso)
    }

    public func cuentoAbierto(_ id: String) -> Bool {
        pendiente || MapaAcceso.cuentoAbierto(id, en: Biblioteca.catalogo.cuentos, acceso: acceso)
    }

    /// Cuentos abiertos, en el orden del estante (para la Noche de cuentos).
    public var cuentosAbiertos: [Cuento] { Biblioteca.catalogo.cuentos.filter { cuentoAbierto($0.id) } }

    /// Lo que dice VoiceOver sobre un elemento con candado.
    public static var etiquetaBloqueado: String { L("acceso.bloqueado") }

    /// Toque en algo con candado: pide la compra (portón primero).
    public static func tocarBloqueado() { pedirCompra?() }
}
