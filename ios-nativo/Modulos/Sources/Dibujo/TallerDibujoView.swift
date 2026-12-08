import Diseno
import PencilKit
import SwiftUI

/// PKCanvasView dentro de SwiftUI (el modelo es dueño del lienzo).
struct LienzoPencil: UIViewRepresentable {
    let lienzo: PKCanvasView
    let activo: Bool

    func makeUIView(context: Context) -> PKCanvasView { lienzo }

    func updateUIView(_ vista: PKCanvasView, context: Context) {
        vista.isUserInteractionEnabled = activo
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
    @Environment(\.accessibilityReduceMotion) private var reducir
    @Environment(\.horizontalSizeClass) private var claseAncho

    init(modelo: ModeloDibujo, galeria: GaleriaDibujos) {
        self.modelo = modelo
        self.galeria = galeria
    }

    private var herramientas: [Herramienta] {
        modelo.lamina == nil ? Herramienta.allCases.filter { $0 != .balde } : Herramienta.allCases
    }

    var body: some View {
        VStack(spacing: 12) {
            lienzo
            paleta
            barraHerramientas
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
        .background(Paleta.bg.ignoresSafeArea())
        .navigationTitle(modelo.lamina?.titulo ?? T("Papel libre", "Free paper"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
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
                LienzoPencil(lienzo: modelo.lienzo, activo: !modelo.esBalde)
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
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Paleta.line, lineWidth: 1))
            .shadow(color: Paleta.ink.opacity(0.12), radius: 10, x: 0, y: 6)
            .frame(width: disponible.width, height: disponible.height)
            .onAppear { modelo.cambioTamano(tam) }
            .onChange(of: tam) { _, nuevo in modelo.cambioTamano(nuevo) }
            .accessibilityElement()
            .accessibilityLabel(modelo.lamina.map { T("Lámina: ", "Picture: ") + $0.titulo } ?? T("Papel para dibujar", "Drawing paper"))
        }
    }

    // MARK: Paleta

    private var paleta: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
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
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
        }
        .frame(maxWidth: 900)
    }

    // MARK: Herramientas

    private var barraHerramientas: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            filaHerramientas.padding(.vertical, 6).padding(.horizontal, 2)
        }
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: 900)
    }

    private var filaHerramientas: some View {
        HStack(spacing: claseAncho == .regular ? 14 : 6) {
            ForEach(herramientas) { h in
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
            Divider().frame(height: 32)
            Button { modelo.deshacer() } label: { iconoAccion("arrow.uturn.backward") }
                .buttonStyle(PulsarEscala())
                .disabled(!modelo.historial.puedeDeshacer)
                .accessibilityLabel(T("Deshacer", "Undo"))
            Button { modelo.rehacer() } label: { iconoAccion("arrow.uturn.forward") }
                .buttonStyle(PulsarEscala())
                .disabled(!modelo.historial.puedeRehacer)
                .accessibilityLabel(T("Rehacer", "Redo"))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Capsule().fill(Paleta.surface))
        .shadow(color: Paleta.ink.opacity(0.10), radius: 8, x: 0, y: 4)
    }

    private func iconoAccion(_ nombre: String) -> some View {
        Image(systemName: nombre)
            .font(.system(size: 20, weight: .bold))
            .foregroundStyle(Paleta.ink)
            .frame(width: 44, height: 44)
    }

    // MARK: Guardar

    private func guardar() {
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
