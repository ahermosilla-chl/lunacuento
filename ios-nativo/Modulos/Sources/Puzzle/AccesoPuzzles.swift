import Contenido

/// Una imagen para armar: portada o página de un cuento (ilustraciones del módulo Contenido).
public struct ImagenPuzzle: Identifiable, Hashable, Sendable {
    public let id: String
    /// Nombre del recurso en `Ilustraciones`.
    public let recurso: String
    public let titulo: Bilingue
    public let cuentoId: String
    /// Número de página (1…6) o nil para la portada.
    public let pagina: Int?
    public let esGratis: Bool
}

public enum CatalogoPuzzle {
    /// Todas las imágenes: por cada cuento, su portada y sus páginas. La primera es la gratuita.
    public static func imagenes() -> [ImagenPuzzle] {
        var salida: [ImagenPuzzle] = []
        for cuento in Biblioteca.catalogo.cuentos {
            let gratis = salida.isEmpty
            salida.append(ImagenPuzzle(id: "\(cuento.id)-portada", recurso: cuento.portada,
                                       titulo: cuento.titulo, cuentoId: cuento.id, pagina: nil, esGratis: gratis))
            // Páginas cuya ilustración aún no llegó (cuentos nuevos): no se ofrecen como puzzle.
            for (i, pagina) in cuento.paginas.enumerated() where Ilustraciones.url(pagina.imagen) != nil {
                salida.append(ImagenPuzzle(id: "\(cuento.id)-\(i + 1)", recurso: pagina.imagen,
                                           titulo: cuento.titulo, cuentoId: cuento.id, pagina: i + 1, esGratis: false))
            }
        }
        return salida
    }
}

/// Quién puede jugar qué puzzle. El acceso real (compra) llega en F4.
public protocol AccesoPuzzles {
    func puedeJugar(_ imagen: ImagenPuzzle) -> Bool
}

/// Implementación temporal: gratis solo el primer puzzle; en DEBUG se desbloquea todo.
public struct AccesoPuzzlesTemporal: AccesoPuzzles {
    public init() {}

    public func puedeJugar(_ imagen: ImagenPuzzle) -> Bool {
        #if DEBUG
        return true
        #else
        return imagen.esGratis
        #endif
    }
}

/// Acceso de pruebas con un resultado fijo.
public struct AccesoPuzzlesFijo: AccesoPuzzles {
    public let todo: Bool

    public init(todo: Bool) { self.todo = todo }

    public func puedeJugar(_ imagen: ImagenPuzzle) -> Bool { todo || imagen.esGratis }
}
