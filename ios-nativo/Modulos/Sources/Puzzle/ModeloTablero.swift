import SwiftUI
import Contenido

/// Estado vivo del tablero: une la lógica pura con gestos, háptica, sonido y progreso guardado.
@MainActor
final class ModeloTablero: ObservableObject {
    let imagen: ImagenPuzzle
    let dificultad: Dificultad
    let uiImagen: UIImage?

    @Published private(set) var estado: EstadoPuzzle
    @Published private(set) var celebrando = false
    @Published private(set) var pista: Int?
    private var tareaPista: Task<Void, Never>?

    private(set) var geometria: GeometriaPuzzle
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

    var bordesPrimero: Bool { estado.bordesPrimero }

    /// Tamaño del mundo según dónde esté la bandeja.
    var tamanoMundo: CGSize { EstadoPuzzle.tamanoMundo(dificultad, disposicion: estado.disposicion) }

    /// Mantiene la pieza dentro del mundo (deja asomar un poco las lengüetas por el margen).
    func limitar(_ p: CGPoint) -> CGPoint {
        let mundo = tamanoMundo
        return CGPoint(x: min(max(p.x, -0.3), mundo.width - 0.7), y: min(max(p.y, -0.3), mundo.height - 0.7))
    }

    /// Resalta una pieza suelta y su hueco unos 3 s, y la anuncia con VoiceOver. Sin límite ni puntaje.
    func pedirPista() {
        guard let i = estado.siguientePista() else { return }
        pista = i
        let texto = sustituir(L("puzzle.pistaAviso"), [
            "i": "\(i + 1)", "f": "\(estado.fila(de: i) + 1)", "c": "\(estado.columna(de: i) + 1)",
        ])
        UIAccessibility.post(notification: .announcement, argument: texto)
        tareaPista?.cancel()
        tareaPista = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled else { return }
            self?.pista = nil
        }
    }

    private func olvidarPistaSiSeColoco() {
        if let p = pista, estado.encajadas[p] { pista = nil }
    }

    func levantar() { efectos.levantar() }

    /// Suelta una pieza en `punto`. Mientras se arrastra, la vista guarda la posición en su propio
    /// `@State`; el estado entero solo se reescribe aquí, una vez por gesto.
    func soltar(_ i: Int, en punto: CGPoint) {
        estado.mover(i, a: limitar(punto))
        if estado.soltar(i) == .encajo { efectos.encajar() } else { efectos.soltar() }
        cerrarJugada()
    }

    /// Pone la bandeja debajo o al lado según la forma de la pantalla.
    func ajustarDisposicion(_ nueva: Disposicion) {
        guard nueva != estado.disposicion else { return }
        estado.cambiarDisposicion(nueva)
        guardar()
    }

    /// Acción de accesibilidad: coloca la pieza sin arrastrar.
    func colocarDirecto(_ i: Int) {
        guard !estado.encajadas[i] else { return }
        estado.encajar(i)
        efectos.encajar()
        cerrarJugada()
    }

    func alternarBordesPrimero() {
        estado.repartir(bordesPrimero: !estado.bordesPrimero)
        guardar()
    }

    func reiniciar() {
        estado.reiniciar()
        celebrando = false
        pista = nil
        almacen.borrar(imagen: imagen.id, dificultad: dificultad)
    }

    func guardar() { almacen.guardar(estado, imagen: imagen.id) }

    private func cerrarJugada() {
        olvidarPistaSiSeColoco()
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
