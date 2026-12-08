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
                Text(atribuido)
                    .font(.balooFija(tamano * estilo.escala))
                    .foregroundStyle(estilo.tinta)
                    .lineSpacing(tamano * 0.28)
                    .minimumScaleFactor(0.55)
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

    private var atribuido: AttributedString {
        var base = AttributedString(texto)
        if let ns = resaltado, let rango = Range<AttributedString.Index>(ns, in: base) {
            base[rango].backgroundColor = estilo.dormir ? Paleta.sun.opacity(0.4) : Paleta.sun
            base[rango].foregroundColor = estilo.dormir ? estilo.tinta : Paleta.sunInk
        }
        return base
    }
}

/// Página única (iPhone y iPad vertical): ilustración arriba y texto abajo.
struct PaginaUnica: View {
    let cuento: Cuento
    let indice: Int
    let nombre: String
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
                    texto: personalizar(cuento.paginas[indice].texto[idioma], nombre: nombre),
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
