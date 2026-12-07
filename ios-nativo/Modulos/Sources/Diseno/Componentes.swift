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

/// Se encoge un poco al tocarlo, con resorte.
public struct PulsarEscala: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.6), value: configuration.isPressed)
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
