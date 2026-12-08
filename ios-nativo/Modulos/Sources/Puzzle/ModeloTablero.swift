import SwiftUI
import Contenido

/// Estado vivo del tablero: une la lógica pura con gestos, háptica, sonido y progreso guardado.
@MainActor
final class ModeloTablero: ObservableObject {
    let imagen: ImagenPuzzle
    let dificultad: Dificultad
    let uiImagen: UIImage?

    @Published private(set) var estado: EstadoPuzzle
    @Published private(set) var arrastrando: Int?
    @Published private(set) var celebrando = false
    @Published private(set) var bordesPrimero = false

    private(set) var geometria: GeometriaPuzzle
    private var origen: [Int: CGPoint] = [:]
    private let almacen: AlmacenPuzzle
    private let efectos = EfectosPuzzle()

    init(imagen: ImagenPuzzle, dificultad: Dificultad, almacen: AlmacenPuzzle = AlmacenPuzzle(), colocadasDemo: Int = 0) {
        self.imagen = imagen
        self.dificultad = dificultad
        self.almacen = almacen
        uiImagen = Ilustraciones.imagen(imagen.recurso)
        var inicial = almacen.cargar(imagen: imagen.id, dificultad: dificultad)
            ?? EstadoPuzzle(dificultad: dificultad, semilla: EstadoPuzzle.semilla(imagen: imagen.id, dificultad: dificultad))
        #if DEBUG
        if colocadasDemo > 0 { for i in 0 ..< min(colocadasDemo, inicial.total) { inicial.encajar(i) } }
        #endif
        estado = inicial
        geometria = GeometriaPuzzle(dificultad: dificultad, semilla: inicial.semilla)
    }

    var avance: Double { Double(estado.colocadas) / Double(max(estado.total, 1)) }

    func arrastrar(_ i: Int, traslacion: CGSize, lado: CGFloat) {
        guard !estado.encajadas[i] else { return }
        if origen[i] == nil {
            origen[i] = estado.posiciones[i]
            arrastrando = i
            efectos.levantar()
        }
        guard let o = origen[i] else { return }
        let mundo = EstadoPuzzle.tamanoMundo(dificultad)
        let x = min(max(o.x + traslacion.width / lado, -0.3), mundo.width - 0.7)
        let y = min(max(o.y + traslacion.height / lado, -0.3), mundo.height - 0.7)
        estado.mover(i, a: CGPoint(x: x, y: y))
    }

    func soltar(_ i: Int) {
        origen[i] = nil
        arrastrando = nil
        if estado.soltar(i) == .encajo { efectos.encajar() }
        cerrarJugada()
    }

    /// Acción de accesibilidad: coloca la pieza sin arrastrar.
    func colocarDirecto(_ i: Int) {
        guard !estado.encajadas[i] else { return }
        estado.encajar(i)
        efectos.encajar()
        cerrarJugada()
    }

    func alternarBordesPrimero() {
        bordesPrimero.toggle()
        estado.repartir(bordesPrimero: bordesPrimero)
        guardar()
    }

    func reiniciar() {
        estado.reiniciar(bordesPrimero: bordesPrimero)
        celebrando = false
        almacen.borrar(imagen: imagen.id, dificultad: dificultad)
    }

    func guardar() { almacen.guardar(estado, imagen: imagen.id) }

    private func cerrarJugada() {
        if estado.completo {
            guard !celebrando else { return }
            celebrando = true
            almacen.marcarCompleto(imagen: imagen.id, dificultad: dificultad)
            efectos.completar()
            UIAccessibility.post(notification: .announcement, argument: L("puzzle.lograste"))
        } else {
            guardar()
        }
    }
}

/// Sustituye `{clave}` en un texto de la interfaz.
func sustituir(_ texto: String, _ valores: [String: String]) -> String {
    valores.reduce(texto) { $0.replacingOccurrences(of: "{\($1.key)}", with: $1.value) }
}
