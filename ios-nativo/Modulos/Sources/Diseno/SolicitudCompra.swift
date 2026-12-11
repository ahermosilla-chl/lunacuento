import SwiftUI

/// Toque en algo con candado → portón para adultos → pantalla de compra.
/// Lo presenta la pantalla de más arriba que esté a la vista (la raíz, o Hora de dormir encima de ella):
/// cada una se apila al aparecer con `.atenderCompra()`. La app registra la vista de compra (`vista`),
/// porque Diseno no depende del módulo Compras.
public final class SolicitudCompra: ObservableObject {
    public static let compartida = SolicitudCompra()

    /// La pantalla de compra (la registra la app).
    public static var vista: (() -> AnyView)?

    @Published fileprivate var pedido: UUID?
    fileprivate var pila: [UUID] = []

    /// Abre el portón en la pantalla de arriba.
    public func pedir() {
        guard pedido == nil, let arriba = pila.last else { return }
        pedido = arriba
    }
}

struct AtenderCompra: ViewModifier {
    @ObservedObject private var solicitud = SolicitudCompra.compartida
    @State private var id = UUID()
    @State private var compra = false
    let ingles: Bool

    func body(content: Content) -> some View {
        content
            .onAppear { solicitud.pila.removeAll { $0 == id }; solicitud.pila.append(id) }
            .onDisappear { solicitud.pila.removeAll { $0 == id } }
            .sheet(isPresented: Binding(get: { solicitud.pedido == id }, set: { if !$0 { solicitud.pedido = nil } })) {
                PortonAdultos(ingles: ingles) {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { compra = true }
                }
            }
            .sheet(isPresented: $compra) { SolicitudCompra.vista?() }
    }
}

public extension View {
    /// Esta pantalla presenta el portón y la compra cuando se toca algo con candado.
    func atenderCompra(ingles: Bool) -> some View { modifier(AtenderCompra(ingles: ingles)) }
}
