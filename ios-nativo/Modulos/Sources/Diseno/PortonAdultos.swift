import SwiftUI

/// Desafío del portón para adultos: una suma escrita con palabras (un niño pequeño no la lee).
public struct DesafioPorton: Equatable, Sendable {
    public let a: Int
    public let b: Int
    public let opciones: [Int]

    public var respuesta: Int { a + b }

    public init(a: Int, b: Int, opciones: [Int]) {
        self.a = a
        self.b = b
        self.opciones = opciones
    }

    public static func nuevo<G: RandomNumberGenerator>(usando g: inout G) -> DesafioPorton {
        let a = Int.random(in: 4 ... 9, using: &g)
        let b = Int.random(in: 3 ... 9, using: &g)
        var opciones: Set<Int> = [a + b]
        while opciones.count < 4 { opciones.insert(Int.random(in: 7 ... 18, using: &g)) }
        return DesafioPorton(a: a, b: b, opciones: Array(opciones).shuffled(using: &g))
    }

    public static func nuevo() -> DesafioPorton {
        var g = SystemRandomNumberGenerator()
        return nuevo(usando: &g)
    }

    public func esCorrecta(_ valor: Int) -> Bool { valor == respuesta }

    static let palabrasES = ["cero", "uno", "dos", "tres", "cuatro", "cinco", "seis", "siete", "ocho", "nueve"]
    static let palabrasEN = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]

    public func pregunta(ingles: Bool) -> String {
        ingles
            ? "What is \(Self.palabrasEN[a]) plus \(Self.palabrasEN[b])?"
            : "¿Cuánto es \(Self.palabrasES[a]) más \(Self.palabrasES[b])?"
    }
}

/// Portón mínimo para adultos (F2): antes de compartir o exportar. F4 lo amplía a compras y ajustes.
public struct PortonAdultos: View {
    private let alPasar: () -> Void
    @Environment(\.dismiss) private var cerrar
    @State private var desafio = DesafioPorton.nuevo()
    @State private var fallo = false

    private let ingles: Bool

    /// `ingles`: lo decide quien lo abre (`Idioma.actual == .en`); Diseno no depende de Contenido.
    public init(ingles: Bool, alPasar: @escaping () -> Void) {
        self.ingles = ingles
        self.alPasar = alPasar
    }

    public var body: some View {
        VStack(spacing: 22) {
            Image(systemName: "lock.fill")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(Paleta.violetInk)
                .accessibilityHidden(true)
            Text(verbatim: ingles ? "For grown-ups" : "Solo para adultos")
                .font(.baloo(28, .negrita, relativoA: .title))
                .foregroundStyle(Paleta.ink)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: desafio.pregunta(ingles: ingles))
                .font(.nunito(20, .negrita, relativoA: .title3))
                .foregroundStyle(Paleta.ink)
                .multilineTextAlignment(.center)
            HStack(spacing: 12) {
                ForEach(desafio.opciones, id: \.self) { valor in
                    Button {
                        if desafio.esCorrecta(valor) {
                            cerrar()
                            alPasar()
                        } else {
                            fallo = true
                            desafio = DesafioPorton.nuevo()
                        }
                    } label: {
                        Text(verbatim: "\(valor)")
                            .font(.nunito(24, .extra, relativoA: .title2))
                            .foregroundStyle(.white)
                            .frame(minWidth: 64, minHeight: 64)
                            .background(Circle().fill(Paleta.violet))
                    }
                    .buttonStyle(PulsarEscala())
                }
            }
            if fallo {
                Text(verbatim: ingles ? "Try again" : "Prueba otra vez")
                    .font(.nunito(16, .semi))
                    .foregroundStyle(Paleta.muted)
            }
            Button(ingles ? "Cancel" : "Cancelar") { cerrar() }
                .font(.nunito(17, .negrita))
                .foregroundStyle(Paleta.violetInk)
                .frame(minHeight: 44)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Paleta.bg.ignoresSafeArea())
    }
}
