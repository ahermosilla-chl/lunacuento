import Diseno
import PencilKit
import SwiftUI
import UIKit

/// Herramientas del taller. El balde solo existe al colorear una lámina.
public enum Herramienta: String, CaseIterable, Identifiable, Sendable {
    case crayon, marcador, lapiz, acuarela, goma, balde

    public var id: String { rawValue }

    var icono: String {
        switch self {
        case .crayon: return "scribble.variable"
        case .marcador: return "highlighter"
        case .lapiz: return "pencil"
        case .acuarela: return "paintbrush.pointed.fill"
        case .goma: return "eraser.fill"
        case .balde: return "drop.fill"
        }
    }

    var nombre: String {
        switch self {
        case .crayon: return T("Crayón", "Crayon")
        case .marcador: return T("Marcador", "Marker")
        case .lapiz: return T("Lápiz", "Pencil")
        case .acuarela: return T("Acuarela", "Watercolor")
        case .goma: return T("Goma", "Eraser")
        case .balde: return T("Balde de pintura", "Paint bucket")
        }
    }

    func herramientaPK(_ color: UIColor) -> PKTool? {
        switch self {
        case .crayon: return PKInkingTool(.crayon, color: color, width: 22)
        case .marcador: return PKInkingTool(.marker, color: color, width: 26)
        case .lapiz: return PKInkingTool(.pencil, color: color, width: 6)
        case .acuarela: return PKInkingTool(.watercolor, color: color, width: 34)
        case .goma: return PKEraserTool(.bitmap, width: 34)
        case .balde: return nil
        }
    }
}

/// Lo que se puede deshacer: trazos de PencilKit y rellenos del balde, en un solo historial.
public struct EstadoDibujo: Equatable {
    public var trazos = PKDrawing()
    public var rellenos: [Int32: UInt32] = [:]
}

/// Estado del taller: lienzo PencilKit, regiones de la lámina, historial y guardado.
@MainActor @Observable
final class ModeloDibujo: NSObject, PKCanvasViewDelegate {
    let lamina: Lamina?
    let lienzo = PKCanvasView()
    let lineas: UIImage?
    /// Tamaño en píxeles del PNG final.
    let tamanoFinal: CGSize

    private(set) var herramienta: Herramienta = .crayon
    private(set) var color: ColorDibujo = ColorDibujo.paleta[0]
    private(set) var historial = Historial(EstadoDibujo())
    private(set) var capa: UIImage?
    private(set) var regiones: RegionesRaster?
    /// Tamaño en puntos del lienzo en pantalla (para escalar trazos y toques).
    @ObservationIgnored private var tamanoVista: CGSize = .zero

    init(lamina: Lamina?) {
        self.lamina = lamina
        let imagen = lamina.flatMap(CatalogoLaminas.imagen)
        lineas = imagen
        if let imagen, let cg = imagen.cgImage {
            tamanoFinal = CGSize(width: cg.width, height: cg.height)
        } else {
            tamanoFinal = CGSize(width: 1600, height: 1200)
        }
        super.init()
        lienzo.drawingPolicy = .anyInput // dedo y Apple Pencil; PencilKit rechaza la palma con el Pencil
        lienzo.backgroundColor = .clear
        lienzo.isOpaque = false
        lienzo.overrideUserInterfaceStyle = .light // el papel es claro también de noche: colores fieles
        lienzo.isScrollEnabled = false
        lienzo.delegate = self
        // Sonido de lápiz: observa los toques sin quitárselos a PencilKit.
        let seguidor = SeguidorTrazo()
        seguidor.alEmpezar = { [weak self] in
            guard let self, self.herramienta.suenaComoLapiz else { return }
            SonidoLapiz.compartido.empezar()
        }
        seguidor.alMover = { SonidoLapiz.compartido.mover(velocidad: $0) }
        seguidor.alTerminar = { SonidoLapiz.compartido.terminar() }
        lienzo.addGestureRecognizer(seguidor)
        SonidoLapiz.compartido.precargar()
        aplicarHerramienta()
        if let imagen { analizar(imagen) }
    }

    var proporcion: CGFloat { tamanoFinal.width / tamanoFinal.height }
    var esBalde: Bool { herramienta == .balde }

    func elegir(_ h: Herramienta) {
        herramienta = h
        aplicarHerramienta()
    }

    /// Elegir un color con la goma activa vuelve al crayón.
    func elegir(_ c: ColorDibujo) {
        color = c
        if herramienta == .goma { herramienta = .crayon }
        aplicarHerramienta()
    }

    private func aplicarHerramienta() {
        if let pk = herramienta.herramientaPK(color.ui) { lienzo.tool = pk }
    }

    private var analisisIniciado = false

    private func analizar(_ imagen: UIImage) {
        guard !analisisIniciado else { return }
        analisisIniciado = true
        guard let g = CatalogoLaminas.gris(imagen) else { return }
        Task.detached(priority: .userInitiated) {
            let r = RegionesRaster.analizar(gris: g.datos, ancho: g.ancho, alto: g.alto)
            await MainActor.run { self.regiones = r; self.actualizarCapa() }
        }
    }

    // MARK: PencilKit

    nonisolated func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
        MainActor.assumeIsolated {
            guard canvasView.drawing != historial.actual.trazos else { return }
            // Durante un gesto de dos dedos el trazo cortado no cuenta: se borra y no entra al historial.
            if ignorandoTrazos { canvasView.drawing = historial.actual.trazos; return }
            var nuevo = historial.actual
            nuevo.trazos = canvasView.drawing
            historial.registrar(nuevo)
            // El sonido del trazo ya lo da SonidoLapiz mientras se dibuja (antes: .brush al terminar).
        }
    }

    // MARK: Acciones

    func cambioTamano(_ nuevo: CGSize) {
        guard nuevo.width > 0, nuevo.height > 0 else { return }
        defer { tamanoVista = nuevo }
        guard tamanoVista.width > 0, abs(tamanoVista.width - nuevo.width) > 0.5 else { return }
        let k = nuevo.width / tamanoVista.width
        let t = CGAffineTransform(scaleX: k, y: k)
        historial.transformar { e in var e = e; e.trazos = e.trazos.transformed(using: t); return e }
        lienzo.drawing = historial.actual.trazos
    }

    /// Gestos de dos dedos en curso (pellizco y arrastre pueden ir juntos).
    @ObservationIgnored private(set) var gestosDosDedos = 0
    /// PencilKit puede entregar el trazo cortado un instante después de soltar: se ignora hasta esta hora.
    @ObservationIgnored private var ignorarTrazosHasta: Date = .distantPast
    var ignorandoTrazos: Bool { gestosDosDedos > 0 || Date() < ignorarTrazosHasta }

    /// Empieza un gesto de dos dedos: corta el trazo del primer dedo y, mientras dure, nada de lo que
    /// PencilKit entregue entra al lienzo ni al historial.
    func empezarGestoDosDedos() {
        gestosDosDedos += 1
        cancelarTrazoEnCurso()
        descartarTrazosNoRegistrados()
    }

    /// Termina un gesto de dos dedos: deja el lienzo exactamente como el historial (sin trazos fantasma).
    func terminarGestoDosDedos() {
        gestosDosDedos = max(0, gestosDosDedos - 1)
        if gestosDosDedos == 0 { ignorarTrazosHasta = Date().addingTimeInterval(0.25) }
        descartarTrazosNoRegistrados()
    }

    private func descartarTrazosNoRegistrados() {
        if lienzo.drawing != historial.actual.trazos { lienzo.drawing = historial.actual.trazos }
    }

    /// Corta el trazo en curso de PencilKit (apagar y prender su reconocedor lo cancela).
    func cancelarTrazoEnCurso() {
        let g = lienzo.drawingGestureRecognizer
        guard g.state == .began || g.state == .changed else { return }
        g.isEnabled = false
        g.isEnabled = true
    }

    /// Balde: pinta la zona bajo el punto (en puntos del lienzo).
    func rellenar(en punto: CGPoint) {
        guard let r = regiones, tamanoVista.width > 0 else { return }
        let x = Double(punto.x / tamanoVista.width) * Double(r.ancho)
        let y = Double(punto.y / tamanoVista.height) * Double(r.alto)
        guard let nuevos = r.rellenar(x: x, y: y, color: color.hex, en: historial.actual.rellenos) else { return }
        var nuevo = historial.actual
        nuevo.rellenos = nuevos
        historial.registrar(nuevo)
        actualizarCapa()
        Sonidos.tocar(.paint)
    }

    func deshacer() {
        let antes = historial.actual
        guard historial.deshacer() else { return }
        aplicar(desde: antes)
    }

    func rehacer() {
        let antes = historial.actual
        guard historial.rehacer() else { return }
        aplicar(desde: antes)
    }

    func reiniciar() {
        guard historial.actual != EstadoDibujo() else { return }
        let antes = historial.actual
        historial.registrar(EstadoDibujo())
        aplicar(desde: antes)
    }

    private func aplicar(desde antes: EstadoDibujo) {
        if lienzo.drawing != historial.actual.trazos { lienzo.drawing = historial.actual.trazos }
        if antes.rellenos != historial.actual.rellenos { actualizarCapa() }
    }

    private func actualizarCapa() {
        guard let r = regiones else { capa = nil; return }
        let datos = r.capaColor(historial.actual.rellenos)
        guard let proveedor = CGDataProvider(data: Data(datos) as CFData),
              let cg = CGImage(width: r.ancho, height: r.alto, bitsPerComponent: 8, bitsPerPixel: 32,
                               bytesPerRow: r.ancho * 4, space: CGColorSpaceCreateDeviceRGB(),
                               bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                               provider: proveedor, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
        else { return }
        capa = UIImage(cgImage: cg)
    }

    // MARK: Guardar

    /// Sin trazos ni rellenos. No se compara con `PKDrawing()`: dos dibujos vacíos no son `==` entre sí.
    var estaVacio: Bool { historial.actual.trazos.strokes.isEmpty && historial.actual.rellenos.isEmpty }

    /// PNG final: papel blanco, rellenos, trazos y la línea de la lámina encima (multiplicar).
    func renderizar() -> UIImage {
        let rect = CGRect(origin: .zero, size: tamanoFinal)
        let formato = UIGraphicsImageRendererFormat()
        formato.scale = 1
        formato.opaque = true
        let vista = tamanoVista.width > 0 ? tamanoVista : tamanoFinal
        // El PNG guardado debe verse igual de noche que de día: los trazos se renderizan siempre con el tema claro.
        var trazos = UIImage()
        UITraitCollection(userInterfaceStyle: .light).performAsCurrent {
            trazos = lienzo.drawing.image(from: CGRect(origin: .zero, size: vista), scale: tamanoFinal.width / vista.width)
        }
        return UIGraphicsImageRenderer(size: tamanoFinal, format: formato).image { ctx in
            UIColor.white.setFill()
            ctx.fill(rect)
            capa?.draw(in: rect)
            trazos.draw(in: rect)
            lineas?.draw(in: rect, blendMode: .multiply, alpha: 1)
        }
    }

    func guardar(en galeria: GaleriaDibujos) -> Bool {
        let imagen = renderizar()
        let ancho: CGFloat = 480
        let alto = ancho / proporcion
        let formato = UIGraphicsImageRendererFormat()
        formato.scale = 1
        let mini = UIGraphicsImageRenderer(size: CGSize(width: ancho, height: alto), format: formato).image { _ in
            imagen.draw(in: CGRect(x: 0, y: 0, width: ancho, height: alto))
        }
        guard let png = imagen.pngData(), let pngMini = mini.pngData() else { return false }
        return (try? galeria.guardar(png: png, miniatura: pngMini)) != nil
    }
}

extension Herramienta {
    /// Pincel con sonido de lápiz (la goma y el balde no suenan mientras se arrastra).
    var suenaComoLapiz: Bool { self != .goma && self != .balde }
}

/// Reconocedor que solo observa: sigue un dedo o el Pencil sobre el lienzo y avisa inicio,
/// velocidad y fin. Nunca se reconoce, así PencilKit dibuja igual.
final class SeguidorTrazo: UIGestureRecognizer, UIGestureRecognizerDelegate {
    var alEmpezar: (() -> Void)?
    var alMover: ((Double) -> Void)?
    var alTerminar: (() -> Void)?
    private weak var toque: UITouch?
    private var ultimo: (punto: CGPoint, tiempo: TimeInterval)?

    init() {
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
        delegate = self
    }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otro: UIGestureRecognizer) -> Bool { true }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        guard toque == nil, let t = touches.first else { return }
        toque = t
        ultimo = (t.location(in: view), t.timestamp)
        alEmpezar?()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let t = toque, touches.contains(t), let previo = ultimo else { return }
        let punto = t.location(in: view)
        let dt = t.timestamp - previo.tiempo
        guard dt > 0 else { return }
        let velocidad = hypot(punto.x - previo.punto.x, punto.y - previo.punto.y) / dt
        ultimo = (punto, t.timestamp)
        alMover?(Double(velocidad))
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) { fin(touches) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { fin(touches) }

    private func fin(_ touches: Set<UITouch>) {
        guard let t = toque, touches.contains(t) else { return }
        toque = nil
        ultimo = nil
        alTerminar?()
        state = .failed
    }

    override func reset() {
        if toque != nil { alTerminar?() }
        toque = nil
        ultimo = nil
    }
}
