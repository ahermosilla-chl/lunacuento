import SwiftUI

// ILUSTRACION-PENDIENTE: respaldos para cuentos que aún no tienen portada ni páginas ilustradas
// (el-doctor-de-peluche, un-dia-gris, el-columpio-de-dos, la-sonrisa-de-la-luna). Cuando lleguen
// las imágenes `portada-*` y `pagina-*-n`, se usan solas y estos respaldos dejan de verse.

/// Portada de respaldo: color de tapa del cuento, ícono simple del tema y título.
public struct PortadaRespaldo: View {
    let titulo: String
    let colorHex: String
    let icono: String
    var conTitulo = true

    public init(titulo: String, colorHex: String, temas: [String], conTitulo: Bool = true) {
        self.titulo = titulo
        self.colorHex = colorHex
        self.icono = Self.icono(temas: temas)
        self.conTitulo = conTitulo
    }

    /// Ícono SF Symbols según el primer tema conocido del cuento.
    public static func icono(temas: [String]) -> String {
        let mapa = [
            "dark": "moon.stars.fill", "sleep": "moon.zzz.fill", "share": "heart.fill",
            "school": "backpack.fill", "sibling": "figure.2.and.child.holdinghands",
            "brave": "cross.case.fill", "feelings": "cloud.sun.fill", "friend": "person.2.fill",
            "habits": "sparkles",
        ]
        return temas.lazy.compactMap { mapa[$0] }.first ?? "book.closed.fill"
    }

    public var body: some View {
        GeometryReader { geo in
            let ancho = geo.size.width
            ZStack {
                RoundedRectangle(cornerRadius: max(8, ancho * 0.08), style: .continuous)
                    .fill(Color(hexTexto: colorHex))
                // Lomo: franja más oscura a la izquierda, como una tapa dura.
                HStack(spacing: 0) {
                    Rectangle().fill(Color.black.opacity(0.14)).frame(width: ancho * 0.07)
                    Spacer(minLength: 0)
                }
                .clipShape(RoundedRectangle(cornerRadius: max(8, ancho * 0.08), style: .continuous))
                VStack(spacing: ancho * 0.08) {
                    Spacer(minLength: 0)
                    ZStack {
                        Circle().fill(Color.white.opacity(0.22))
                        Image(systemName: icono)
                            .font(.system(size: ancho * 0.24, weight: .semibold))
                            .foregroundStyle(Paleta.moonText)
                    }
                    .frame(width: ancho * 0.5, height: ancho * 0.5)
                    if conTitulo {
                        Text(verbatim: titulo)
                            .font(.balooFija(max(11, ancho * 0.12), .negrita))
                            .foregroundStyle(Paleta.moonText)
                            .multilineTextAlignment(.center)
                            .lineLimit(3)
                            .minimumScaleFactor(0.6)
                            .padding(.horizontal, ancho * 0.1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.leading, ancho * 0.05)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Escena de respaldo para una página sin ilustración: cielo suave según el momento del día
/// (`day`, `dusk`, `night`), colinas con el color del cuento, sol o luna, ventana y amigos.
public struct EscenaRespaldo: View {
    let momento: String
    let luna: Bool
    let ventana: Bool
    let amigos: Bool
    let colorHex: String

    public init(momento: String, luna: Bool = false, ventana: Bool = false, amigos: Bool = false, colorHex: String) {
        self.momento = momento
        self.luna = luna
        self.ventana = ventana
        self.amigos = amigos
        self.colorHex = colorHex
    }

    private var cielo: [Color] {
        switch momento {
        case "night": [Color(hexTexto: "#2D2877"), Color(hexTexto: "#4A3FA8")]
        case "dusk": [Color(hexTexto: "#7C6CF0"), Color(hexTexto: "#FFB88A")]
        default: [Color(hexTexto: "#9FD3FA"), Color(hexTexto: "#E8F5FF")]
        }
    }

    private var noche: Bool { momento == "night" }

    public var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                LinearGradient(colors: cielo, startPoint: .top, endPoint: .bottom)
                if noche {
                    ForEach(0..<14, id: \.self) { i in
                        let x = (Double((i * 37) % 100) / 100) * w
                        let y = (Double((i * 53) % 55) / 100) * h
                        Circle().fill(Paleta.moonText.opacity(i % 3 == 0 ? 0.9 : 0.55))
                            .frame(width: i % 4 == 0 ? 4 : 2.5)
                            .position(x: x, y: y)
                    }
                }
                // Sol, o luna si es de noche (o la página la pide).
                Circle()
                    .fill(noche || luna ? Paleta.moon : Paleta.sun)
                    .frame(width: min(w, h) * 0.18)
                    .shadow(color: (noche || luna ? Paleta.moon : Paleta.sun).opacity(0.5), radius: 14)
                    .position(x: w * 0.8, y: h * 0.2)
                // Colinas.
                Ellipse().fill(Color(hexTexto: colorHex).opacity(noche ? 0.55 : 0.45))
                    .frame(width: w * 1.1, height: h * 0.5)
                    .position(x: w * 0.25, y: h * 0.98)
                Ellipse().fill(Color(hexTexto: colorHex).opacity(noche ? 0.8 : 0.7))
                    .frame(width: w * 1.2, height: h * 0.45)
                    .position(x: w * 0.85, y: h * 1.02)
                if ventana {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(Paleta.paper, lineWidth: 5)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.12)))
                        .overlay(Rectangle().fill(Paleta.paper).frame(width: 4))
                        .overlay(Rectangle().fill(Paleta.paper).frame(height: 4))
                        .frame(width: w * 0.24, height: h * 0.3)
                        .position(x: w * 0.22, y: h * 0.32)
                }
                if amigos {
                    HStack(alignment: .bottom, spacing: w * 0.03) {
                        Image(systemName: "figure.stand").font(.system(size: h * 0.2))
                        Image(systemName: "figure.wave").font(.system(size: h * 0.17))
                    }
                    .foregroundStyle(Paleta.paper.opacity(0.9))
                    .position(x: w * 0.5, y: h * 0.72)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
