import PencilKit
import SwiftUI
import UIKit

/// Zoom visual del lienzo (1×–4×). Solo transforma lo que se ve (papel, relleno, trazos y líneas):
/// el tamaño lógico del lienzo no cambia, así no se reescalan trazos ni se toca `cambioTamano`.
/// `desplazamiento` se mide en puntos de pantalla desde el centro, ya escalado.
public struct ZoomLienzo: Equatable, Sendable {
    public static let minimo: CGFloat = 1
    public static let maximo: CGFloat = 4

    public private(set) var escala: CGFloat = 1
    public private(set) var desplazamiento: CGSize = .zero

    public init() {}

    public var acercado: Bool { escala > 1.01 }

    /// Pellizco: lleva la escala a `escala × factor` manteniendo fijo el punto `foco`
    /// (en coordenadas del marco del lienzo, origen arriba a la izquierda).
    public mutating func pellizcar(factor: CGFloat, foco: CGPoint, tamano: CGSize) {
        let nueva = min(Self.maximo, max(Self.minimo, escala * factor))
        let k = nueva / escala
        // Foco relativo al centro: el punto bajo los dedos se queda bajo los dedos.
        let f = CGSize(width: foco.x - tamano.width / 2, height: foco.y - tamano.height / 2)
        desplazamiento = CGSize(width: f.width - (f.width - desplazamiento.width) * k,
                                height: f.height - (f.height - desplazamiento.height) * k)
        escala = nueva
        limitar(tamano)
    }

    /// Arrastre con dos dedos (en puntos de pantalla).
    public mutating func desplazar(_ delta: CGSize, tamano: CGSize) {
        desplazamiento.width += delta.width
        desplazamiento.height += delta.height
        limitar(tamano)
    }

    public mutating func reiniciar() {
        escala = 1
        desplazamiento = .zero
    }

    /// El papel siempre cubre el marco: no se puede arrastrar más allá de sus bordes.
    mutating func limitar(_ tamano: CGSize) {
        let mx = (escala - 1) * tamano.width / 2
        let my = (escala - 1) * tamano.height / 2
        desplazamiento.width = min(mx, max(-mx, desplazamiento.width))
        desplazamiento.height = min(my, max(-my, desplazamiento.height))
    }

    /// Punto del lienzo (sin zoom) que queda bajo un punto del marco (con zoom). Inverso de lo que se ve.
    public func puntoLienzo(desde marco: CGPoint, tamano: CGSize) -> CGPoint {
        CGPoint(x: (marco.x - tamano.width / 2 - desplazamiento.width) / escala + tamano.width / 2,
                y: (marco.y - tamano.height / 2 - desplazamiento.height) / escala + tamano.height / 2)
    }
}

// MARK: Gestos de dos dedos (UIKit, para no competir con el dedo que pinta)

/// Pellizco: entrega el factor incremental y el foco en coordenadas de la vista SwiftUI.
struct GestoPellizco: UIGestureRecognizerRepresentable {
    var alEmpezar: () -> Void
    var alTerminar: () -> Void
    var alCambiar: (_ factor: CGFloat, _ foco: CGPoint) -> Void

    func makeUIGestureRecognizer(context: Context) -> UIPinchGestureRecognizer {
        let g = UIPinchGestureRecognizer()
        g.delegate = context.coordinator
        return g
    }

    func handleUIGestureRecognizerAction(_ g: UIPinchGestureRecognizer, context: Context) {
        switch g.state {
        case .began:
            alEmpezar()
            g.scale = 1
        case .changed:
            guard g.numberOfTouches >= 2 else { return }
            alCambiar(g.scale, context.converter.localLocation)
            g.scale = 1
        case .ended, .cancelled: alTerminar()
        default: break
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Simultaneo { Simultaneo() }
}

/// Arrastre con exactamente dos dedos: entrega el desplazamiento incremental.
struct GestoDosDedos: UIGestureRecognizerRepresentable {
    var alEmpezar: () -> Void
    var alTerminar: () -> Void
    var alMover: (_ delta: CGSize) -> Void

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let g = UIPanGestureRecognizer()
        g.minimumNumberOfTouches = 2
        g.maximumNumberOfTouches = 2
        g.allowedScrollTypesMask = []
        g.delegate = context.coordinator
        return g
    }

    func handleUIGestureRecognizerAction(_ g: UIPanGestureRecognizer, context: Context) {
        switch g.state {
        case .began:
            alEmpezar()
            g.setTranslation(.zero, in: g.view)
        case .changed:
            let t = g.translation(in: g.view)
            alMover(CGSize(width: t.x, height: t.y))
            g.setTranslation(.zero, in: g.view)
        case .ended, .cancelled: alTerminar()
        default: break
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Simultaneo { Simultaneo() }
}

/// Doble toque con dos dedos: vuelve a 1×.
struct GestoDobleToqueDosDedos: UIGestureRecognizerRepresentable {
    var accion: () -> Void

    func makeUIGestureRecognizer(context: Context) -> UITapGestureRecognizer {
        let g = UITapGestureRecognizer()
        g.numberOfTouchesRequired = 2
        g.numberOfTapsRequired = 2
        g.delegate = context.coordinator
        return g
    }

    func handleUIGestureRecognizerAction(_ g: UITapGestureRecognizer, context: Context) {
        if g.state == .ended { accion() }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Simultaneo { Simultaneo() }
}

/// Pellizco y arrastre a la vez (como en Fotos).
final class Simultaneo: NSObject, UIGestureRecognizerDelegate {
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otro: UIGestureRecognizer) -> Bool {
        (g is UIPinchGestureRecognizer || g is UIPanGestureRecognizer)
            && (otro is UIPinchGestureRecognizer || otro is UIPanGestureRecognizer)
    }
}

// MARK: Contenedor UIKit del lienzo

/// Recorte de verdad para la capa de PencilKit (el `clipShape` de SwiftUI no siempre alcanza a la vista
/// UIKit ni a su trazo en vivo) y filtro de toques: fuera del papel visible no se pinta.
final class ContenedorLienzo: UIView {
    let lienzo: PKCanvasView
    /// Papel visible en coordenadas de la ventana; `.null` = sin filtro extra.
    var marcoVisible: CGRect = .null

    init(lienzo: PKCanvasView) {
        self.lienzo = lienzo
        super.init(frame: .zero)
        clipsToBounds = true
        layer.cornerRadius = 22
        layer.cornerCurve = .continuous
        lienzo.frame = bounds
        lienzo.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(lienzo)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override func point(inside punto: CGPoint, with evento: UIEvent?) -> Bool {
        guard super.point(inside: punto, with: evento) else { return false }
        guard !marcoVisible.isNull else { return true }
        // `convert` incluye la transformación del zoom: se compara con lo que realmente se ve.
        // Se convierte a la raíz de la jerarquía (en la app, la ventana).
        var raiz: UIView = self
        while let padre = raiz.superview { raiz = padre }
        return marcoVisible.contains(convert(punto, to: raiz))
    }
}
