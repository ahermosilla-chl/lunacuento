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
}

public enum CatalogoPuzzle {
    /// Todas las imágenes: por cada cuento, su portada y sus páginas. Todas se pueden jugar (app de pago).
    public static func imagenes() -> [ImagenPuzzle] {
        var salida: [ImagenPuzzle] = []
        for cuento in Biblioteca.catalogo.cuentos {
            // ILUSTRACION-PENDIENTE: un cuento sin portada ni páginas ilustradas no aparece en Puzzle.
            if Ilustraciones.url(cuento.portada) != nil {
                salida.append(ImagenPuzzle(id: "\(cuento.id)-portada", recurso: cuento.portada,
                                           titulo: cuento.titulo, cuentoId: cuento.id, pagina: nil))
            }
            // Páginas cuya ilustración aún no llegó (cuentos nuevos): no se ofrecen como puzzle.
            for (i, pagina) in cuento.paginas.enumerated() where Ilustraciones.url(pagina.imagen) != nil {
                salida.append(ImagenPuzzle(id: "\(cuento.id)-\(i + 1)", recurso: pagina.imagen,
                                           titulo: cuento.titulo, cuentoId: cuento.id, pagina: i + 1))
            }
        }
        return salida
    }
}
