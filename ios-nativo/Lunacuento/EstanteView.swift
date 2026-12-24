import SwiftUI
import Contenido
import Diseno
import Lector

/// Estante (1.3): sin filtros. Arriba, los cuentos abiertos, listos para escuchar. Debajo, los que abre
/// "Lunacuento completo": a todo color, con un candado pequeño (nunca la luna, que es dormir) y UNA sola
/// entrada para adultos (portón → compra). Tocar un libro cerrado solo lo hace moverse y señala esa entrada.
struct EstanteView: View {
    @Environment(\.horizontalSizeClass) private var claseAncho
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @ObservedObject private var acceso = EstadoAcceso.compartido
    @State private var ruta: [String] = []
    @State private var anchoVista: CGFloat = 390
    @State private var sacudido: String?
    @State private var llamada = 0
    @State private var lamina: String?
    @Namespace private var espacio

    private let catalogo = Biblioteca.catalogo
    private let idioma = Idioma.actual
    private let separacion: CGFloat = 18
    private let margen: CGFloat = 20

    private var regular: Bool { claseAncho == .regular }
    private var porFila: Int { regular ? (anchoVista > 1000 ? 4 : 3) : 2 }
    private var anchoPortada: CGFloat {
        let libre = min(anchoVista, 1100) - margen * 2 - separacion * CGFloat(porFila - 1)
        return min(max(libre / CGFloat(porFila), 110), 260)
    }

    private var abiertos: [Cuento] { catalogo.cuentos.filter { acceso.cuentoAbierto($0.id) } }
    private var cerrados: [Cuento] { catalogo.cuentos.filter { !acceso.cuentoAbierto($0.id) } }

    var body: some View {
        NavigationStack(path: $ruta) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    CabeceraSeccion(L("estante.titulo"), volver: L("estante.volver"), sobreNoche: true)
                        .padding(.horizontal, margen)
                        .padding(.top, 12)
                        .padding(.bottom, 18)
                    if !cerrados.isEmpty { rotuloSeccion(L("estante.abiertos"), simbolo: "play.circle.fill") }
                    filas(abiertos, bloqueados: false)
                    if !cerrados.isEmpty {
                        cabeceraCompleto
                        filas(cerrados, bloqueados: true)
                    }
                }
                .frame(maxWidth: 1100)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 40)
            }
            .background(Paleta.night3.ignoresSafeArea())
            .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { anchoVista = $0 }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { id in
                if let cuento = Biblioteca.cuento(id: id) {
                    LectorDestino(cuento: cuento, espacio: espacio, alPintar: nil)
                }
            }
        }
    }

    private func rotuloSeccion(_ texto: String, simbolo: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: simbolo).font(.system(size: 17, weight: .bold)).foregroundStyle(Paleta.sun)
            Text(verbatim: texto).font(.baloo(22, .semi, relativoA: .title2)).foregroundStyle(Paleta.moonText)
        }
        .padding(.horizontal, margen)
        .padding(.bottom, 14)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    /// Título de la parte de pago y la única entrada para adultos.
    private var cabeceraCompleto: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                rotuloSeccion(L("estante.completo"), simbolo: "lock.fill").padding(.bottom, -14)
                Spacer(minLength: 0)
                botonAdultos.padding(.trailing, margen)
            }
            VStack(alignment: .leading, spacing: 10) {
                rotuloSeccion(L("estante.completo"), simbolo: "lock.fill").padding(.bottom, -14)
                botonAdultos.padding(.leading, margen)
            }
        }
        .padding(.top, 34)
        .padding(.bottom, 14)
    }

    private var botonAdultos: some View {
        Button {
            EstadoAcceso.tocarBloqueado()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "person.fill").font(.system(size: 15, weight: .bold))
                Text(verbatim: L("estante.adultos")).font(.nunito(16, .extra, relativoA: .callout)).lineLimit(1)
            }
            .foregroundStyle(Paleta.sunInk)
            .padding(.horizontal, 18)
            .frame(minHeight: 48)
            .background(Capsule().fill(Paleta.sun))
            .symbolEffect(.bounce, value: reducirMovimiento ? 0 : llamada)
        }
        .buttonStyle(PulsarEscala())
        .scaleEffect(llamada % 2 == 1 && !reducirMovimiento ? 1.08 : 1)
        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: llamada)
    }

    private func filas(_ cuentos: [Cuento], bloqueados: Bool) -> some View {
        let grupos = stride(from: 0, to: cuentos.count, by: porFila).map {
            Array(cuentos[$0 ..< min($0 + porFila, cuentos.count)])
        }
        return VStack(spacing: 26) {
            ForEach(Array(grupos.enumerated()), id: \.offset) { _, fila in
                let vacios = porFila - fila.count
                VStack(spacing: 0) {
                    HStack(alignment: .bottom, spacing: separacion) {
                        ForEach(fila) { c in libro(c, bloqueado: bloqueados).frame(maxWidth: .infinity) }
                        ForEach(0 ..< vacios, id: \.self) { _ in Color.clear.frame(maxWidth: .infinity) }
                    }
                    .padding(.horizontal, margen)
                    TablonMadera()
                    HStack(alignment: .top, spacing: separacion) {
                        ForEach(fila) { c in rotulo(c).frame(maxWidth: .infinity) }
                        ForEach(0 ..< vacios, id: \.self) { _ in Color.clear.frame(maxWidth: .infinity) }
                    }
                    .padding(.horizontal, margen)
                    .padding(.top, 12)
                }
            }
        }
    }

    private func libro(_ c: Cuento, bloqueado: Bool) -> some View {
        Button {
            if bloqueado {
                // Sin portón por libro: el libro se mueve y la entrada para adultos llama la atención.
                Sonidos.tocar(.pop)
                sacudido = c.id
                llamada += 1
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                    if sacudido == c.id { sacudido = nil }
                    llamada += 1
                }
            } else {
                ruta.append(c.id)
            }
        } label: {
            LibroPortada(imagen: c.portada, ancho: anchoPortada, titulo: c.titulo[idioma], color: c.color, temas: c.temas)
                .candado(bloqueado, tamano: 34, etiqueta: EstadoAcceso.etiquetaBloqueado, aColor: true)
                .rotationEffect(.degrees(sacudido == c.id && !reducirMovimiento ? -3 : 0))
                .animation(.spring(response: 0.18, dampingFraction: 0.25), value: sacudido)
                .matchedTransitionSource(id: c.id, in: espacio)
        }
        .buttonStyle(LevantarLibro())
        .accessibilityLabel(c.titulo[idioma] + ", " + etiquetaEdad(c))
    }

    private func rotulo(_ c: Cuento) -> some View {
        VStack(spacing: 2) {
            Text(verbatim: c.titulo[idioma])
                .font(.baloo(17, .semi, relativoA: .callout))
                .foregroundStyle(Paleta.moonText)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Text(verbatim: etiquetaEdad(c))
                .font(.nunito(13, .semi, relativoA: .caption))
                .foregroundStyle(Paleta.moonMuted)
                .lineLimit(1)
        }
        .frame(maxWidth: anchoPortada)
        .accessibilityHidden(true)
    }

    private func etiquetaEdad(_ c: Cuento) -> String {
        c.edad + " · " + String(c.minutos) + " min"
    }
}
