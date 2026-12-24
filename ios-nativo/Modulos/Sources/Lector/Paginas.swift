import SwiftUI
import Contenido
import Diseno

/// Colores y tamaños de una página según el modo (normal o dormir).
struct EstiloPagina {
    var dormir: Bool
    var fondo: Color { dormir ? Paleta.paperSleep : Paleta.paper }
    var tinta: Color { dormir ? Paleta.paperSleepInk : Paleta.paperInk }
    var numero: Color { dormir ? Paleta.paperSleepInk.opacity(0.7) : Color(hexTexto: "#706C8C") }
    var escala: CGFloat { dormir ? 1.2 : 1 }
}

/// Ilustración de una página del cuento.
struct PaginaIlustracion: View {
    let nombre: String
    let estilo: EstiloPagina
    var redondeo: CGFloat = 14
    /// Para el respaldo cuando no hay ilustración de página ni portada.
    var escena: Escena? = nil
    var color = "#6D5BFF"

    var body: some View {
        ZStack {
            estilo.fondo
            if let imagen = Ilustraciones.imagen(nombre) {
                // Color.clear toma el tamaño propuesto; la imagen llena ese marco sin ensanchar la página.
                Color.clear
                    .overlay {
                        Image(uiImage: imagen)
                            .resizable()
                            .scaledToFill()
                    }
                    .clipShape(RoundedRectangle(cornerRadius: redondeo, style: .continuous))
                    .padding(estilo.dormir ? 10 : 12)
                    .brightness(estilo.dormir ? -0.25 : 0)
            } else if let escena {
                // Plan B (ILUSTRACION-PENDIENTE): escena de respaldo solo si faltan la página y la portada.
                EscenaRespaldo(momento: escena.t, luna: escena.moon ?? false, ventana: escena.win ?? false,
                               amigos: escena.friends ?? false, colorHex: color)
                    .clipShape(RoundedRectangle(cornerRadius: redondeo, style: .continuous))
                    .padding(estilo.dormir ? 10 : 12)
                    .brightness(estilo.dormir ? -0.25 : 0)
            }
        }
        .clipped()
    }
}

/// Texto de una página, con la palabra que se está leyendo iluminada.
struct PaginaTexto: View {
    let texto: String
    let numero: Int
    let tamano: CGFloat
    let estilo: EstiloPagina
    let resaltado: NSRange?
    var arriba = false

    var body: some View {
        ZStack {
            estilo.fondo
            VStack(spacing: 0) {
                // El texto usa el tamaño más grande que quepa entero, bajando de a poco. (Con
                // `minimumScaleFactor`, un texto de varias líneas que no cabía saltaba de golpe al mínimo:
                // en iPhone el inglés quedaba diminuto.)
                ViewThatFits(in: .vertical) {
                    ForEach(Self.escalones, id: \.self) { f in
                        bloque(f).fixedSize(horizontal: false, vertical: true)
                    }
                    bloque(Self.escalones.last ?? 0.6).minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: arriba ? .topLeading : .leading)
                Text(verbatim: String(numero))
                    .font(.nunito(14, .negrita, relativoA: .footnote))
                    .foregroundStyle(estilo.numero)
                    .padding(.top, 6)
            }
            .padding(.horizontal, tamano * 1.4)
            .padding(.vertical, tamano * 1.1)
        }
    }

    /// Tamaños que se prueban, del normal al más chico.
    static let escalones: [CGFloat] = [1, 0.92, 0.84, 0.76, 0.68, 0.6]

    private func bloque(_ factor: CGFloat) -> some View {
        textoIluminado
            .textRenderer(ResaltadoRedondeado(color: estilo.dormir ? Paleta.sun.opacity(0.4) : Paleta.sun))
            .font(.balooFija(tamano * estilo.escala * factor))
            .foregroundStyle(estilo.tinta)
            .lineSpacing(tamano * 0.28 * factor)
    }

    /// El texto partido en antes · palabra que suena · después. La palabra lleva una marca que
    /// `ResaltadoRedondeado` pinta por detrás; el texto no cambia de tamaño ni de lugar al iluminarse.
    private var textoIluminado: Text {
        let (mostrado, rango) = Palabras.rayasUnidas(texto, rango: resaltado)
        guard let ns = rango, let r = Range(ns, in: mostrado) else { return Text(verbatim: mostrado) }
        let palabra = Text(verbatim: String(mostrado[r]))
            .foregroundStyle(estilo.dormir ? estilo.tinta : Paleta.sunInk)
            .customAttribute(MarcaResaltado())
        return Text("\(Text(verbatim: String(mostrado[..<r.lowerBound])))\(palabra)\(Text(verbatim: String(mostrado[r.upperBound...])))")
    }
}

/// Marca de la palabra que se está leyendo.
struct MarcaResaltado: TextAttribute {}

/// Pinta un fondo de esquinas redondeadas, con un poco de margen, detrás de la palabra marcada.
/// Solo dibuja: no participa en el cálculo de líneas, así que el texto no se mueve.
struct ResaltadoRedondeado: TextRenderer {
    let color: Color

    func draw(layout: Text.Layout, in contexto: inout GraphicsContext) {
        for linea in layout {
            var caja: CGRect?
            for tramo in linea where tramo[MarcaResaltado.self] != nil {
                caja = caja.map { $0.union(tramo.typographicBounds.rect) } ?? tramo.typographicBounds.rect
            }
            if let caja {
                let alto = caja.height
                let fondo = caja.insetBy(dx: -alto * 0.14, dy: alto * 0.06)
                contexto.fill(Path(roundedRect: fondo, cornerRadius: alto * 0.24, style: .continuous), with: .color(color))
            }
            for tramo in linea { contexto.draw(tramo) }
        }
    }
}

/// Página única (iPhone y iPad vertical): ilustración arriba y texto abajo.
struct PaginaUnica: View {
    let cuento: Cuento
    let indice: Int
    let idioma: Idioma
    let estilo: EstiloPagina
    let resaltado: NSRange?
    /// Escala con el tamaño de texto del sistema (Dynamic Type).
    @ScaledMetric(relativeTo: .body) private var escalaTexto: CGFloat = 1

    var body: some View {
        GeometryReader { geo in
            let ancha = geo.size.width > 600
            VStack(spacing: 0) {
                PaginaIlustracion(nombre: Ilustraciones.nombrePagina(cuento.paginas[indice].imagen, portada: cuento.portada), estilo: estilo,
                                  escena: cuento.paginas[indice].escena, color: cuento.color)
                    .frame(height: geo.size.height * (ancha ? 0.62 : 0.5))
                PaginaTexto(
                    texto: cuento.paginas[indice].texto[idioma],
                    numero: indice + 1,
                    tamano: max(15, min(geo.size.width / (ancha ? 16 : 17) * escalaTexto, ancha ? 46 : 24)),
                    estilo: estilo,
                    resaltado: resaltado,
                    arriba: ancha
                )
            }
        }
    }
}

/// Hoja en blanco (más allá de la última página).
struct PapelVacio: View {
    let estilo: EstiloPagina

    var body: some View {
        estilo.fondo
    }
}

/// Esquina que invita a pasar la página.
struct EsquinaPagina: View {
    var dormir = false

    var body: some View {
        GeometryReader { geo in
            Path { ruta in
                ruta.move(to: CGPoint(x: geo.size.width, y: geo.size.height - 56))
                ruta.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height))
                ruta.addLine(to: CGPoint(x: geo.size.width - 56, y: geo.size.height))
                ruta.closeSubpath()
            }
            .fill(dormir ? Color(hexTexto: "#2A2128") : Paleta.edge)
            .shadow(color: .black.opacity(dormir ? 0.08 : 0.15), radius: 4, x: -2, y: -2)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
