import Contenido
import Foundation

/// Quienes pagaron la 1.0 (app de pago al descargar) tienen todo abierto sin comprar.
///
/// `AppTransaction.originalAppVersion` en iOS es el **número de build** (`CFBundleVersion`) con el que se
/// descargó la app por primera vez, no la versión de marketing. La 1.0 salió con builds 1–3; la 1.2 gratis
/// empieza en el build 4. En sandbox y TestFlight `originalAppVersion` vale siempre "1.0": no es un número
/// entero, así que cuenta como **no** comprador de la 1.0. Para probar ese caso hay un interruptor solo
/// DEBUG en Ajustes ("Simular comprador de la 1.0").
public enum CompradorAnterior {
    /// Primer `CFBundleVersion` de la app gratuita (1.2 build 4).
    public static let primerBuildGratis = 4

    public static func compro10(originalAppVersion: String) -> Bool {
        guard let build = Int(originalAppVersion.trimmingCharacters(in: .whitespaces)) else { return false }
        return build < primerBuildGratis
    }
}

/// Junta las fuentes de acceso. Si `AppTransaction` falló o no hay red (`app10 == nil`), vale la última
/// respuesta guardada: nunca se le quita el acceso a quien ya lo tenía.
public enum DecisionAcceso {
    public struct Resultado: Equatable {
        public let acceso: NivelAcceso
        /// Lo que hay que guardar como "compró la 1.0" (nil: nada que guardar todavía).
        public let app10Guardar: Bool?
    }

    public static func resolver(compra: Bool, app10: Bool?, app10Guardado: Bool?, simular10: Bool = false) -> Resultado {
        let app10Efectivo = app10 ?? app10Guardado ?? false
        let completo = compra || app10Efectivo || simular10
        return Resultado(acceso: completo ? .completo : .gratis, app10Guardar: app10 ?? app10Guardado)
    }
}
