import UIKit

/// Ilustraciones del repo (public/ilustraciones) convertidas a JPEG dentro del paquete.
public enum Ilustraciones {
    private static let memoria = NSCache<NSString, UIImage>()

    public static func url(_ nombre: String) -> URL? {
        Bundle.module.url(forResource: nombre, withExtension: "jpg", subdirectory: "Ilustraciones")
    }

    /// Nombre de la imagen de una página: la propia si existe; si aún no llegó, la portada del cuento.
    public static func nombrePagina(_ nombre: String, portada: String) -> String {
        url(nombre) != nil ? nombre : portada
    }

    public static func imagen(_ nombre: String) -> UIImage? {
        if let guardada = memoria.object(forKey: nombre as NSString) { return guardada }
        guard let url = url(nombre), let imagen = UIImage(contentsOfFile: url.path) else { return nil }
        memoria.setObject(imagen, forKey: nombre as NSString)
        return imagen
    }
}
