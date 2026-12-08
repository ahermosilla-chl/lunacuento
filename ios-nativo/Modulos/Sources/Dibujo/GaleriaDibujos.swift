import Foundation

/// Un dibujo guardado en el dispositivo.
public struct DibujoGuardado: Identifiable, Hashable, Sendable {
    public let id: String
    public let png: URL
    public let miniatura: URL
    public let copiaInicio: URL
}

/// Galería local: PNG y miniatura en Application Support/Dibujos, y una copia PNG en
/// Documents/Dibujos (la fila "Mis dibujos" del Inicio lee ahí). Nada sale del dispositivo.
public struct GaleriaDibujos: Sendable {
    public let apoyo: URL
    public let documentos: URL

    public init(apoyo: URL, documentos: URL) {
        self.apoyo = apoyo
        self.documentos = documentos
    }

    public static var estandar: GaleriaDibujos {
        let fm = FileManager.default
        let soporte = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return GaleriaDibujos(apoyo: soporte.appendingPathComponent("Dibujos", isDirectory: true),
                              documentos: docs.appendingPathComponent("Dibujos", isDirectory: true))
    }

    /// Ids ordenables: los más nuevos tienen el nombre mayor.
    static func nuevoId(_ fecha: Date) -> String {
        String(format: "dibujo-%015.0f", (fecha.timeIntervalSince1970 * 1000).rounded())
    }

    private func entrada(_ id: String) -> DibujoGuardado {
        DibujoGuardado(id: id,
                       png: apoyo.appendingPathComponent("\(id).png"),
                       miniatura: apoyo.appendingPathComponent("\(id)-mini.png"),
                       copiaInicio: documentos.appendingPathComponent("\(id).png"))
    }

    @discardableResult
    public func guardar(png: Data, miniatura: Data, fecha: Date = Date()) throws -> DibujoGuardado {
        let fm = FileManager.default
        try fm.createDirectory(at: apoyo, withIntermediateDirectories: true)
        try fm.createDirectory(at: documentos, withIntermediateDirectories: true)
        var id = Self.nuevoId(fecha)
        var n = 1
        while fm.fileExists(atPath: entrada(id).png.path) { id = Self.nuevoId(fecha) + "-\(n)"; n += 1 }
        let d = entrada(id)
        try png.write(to: d.png, options: .atomic)
        try miniatura.write(to: d.miniatura, options: .atomic)
        try png.write(to: d.copiaInicio, options: .atomic)
        return d
    }

    /// Los dibujos, del más nuevo al más antiguo.
    public func listar() -> [DibujoGuardado] {
        let archivos = (try? FileManager.default.contentsOfDirectory(atPath: apoyo.path)) ?? []
        return archivos
            .filter { $0.hasSuffix(".png") && !$0.hasSuffix("-mini.png") }
            .map { String($0.dropLast(4)) }
            .sorted(by: >)
            .map(entrada)
    }

    public func borrar(_ dibujo: DibujoGuardado) throws {
        let fm = FileManager.default
        for url in [dibujo.png, dibujo.miniatura, dibujo.copiaInicio] where fm.fileExists(atPath: url.path) {
            try fm.removeItem(at: url)
        }
    }
}
