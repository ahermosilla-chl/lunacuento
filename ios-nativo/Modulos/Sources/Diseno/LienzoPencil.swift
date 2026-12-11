import PencilKit
import SwiftUI

/// PKCanvasView dentro de SwiftUI (el modelo es dueño del lienzo), metido en un contenedor UIKit
/// que recorta (clipsToBounds + esquinas) y solo acepta toques dentro del papel visible.
public struct LienzoPencil: UIViewRepresentable {
    public let lienzo: PKCanvasView
    public let activo: Bool
    /// Marco visible del papel en coordenadas de la ventana (con zoom, solo la parte que se ve).
    public let marcoVisible: CGRect
    public let escala: CGFloat

    public init(lienzo: PKCanvasView, activo: Bool = true, marcoVisible: CGRect = .null, escala: CGFloat = 1) {
        self.lienzo = lienzo
        self.activo = activo
        self.marcoVisible = marcoVisible
        self.escala = escala
    }

    public func makeUIView(context: Context) -> ContenedorLienzo { ContenedorLienzo(lienzo: lienzo) }

    public func updateUIView(_ vista: ContenedorLienzo, context: Context) {
        vista.lienzo.isUserInteractionEnabled = activo
        vista.marcoVisible = marcoVisible
        // Con zoom el contenedor se agranda: el radio en pantalla sigue siendo 22 pt.
        vista.layer.cornerRadius = 22 / max(escala, 1)
    }
}

/// Recorte de verdad para la capa de PencilKit (el `clipShape` de SwiftUI no siempre alcanza a la vista
/// UIKit ni a su trazo en vivo) y filtro de toques: fuera del papel visible no se pinta.
public final class ContenedorLienzo: UIView {
    public let lienzo: PKCanvasView
    /// Papel visible en coordenadas de la ventana; `.null` = sin filtro extra.
    public var marcoVisible: CGRect = .null

    public init(lienzo: PKCanvasView) {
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

    public override func point(inside punto: CGPoint, with evento: UIEvent?) -> Bool {
        guard super.point(inside: punto, with: evento) else { return false }
        guard !marcoVisible.isNull else { return true }
        // `convert` incluye la transformación del zoom: se compara con lo que realmente se ve.
        // Se convierte a la raíz de la jerarquía (en la app, la ventana).
        var raiz: UIView = self
        while let padre = raiz.superview { raiz = padre }
        return marcoVisible.contains(convert(punto, to: raiz))
    }
}
