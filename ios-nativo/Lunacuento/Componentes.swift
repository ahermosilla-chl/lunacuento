import SwiftUI
import Contenido
import Diseno

/// Portada con volumen. Los libros "Pronto" llevan cinta.
struct LibroPortada: View {
    let imagen: String
    let ancho: CGFloat
    var pronto = false
    /// Datos para la portada de respaldo cuando la ilustración aún no existe.
    var titulo = ""
    var color = "#6D5BFF"
    var temas: [String] = []

    var body: some View {
        ZStack(alignment: .topTrailing) {
            if let portada = Ilustraciones.imagen(imagen) {
                Image(uiImage: portada)
                    .resizable()
                    .scaledToFill()
                    .frame(width: ancho, height: ancho * 1.5)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .saturation(pronto ? 0.6 : 1)
                    .shadow(color: Paleta.ink.opacity(0.35), radius: 8, x: 0, y: 8)
            } else {
                // Plan B (ILUSTRACION-PENDIENTE): portada de respaldo solo si falta la imagen; hoy todas existen.
                PortadaRespaldo(titulo: titulo, colorHex: color, temas: temas)
                    .frame(width: ancho, height: ancho * 1.5)
                    .saturation(pronto ? 0.6 : 1)
                    .shadow(color: Paleta.ink.opacity(0.35), radius: 8, x: 0, y: 8)
            }
            if pronto {
                CintaPronto(L("inicio.pronto")).padding(8)
            }
        }
        .frame(width: ancho, height: ancho * 1.5)
    }
}

/// Al tocar o pasar el puntero el libro se levanta un poco (sin movimiento si hay "Reducir movimiento").
struct LevantarLibro: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Cuerpo(configuracion: configuration)
    }

    private struct Cuerpo: View {
        let configuracion: ButtonStyleConfiguration
        @Environment(\.accessibilityReduceMotion) private var reducir
        @State private var encima = false

        var body: some View {
            let arriba = (configuracion.isPressed || encima) && !reducir
            configuracion.label
                .onChange(of: configuracion.isPressed) { _, presionado in
                    if presionado { Sonidos.tocar(.pop) }
                }
                .offset(y: arriba ? -8 : 0)
                .scaleEffect(arriba ? 1.03 : 1)
                .animation(reducir ? nil : .spring(response: 0.3, dampingFraction: 0.65), value: arriba)
                .onHover { encima = $0 }
        }
    }
}

/// Chip de filtro (tema o edad), de al menos 44 pt de alto.
struct ChipFiltro: View {
    let titulo: String
    let activo: Bool
    var sobreCielo = false
    let accion: () -> Void

    var body: some View {
        Button(action: accion) {
            Text(verbatim: titulo)
                .font(.nunito(16, .extra, relativoA: .callout))
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(colorTexto)
                .padding(.horizontal, 18)
                .frame(minHeight: 44)
                .background(Capsule().fill(colorFondo))
        }
        .buttonStyle(PulsarEscala())
        .accessibilityAddTraits(activo ? .isSelected : [])
    }

    private var colorFondo: Color {
        if sobreCielo { return activo ? Paleta.sun : Paleta.night2 }
        return activo ? Paleta.violet : Paleta.violetSoft
    }

    private var colorTexto: Color {
        if sobreCielo { return activo ? Paleta.sunInk : Paleta.moonText }
        return activo ? Color.white : Paleta.violetInk
    }
}

/// Aviso corto abajo (se oculta solo).
struct AvisoCorto: ViewModifier {
    @Binding var texto: String?

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let texto = texto {
                    Text(verbatim: texto)
                        .font(.nunito(16, .negrita, relativoA: .callout))
                        .foregroundStyle(Paleta.moonText)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(Paleta.night3))
                        .padding(.bottom, 24)
                        .padding(.horizontal, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .accessibilityAddTraits(.isStaticText)
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: texto)
            .task(id: texto) {
                guard texto != nil else { return }
                try? await Task.sleep(nanoseconds: 2_500_000_000)
                texto = nil
            }
    }
}

extension View {
    func avisoCorto(_ texto: Binding<String?>) -> some View {
        modifier(AvisoCorto(texto: texto))
    }

    /// Destino del lector: se abre con zoom desde la portada.
    func destinoLector(nombre: String, espacio: Namespace.ID) -> some View {
        navigationDestination(for: String.self) { ruta in
            // "noche:<id>" abre la Noche de cuentos desde ese cuento.
            let noche = ruta.hasPrefix(LectorDestino.prefijoNoche)
            let id = noche ? String(ruta.dropFirst(LectorDestino.prefijoNoche.count)) : ruta
            if let cuento = Biblioteca.cuento(id: id) {
                LectorDestino(cuento: cuento, nombre: nombre, espacio: espacio, noche: noche)
            }
        }
    }
}

import Lector

struct LectorDestino: View {
    let cuento: Cuento
    let nombre: String
    let espacio: Namespace.ID
    var noche = false

    static let prefijoNoche = "noche:"

    var body: some View {
        LectorView(cuento: cuento, nombre: nombre, paginaInicial: noche ? 0 : (AlmacenProgreso().pagina(de: cuento.id) ?? 0),
                   nocheInicial: noche)
            .navigationTransition(.zoom(sourceID: cuento.id, in: espacio))
            .toolbar(.hidden, for: .navigationBar)
            .toolbar(.hidden, for: .tabBar)
    }
}

/// Tablón de madera: canto iluminado arriba, veta y borde oscuro abajo, con sombra suave.
struct TablonMadera: View {
    var body: some View {
        VStack(spacing: 0) {
            Rectangle().fill(Paleta.woodEdge).frame(height: 6)
            ZStack {
                Rectangle().fill(Paleta.wood)
                Canvas { contexto, tam in
                    for i in 0..<7 {
                        let y = tam.height * (0.15 + 0.12 * Double(i))
                        var ruta = Path()
                        ruta.move(to: CGPoint(x: 0, y: y))
                        var x: CGFloat = 0
                        let paso: CGFloat = 90 + CGFloat(i % 3) * 30
                        while x < tam.width {
                            ruta.addQuadCurve(
                                to: CGPoint(x: x + paso, y: y),
                                control: CGPoint(x: x + paso / 2, y: y + (i % 2 == 0 ? 2.5 : -2.5))
                            )
                            x += paso
                        }
                        contexto.stroke(ruta, with: .color(.black.opacity(0.09)), lineWidth: 1)
                    }
                }
                VStack { Spacer(); Rectangle().fill(Color.black.opacity(0.18)).frame(height: 2) }
            }
            .frame(height: 18)
        }
        .shadow(color: .black.opacity(0.28), radius: 8, x: 0, y: 8)
        .accessibilityHidden(true)
    }
}
