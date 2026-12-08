import CoreMotion
import SwiftUI

/// Inclinación del dispositivo, suave y normalizada (-1…1), para un paralaje muy leve del cielo.
/// No pide permisos. En el simulador (sin sensores) se queda en 0.
@MainActor
public final class MovimientoSuave: ObservableObject {
    @Published public private(set) var x: CGFloat = 0
    @Published public private(set) var y: CGFloat = 0

    private let gestor = CMMotionManager()
    private var referencia: (roll: Double, pitch: Double)?

    public init() {}

    /// Convierte un giro en radianes a -1…1 (se satura a `rango`).
    nonisolated static func normalizar(_ delta: Double, rango: Double = 0.35) -> CGFloat {
        CGFloat(min(max(delta / rango, -1), 1))
    }

    /// Acerca `actual` a `objetivo` (filtro paso bajo): evita temblores.
    nonisolated static func suavizar(_ actual: CGFloat, hacia objetivo: CGFloat, factor: CGFloat = 0.08) -> CGFloat {
        actual + (objetivo - actual) * factor
    }

    public func iniciar() {
        guard gestor.isDeviceMotionAvailable, !gestor.isDeviceMotionActive else { return }
        gestor.deviceMotionUpdateInterval = 1.0 / 30
        gestor.startDeviceMotionUpdates(to: .main) { [weak self] datos, _ in
            guard let self, let datos else { return }
            let roll = datos.attitude.roll, pitch = datos.attitude.pitch
            if self.referencia == nil { self.referencia = (roll, pitch) }
            guard let ref = self.referencia else { return }
            self.x = Self.suavizar(self.x, hacia: Self.normalizar(roll - ref.roll))
            self.y = Self.suavizar(self.y, hacia: Self.normalizar(pitch - ref.pitch))
        }
    }

    public func detener() {
        gestor.stopDeviceMotionUpdates()
        referencia = nil
        x = 0
        y = 0
    }
}
