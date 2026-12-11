import Contenido
import Diseno
import StoreKit
import SwiftUI

/// Pantalla de compra (solo se llega tras el portón para adultos): qué incluye, precio leído de StoreKit,
/// "Comprar", "Restaurar compras" y enlaces a Términos y Privacidad.
public struct CompraView: View {
    @ObservedObject private var tienda = Tienda.compartida
    @ObservedObject private var estado = EstadoAcceso.compartido
    @Environment(\.purchase) private var comprarAccion
    @Environment(\.dismiss) private var cerrar
    @Environment(\.horizontalSizeClass) private var claseAncho
    @State private var legal: Legal?

    public init() {}

    enum Legal: String, Identifiable {
        case terminos, privacidad
        var id: String { rawValue }
    }

    private static let incluye: [(simbolo: String, clave: String)] = [
        ("book.fill", "compra.incluyeCuentos"),
        ("moon.stars.fill", "compra.incluyeDormir"),
        ("puzzlepiece.fill", "compra.incluyePuzzles"),
        ("paintbrush.pointed.fill", "compra.incluyeLaminas"),
        ("star.fill", "compra.incluyeJuegos"),
    ]

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 54, weight: .semibold))
                        .foregroundStyle(Paleta.sun)
                        .accessibilityHidden(true)
                    VStack(spacing: 6) {
                        Text(verbatim: L("compra.titulo"))
                            .font(.baloo(34, .negrita, relativoA: .largeTitle))
                            .foregroundStyle(Paleta.moonText)
                            .multilineTextAlignment(.center)
                            .accessibilityAddTraits(.isHeader)
                        Text(verbatim: L("compra.subtitulo"))
                            .font(.nunito(17, .semi, relativoA: .body))
                            .foregroundStyle(Paleta.moonMuted)
                            .multilineTextAlignment(.center)
                    }
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(Self.incluye, id: \.clave) { item in
                            Label {
                                Text(verbatim: L(item.clave))
                                    .font(.nunito(17, .negrita, relativoA: .body))
                                    .foregroundStyle(Paleta.moonText)
                            } icon: {
                                Image(systemName: item.simbolo).foregroundStyle(Paleta.sun)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Paleta.night2))

                    if estado.completo {
                        Label(L("compra.yaTienes"), systemImage: "checkmark.seal.fill")
                            .font(.nunito(18, .extra, relativoA: .headline))
                            .foregroundStyle(Paleta.sun)
                    } else {
                        botonComprar
                    }
                    Button {
                        Task { await tienda.restaurar() }
                    } label: {
                        Text(verbatim: L("compra.restaurar"))
                            .font(.nunito(17, .extra, relativoA: .body))
                            .foregroundStyle(Paleta.moonText)
                            .underline()
                            .frame(minHeight: 44)
                    }
                    .disabled(tienda.ocupado)

                    if let mensaje = tienda.mensaje {
                        Text(verbatim: mensaje)
                            .font(.nunito(15, .semi, relativoA: .footnote))
                            .foregroundStyle(Paleta.moonMuted)
                            .multilineTextAlignment(.center)
                    }
                    Text(verbatim: L("compra.nota"))
                        .font(.nunito(14, .semi, relativoA: .footnote))
                        .foregroundStyle(Paleta.moonMuted)
                        .multilineTextAlignment(.center)
                    HStack(spacing: 22) {
                        enlace(.terminos, L("compra.terminos"))
                        enlace(.privacidad, L("compra.privacidad"))
                    }
                }
                .padding(24)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
            .background(Paleta.night.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("mobile.done")) { cerrar() }.tint(Paleta.sun)
                }
            }
            .sheet(item: $legal) { l in TextoLegalView(legal: l) }
        }
        .task {
            tienda.mensaje = nil
            await tienda.cargarProducto()
        }
    }

    @ViewBuilder private var botonComprar: some View {
        if let producto = tienda.producto {
            Button {
                Task { await tienda.comprar { try await comprarAccion($0) } }
            } label: {
                HStack(spacing: 10) {
                    if tienda.ocupado { ProgressView().tint(Paleta.sunInk) }
                    Text(verbatim: L("compra.comprar").replacingOccurrences(of: "{p}", with: producto.displayPrice))
                        .font(.baloo(22, .semi, relativoA: .headline))
                }
                .foregroundStyle(Paleta.sunInk)
                .padding(.horizontal, 34)
                .frame(minHeight: 58)
                .background(Capsule().fill(Paleta.sun))
            }
            .buttonStyle(PulsarEscala())
            .disabled(tienda.ocupado)
            Text(verbatim: L("compra.pagoUnico"))
                .font(.nunito(15, .semi, relativoA: .footnote))
                .foregroundStyle(Paleta.moonMuted)
        } else if tienda.cargando {
            ProgressView().tint(Paleta.sun).frame(minHeight: 58)
        } else {
            Text(verbatim: L("compra.noDisponible"))
                .font(.nunito(16, .semi, relativoA: .body))
                .foregroundStyle(Paleta.moonMuted)
                .multilineTextAlignment(.center)
        }
    }

    @ViewBuilder private func enlace(_ l: Legal, _ titulo: String) -> some View {
        if let url = EnlacesLegales.url(l) {
            Link(destination: url) { textoEnlace(titulo) }
        } else {
            Button { legal = l } label: { textoEnlace(titulo) }
        }
    }

    private func textoEnlace(_ t: String) -> some View {
        Text(verbatim: t)
            .font(.nunito(15, .negrita, relativoA: .footnote))
            .foregroundStyle(Paleta.moonText)
            .underline()
            .frame(minHeight: 44)
    }
}

/// Términos y Privacidad en la web publicada (las mismas URL que usa App Store Connect, con barra final).
/// Solo se llega aquí tras el portón para adultos. Si `sitio` quedara vacío, se muestra el resumen interno.
enum EnlacesLegales {
    static let sitio = "https://lunacuento.vercel.app"

    static func url(_ l: CompraView.Legal, idioma: Idioma = .actual) -> URL? {
        guard !sitio.isEmpty else { return nil }
        return URL(string: "\(sitio)/\(idioma == .en ? "en" : "es")/\(l == .terminos ? "terminos" : "privacidad")/")
    }
}

/// Resumen de Términos o Privacidad (respaldo sin web).
struct TextoLegalView: View {
    let legal: CompraView.Legal
    @Environment(\.dismiss) private var cerrar

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(verbatim: L(legal == .terminos ? "compra.terminosTexto" : "compra.privacidadTexto"))
                    .font(.nunito(17, .semi, relativoA: .body))
                    .foregroundStyle(Paleta.ink)
                    .padding(24)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .navigationTitle(L(legal == .terminos ? "compra.terminos" : "compra.privacidad"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button(L("mobile.done")) { cerrar() } } }
        }
        .tint(Paleta.violetInk)
    }
}
