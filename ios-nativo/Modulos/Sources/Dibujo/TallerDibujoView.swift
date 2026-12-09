import Diseno
import PencilKit
import SwiftUI

/// PKCanvasView dentro de SwiftUI (el modelo es dueño del lienzo), metido en un contenedor UIKit
/// que recorta (clipsToBounds + esquinas) y solo acepta toques dentro del papel visible.
struct LienzoPencil: UIViewRepresentable {
    let lienzo: PKCanvasView
    let activo: Bool
    /// Marco visible del papel en coordenadas de la ventana (con zoom, solo la parte que se ve).
    let marcoVisible: CGRect
    let escala: CGFloat

    func makeUIView(context: Context) -> ContenedorLienzo { ContenedorLienzo(lienzo: lienzo) }

    func updateUIView(_ vista: ContenedorLienzo, context: Context) {
        vista.lienzo.isUserInteractionEnabled = activo
        vista.marcoVisible = marcoVisible
        // Con zoom el contenedor se agranda: el radio en pantalla sigue siendo 22 pt.
        vista.layer.cornerRadius = 22 / max(escala, 1)
    }
}

/// Destino de navegación del taller: crea el modelo UNA sola vez (en `.task`) y no en el `init`,
/// que SwiftUI vuelve a ejecutar en cada redibujo del padre (cada uno lanzaría otro análisis de la lámina).
struct TallerDibujoView: View {
    let lamina: Lamina?
    let galeria: GaleriaDibujos
    @State private var modelo: ModeloDibujo?

    var body: some View {
        Group {
            if let modelo {
                ContenidoTaller(modelo: modelo, galeria: galeria)
            } else {
                Paleta.bg.ignoresSafeArea()
            }
        }
        .task { if modelo == nil { modelo = ModeloDibujo(lamina: lamina) } }
    }
}

/// Taller: papel libre o lámina para colorear. Lienzo grande, paleta de círculos y herramientas.
private struct ContenidoTaller: View {
    let modelo: ModeloDibujo
    private let galeria: GaleriaDibujos
    @State private var confirmarReinicio = false
    @State private var aviso: String?
    /// Vida: rebote del color elegido, saltito de la herramienta y onda del balde.
    @State private var rebotesColor: [String: Int] = [:]
    @State private var saltosHerramienta: [String: Int] = [:]
    @State private var onda = 0
    @State private var puntoOnda: CGPoint = .zero
    /// Zoom visual del lienzo (dos dedos). Nace en 1× con cada lámina y vuelve a 1× al guardar.
    @State private var zoom = ZoomLienzo()
    @Environment(\.accessibilityReduceMotion) private var reducir
    @Environment(\.horizontalSizeClass) private var claseAncho
    @Environment(\.verticalSizeClass) private var claseAlto

    /// iPhone en horizontal (alto compacto). El iPad nunca es compacto en alto: no cambia.
    private var apaisado: Bool { claseAlto == .compact }

    init(modelo: ModeloDibujo, galeria: GaleriaDibujos) {
        self.modelo = modelo
        self.galeria = galeria
    }

    private var herramientas: [Herramienta] {
        modelo.lamina == nil ? Herramienta.allCases.filter { $0 != .balde } : Herramienta.allCases
    }

    var body: some View {
        Group {
            if apaisado {
                // Horizontal: paleta en columna a un costado, lámina al centro y herramientas al otro.
                HStack(spacing: 10) {
                    paleta(.vertical)
                    lienzo
                    barraHerramientas(.vertical)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 6)
            } else {
                VStack(spacing: 12) {
                    lienzo
                    paleta(.horizontal)
                    barraHerramientas(.horizontal)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
            }
        }
        .background(Paleta.bg.ignoresSafeArea())
        // Pintando en horizontal la barra de pestañas estorba: se oculta (volver y acciones siguen arriba).
        .toolbar(apaisado ? .hidden : .automatic, for: .tabBar)
        .navigationTitle(modelo.lamina?.titulo ?? T("Papel libre", "Free paper"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { modelo.deshacer() } label: { Image(systemName: "arrow.uturn.backward") }
                    .disabled(!modelo.historial.puedeDeshacer)
                    .accessibilityLabel(T("Deshacer", "Undo"))
                Button { modelo.rehacer() } label: { Image(systemName: "arrow.uturn.forward") }
                    .disabled(!modelo.historial.puedeRehacer)
                    .accessibilityLabel(T("Rehacer", "Redo"))
                Button {
                    Sonidos.tocar(.click)
                    confirmarReinicio = true
                } label: { Image(systemName: "arrow.counterclockwise.circle") }
                    .accessibilityLabel(T("Empezar de nuevo", "Start over"))
                    .disabled(modelo.estaVacio)
                Button(action: guardar) {
                    Label(T("¡Listo!", "Done!"), systemImage: "checkmark.circle.fill")
                        .labelStyle(.titleAndIcon)
                }
                .accessibilityLabel(T("Guardar dibujo", "Save drawing"))
                .disabled(modelo.estaVacio)
            }
        }
        .confirmationDialog(T("¿Borrar todo y empezar de nuevo?", "Erase everything and start over?"),
                            isPresented: $confirmarReinicio, titleVisibility: .visible) {
            Button(T("Borrar todo", "Erase all"), role: .destructive) { modelo.reiniciar() }
            Button(T("Cancelar", "Cancel"), role: .cancel) {}
        }
        .overlay(alignment: .top) {
            if let aviso {
                Text(verbatim: aviso)
                    .font(.nunito(17, .negrita))
                    .foregroundStyle(Paleta.sunInk)
                    .padding(.horizontal, 20).padding(.vertical, 10)
                    .background(Capsule().fill(Paleta.sun))
                    .padding(.top, 8)
                    .transition(reducir ? .opacity : .move(edge: .top).combined(with: .opacity))
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
    }

    // MARK: Lienzo

    private var lienzo: some View {
        GeometryReader { geo in
            let disponible = geo.size
            let ancho = min(disponible.width, disponible.height * modelo.proporcion)
            let tam = CGSize(width: ancho, height: ancho / modelo.proporcion)
            ZStack {
                Color.white
                if let capa = modelo.capa {
                    Image(uiImage: capa).resizable().interpolation(.none)
                }
                LienzoPencil(lienzo: modelo.lienzo, activo: !modelo.esBalde,
                             marcoVisible: CGRect(x: geo.frame(in: .global).minX + (disponible.width - tam.width) / 2,
                                                  y: geo.frame(in: .global).minY + (disponible.height - tam.height) / 2,
                                                  width: tam.width, height: tam.height),
                             escala: zoom.escala)
                if let lineas = modelo.lineas {
                    Image(uiImage: lineas).resizable()
                        .blendMode(.multiply)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                if modelo.esBalde {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture(coordinateSpace: .local) { punto in
                            puntoOnda = punto
                            onda += 1
                            modelo.rellenar(en: punto)
                        }
                    OndaColor(disparo: onda, centro: puntoOnda, color: Color(uiColor: modelo.color.ui))
                }
            }
            .frame(width: tam.width, height: tam.height)
            // Zoom: transformación visual del contenedor completo; el tamaño lógico (tam) no cambia.
            // UIKit y SwiftUI convierten los toques al espacio sin zoom: trazo, balde y onda caen en su punto.
            .scaleEffect(zoom.escala, anchor: .center)
            .offset(zoom.desplazamiento)
            .frame(width: tam.width, height: tam.height)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .contentShape(Rectangle())
            .gesture(GestoPellizco(
                alEmpezar: { modelo.empezarGestoDosDedos() },
                alTerminar: { modelo.terminarGestoDosDedos() },
                alCambiar: { factor, foco in zoom.pellizcar(factor: factor, foco: foco, tamano: tam) }))
            .gesture(GestoDosDedos(
                alEmpezar: { modelo.empezarGestoDosDedos() },
                alTerminar: { modelo.terminarGestoDosDedos() },
                alMover: { zoom.desplazar($0, tamano: tam) }))
            .gesture(GestoDobleToqueDosDedos { volverA1x() })
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Paleta.line, lineWidth: 1))
            .overlay(alignment: .topTrailing) {
                if zoom.acercado {
                    Button(action: volverA1x) {
                        Text(verbatim: "1×")
                            .font(.nunito(17, .negrita))
                            .foregroundStyle(.white)
                            .frame(minWidth: 52, minHeight: 44)
                            .background(Capsule().fill(Paleta.violet))
                    }
                    .buttonStyle(PulsarEscala())
                    .padding(10)
                    .accessibilityLabel(T("Ver la lámina completa", "Show the whole picture"))
                    .transition(.opacity)
                }
            }
            .shadow(color: Paleta.ink.opacity(0.12), radius: 10, x: 0, y: 6)
            .frame(width: disponible.width, height: disponible.height)
            .onAppear { modelo.cambioTamano(tam) }
            .onChange(of: tam) { _, nuevo in
                // Rotar o cambiar el espacio: los trazos se reescalan en el modelo y el zoom vuelve a 1× sin animar.
                modelo.cambioTamano(nuevo)
                zoom.reiniciar()
            }
            .accessibilityElement()
            .accessibilityLabel(modelo.lamina.map { T("Lámina: ", "Picture: ") + $0.titulo } ?? T("Papel para dibujar", "Drawing paper"))
        }
    }

    // MARK: Paleta

    private func pila(_ eje: Axis, espacio: CGFloat) -> AnyLayout {
        eje == .horizontal ? AnyLayout(HStackLayout(spacing: espacio)) : AnyLayout(VStackLayout(spacing: espacio))
    }

    private func paleta(_ eje: Axis) -> some View {
        ScrollView(eje == .horizontal ? .horizontal : .vertical, showsIndicators: false) {
            pila(eje, espacio: 10).callAsFunction {
                ForEach(ColorDibujo.paleta) { c in
                    let activo = modelo.color == c
                    Button {
                        rebotesColor["\(c.hex)", default: 0] += 1
                        modelo.elegir(c)
                    } label: {
                        Circle()
                            .fill(Color(uiColor: c.ui))
                            .overlay(Circle().stroke(Paleta.line, lineWidth: c.hex == 0xFFFFFF ? 2 : 0))
                            .frame(width: 48, height: 48)
                            .padding(4)
                            .overlay(Circle().stroke(activo ? Paleta.violetInk : .clear, lineWidth: 3))
                            .scaleEffect(activo && !reducir ? 1.08 : 1)
                            .animation(reducir ? nil : .easeOut(duration: 0.18), value: activo)
                            .rebotar(disparo: rebotesColor["\(c.hex)", default: 0])
                    }
                    .buttonStyle(PulsarEscala())
                    .accessibilityLabel(c.nombre)
                    .accessibilityAddTraits(activo ? .isSelected : [])
                }
            }
            .padding(.horizontal, eje == .horizontal ? 4 : 2)
            .padding(.vertical, eje == .horizontal ? 2 : 4)
        }
        .frame(maxWidth: eje == .horizontal ? 900 : nil)
        .fixedSize(horizontal: eje == .vertical, vertical: false)
    }

    // MARK: Herramientas

    private func barraHerramientas(_ eje: Axis) -> some View {
        Group {
            if eje == .horizontal {
                ScrollView(.horizontal, showsIndicators: false) {
                    filaHerramientas(eje).padding(.vertical, 6).padding(.horizontal, 2)
                }
                .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 900)
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    filaHerramientas(eje).padding(.horizontal, 6).padding(.vertical, 2)
                }
                .scrollBounceBehavior(.basedOnSize, axes: .vertical)
                .fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    private func filaHerramientas(_ eje: Axis) -> some View {
        // En horizontal, dos columnas: las 6 herramientas caben sin scroll junto a la lámina.
        let capa = eje == .horizontal
            ? AnyLayout(HStackLayout(spacing: claseAncho == .regular ? 14 : 6))
            : AnyLayout(GridLayout(horizontalSpacing: 8, verticalSpacing: 8))
        return capa.callAsFunction {
            if eje == .horizontal { botonesHerramientas } else {
                ForEach(Array(stride(from: 0, to: herramientas.count, by: 2)), id: \.self) { i in
                    GridRow {
                        ForEach(herramientas[i ..< min(i + 2, herramientas.count)]) { boton($0) }
                    }
                }
            }
        }
        .padding(.horizontal, eje == .horizontal ? 10 : 8)
        .padding(.vertical, eje == .horizontal ? 8 : 10)
        .background(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(Paleta.surface))
        .shadow(color: Paleta.ink.opacity(0.10), radius: 8, x: 0, y: 4)
    }

    private var botonesHerramientas: some View {
        ForEach(herramientas) { boton($0) }
    }

    @ViewBuilder
    private func boton(_ h: Herramienta) -> some View {
        let activa = modelo.herramienta == h
        Button {
            saltosHerramienta[h.id, default: 0] += 1
            modelo.elegir(h)
        } label: {
            Image(systemName: h.icono)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(activa ? .white : Paleta.violetInk)
                .frame(width: 48, height: 48)
                .background(Circle().fill(activa ? Paleta.violet : Paleta.violetSoft))
                .saltito(disparo: saltosHerramienta[h.id, default: 0])
        }
        .buttonStyle(PulsarEscala())
        .accessibilityLabel(h.nombre)
        .accessibilityAddTraits(activa ? .isSelected : [])
    }

    // MARK: Guardar

    /// Vuelve a ver la lámina completa (sin animación con "Reducir movimiento").
    private func volverA1x() {
        withAnimation(reducir ? nil : .spring(response: 0.3, dampingFraction: 0.85)) { zoom.reiniciar() }
    }

    private func guardar() {
        volverA1x()
        let ok = modelo.guardar(en: galeria)
        Sonidos.tocar(ok ? .magia : .click)
        mostrar(ok ? T("¡Guardado en Mis dibujos!", "Saved to My drawings!") : T("No se pudo guardar", "Couldn't save"))
    }

    private func mostrar(_ texto: String) {
        withAnimation(reducir ? nil : .easeOut(duration: 0.25)) { aviso = texto }
        UIAccessibility.post(notification: .announcement, argument: texto)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            withAnimation(reducir ? nil : .easeIn(duration: 0.25)) { aviso = nil }
        }
    }
}
