import SwiftUI

/// Botón píldora de acento (sol), de al menos 56 pt de alto.
public struct BotonPildora: View {
    private let titulo: String
    private let accion: () -> Void

    public init(_ titulo: String, accion: @escaping () -> Void) {
        self.titulo = titulo
        self.accion = accion
    }

    public var body: some View {
        Button(action: accion) {
            Text(verbatim: titulo)
                .font(.baloo(20, .semi, relativoA: .headline))
                .foregroundStyle(Paleta.sunInk)
                .padding(.horizontal, 30)
                .frame(minHeight: 56)
                .background(Capsule().fill(Paleta.sun))
        }
        .buttonStyle(PulsarEscala())
    }
}

/// Se encoge un poco al tocarlo, con resorte. Con "Reducir movimiento" no hay escala ni resorte:
/// solo baja la opacidad mientras se presiona.
public struct PulsarEscala: ButtonStyle {
    private let sonido: Sonido?

    /// `sonido`: suena (con háptica ligera) al presionar; `nil` para botones que ya suenan de otra forma.
    public init(sonido: Sonido? = .click) { self.sonido = sonido }

    public func makeBody(configuration: Configuration) -> some View {
        Cuerpo(configuracion: configuration, sonido: sonido)
    }

    private struct Cuerpo: View {
        let configuracion: ButtonStyleConfiguration
        let sonido: Sonido?
        @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

        var body: some View {
            configuracion.label
                .scaleEffect(configuracion.isPressed && !reducirMovimiento ? 0.96 : 1)
                .opacity(configuracion.isPressed && reducirMovimiento ? 0.7 : 1)
                .animation(reducirMovimiento ? nil : .spring(response: 0.28, dampingFraction: 0.5, blendDuration: 0), value: configuracion.isPressed)
                .onChange(of: configuracion.isPressed) { _, presionado in
                    if presionado, let sonido { Sonidos.tocar(sonido) }
                }
        }
    }
}

/// Cinta "Pronto" de los libros que aún no están.
public struct CintaPronto: View {
    private let texto: String

    public init(_ texto: String) {
        self.texto = texto
    }

    public var body: some View {
        Text(verbatim: texto)
            .font(.nunito(13, .extra, relativoA: .caption))
            .foregroundStyle(Paleta.sunInk)
            .padding(.horizontal, 12)
            .frame(minHeight: 26)
            .background(Capsule().fill(Paleta.sun))
    }
}

/// Insignia pequeña para edad, minutos y tema.
public struct Insignia: View {
    private let texto: String

    public init(_ texto: String) {
        self.texto = texto
    }

    public var body: some View {
        Text(verbatim: texto)
            .font(.nunito(14, .semi, relativoA: .footnote))
            .foregroundStyle(Paleta.violetInk)
            .padding(.horizontal, 12)
            .frame(minHeight: 30)
            .background(Capsule().fill(Paleta.violetSoft))
    }
}
